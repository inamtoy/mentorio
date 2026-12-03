"""The Admin AI assistant's conversation loop (Claude Messages API + tools).

Stateless: the frontend sends the visible conversation (text turns only) on
every request and nothing is stored except one audit-log row per question.
Inside one request the loop is: ask Claude -> run the tools it calls (see
assistant/tools.py) -> send the results back -> repeat until it answers.

Bounded three ways so one question can't run away with time or money:
MAX_TOOL_ROUNDS model calls, a wall-clock DEADLINE_SECONDS shorter than
gunicorn's 60s worker timeout, and a short max_tokens (answers are chat
replies, not documents).
"""

from __future__ import annotations

import json
import logging
import time as monotonic_time
from dataclasses import dataclass, field

import anthropic
from django.conf import settings
from django.core.serializers.json import DjangoJSONEncoder
from django.db import transaction

from assistant import actions  # noqa: F401 — registers the propose_* tools
from assistant.tools import ToolContext, ToolInputError, ToolPermissionError, now_in_org_timezone, run_tool, tools_for

logger = logging.getLogger(__name__)

MAX_TOOL_ROUNDS = 6
DEADLINE_SECONDS = 45
REQUEST_TIMEOUT_SECONDS = 30
MAX_OUTPUT_TOKENS = 2048
MAX_TOOL_RESULT_CHARS = 20_000

# Server-side refusal fallback exists only on these; sending `fallbacks` to
# any other model (Haiku, for one) would fail every request.
MODELS_WITH_SERVER_FALLBACK = {"claude-opus-5-5", "claude-sonnet-5-5", "claude-opus-5", "claude-fable-5-2", "claude-fable-5-1"}

SYSTEM_PROMPT = """\
You are Mentorio's assistant for the administrators of one education center. \
You answer questions about this center's schedule, rooms, groups, students, \
teachers and unpaid balances by calling the tools you have.

How to work:
- Get facts only from tool results. If the tools can't answer, say so plainly; never guess times, names or amounts.
- Don't state a total count you would have to add up across several tool results; show the rows instead. Totals a tool returned itself (e.g. debtor_count, total_balance) are fine.
- Resolve relative dates ("today", "tomorrow", "on Monday") from the current date given with each question.
- If a room, group or person name is ambiguous, look it up (list_rooms, search_*) before concluding nothing exists.
- You can only read data. If asked to create, change or delete something, explain that this assistant is \
read-only for now and say which page of the admin panel does it.

How to answer (the reply is rendered as Markdown):
- Reply in the language the user wrote in (Uzbek, Russian or English).
- Start with a one-line direct answer in **bold** (e.g. "**Yes, room A is busy at 12:00.**"), then the details.
- Several lessons, groups, students, teachers or debtors: use a Markdown table, one row each, with only the columns that matter (for lessons: Time | Room | Group | Teacher; add Day as the first column when it spans several days). Up to ~5 columns, short cell text, times as 10:00–11:30.
- Two or three simple items: a bullet list instead of a table.
- Lessons that come only from a group's weekly schedule (source=weekly_schedule): mark them with a short tag in the user's language ("haftalik jadval" / "по расписанию группы" / "weekly schedule"), and add one short note under the table that they are not entered in the Schedule page. Never mix languages.
- Money with thousands separators and currency (600 000 UZS). Dates as 5-dekabr / 5 декабря / Dec 5 per language.
- No headings, no code blocks, no emojis, no closing offers like "let me know if...". Keep it short.
"""


class AssistantUnavailable(Exception):
    """Not configured, or the model provider failed. Message is user-facing."""


@dataclass
class AssistantReply:
    answer: str
    tools_used: list[str] = field(default_factory=list)
    actions: list[dict] = field(default_factory=list)
    input_tokens: int = 0
    output_tokens: int = 0
    model: str = ""
    rounds: int = 0


def _client() -> anthropic.Anthropic:
    if not settings.ASSISTANT_ANTHROPIC_API_KEY:
        raise AssistantUnavailable(
            "The AI assistant is not configured on this server (ANTHROPIC_API_KEY is empty). "
            "Ask the platform administrator to set it."
        )
    return anthropic.Anthropic(
        api_key=settings.ASSISTANT_ANTHROPIC_API_KEY,
        timeout=REQUEST_TIMEOUT_SECONDS,
        max_retries=1,
    )


def _context_note() -> str:
    now = now_in_org_timezone()
    return f"[Current date and time: {now:%Y-%m-%d %H:%M} ({now:%A}), {settings.TIME_ZONE}]"


def _build_messages(history: list[dict], question: str) -> list[dict]:
    messages = [{"role": turn["role"], "content": turn["content"]} for turn in history]
    messages.append(
        {
            "role": "user",
            "content": [
                {"type": "text", "text": _context_note()},
                {"type": "text", "text": question},
            ],
        }
    )
    return messages


def _tool_result_block(ctx: ToolContext, block, reply: "AssistantReply") -> dict:
    try:
        # A savepoint per call: the request runs inside one transaction
        # (OrganizationContextMiddleware), so a database error in one tool
        # would otherwise poison every later query, the audit write included.
        with transaction.atomic():
            result = run_tool(ctx, block.name, block.input)
        # A proposal's token and card go to the browser, never to the model.
        if isinstance(result, dict) and (action := result.pop("_action", None)):
            reply.actions.append(action)
        content = json.dumps(result, cls=DjangoJSONEncoder, ensure_ascii=False)
        if len(content) > MAX_TOOL_RESULT_CHARS:
            content = content[:MAX_TOOL_RESULT_CHARS] + " …[truncated]"
        return {"type": "tool_result", "tool_use_id": block.id, "content": content}
    except (ToolInputError, ToolPermissionError) as exc:
        return {"type": "tool_result", "tool_use_id": block.id, "content": f"Error: {exc}", "is_error": True}
    except Exception:
        logger.exception("assistant tool %s failed", block.name)
        return {
            "type": "tool_result",
            "tool_use_id": block.id,
            "content": "Error: this lookup failed on the server. Tell the user it could not be checked.",
            "is_error": True,
        }


def _final_text(response) -> str:
    return "\n".join(block.text for block in response.content if block.type == "text").strip()


def ask(*, user, organization_id: str, history: list[dict], question: str) -> AssistantReply:
    client = _client()
    ctx = ToolContext(user=user, organization_id=organization_id)
    tools = tools_for(user)
    messages = _build_messages(history, question)
    reply = AssistantReply(answer="", model=settings.ASSISTANT_MODEL)
    started = monotonic_time.monotonic()

    request = {
        "model": settings.ASSISTANT_MODEL,
        "max_tokens": MAX_OUTPUT_TOKENS,
        # Cache the stable prefix (tools + system) across questions.
        "system": [{"type": "text", "text": SYSTEM_PROMPT, "cache_control": {"type": "ephemeral"}}],
        "tools": [tool.definition() for tool in tools],
        # Chat lookups: low effort keeps answers fast and cheap.
        "output_config": {"effort": "low"},
    }
    if settings.ASSISTANT_MODEL in MODELS_WITH_SERVER_FALLBACK:
        # If a safety classifier declines, the API retries on a fallback model.
        request["betas"] = ["server-side-fallback-2026-07-01"]
        request["fallbacks"] = "default"

    for _ in range(MAX_TOOL_ROUNDS):
        if monotonic_time.monotonic() - started > DEADLINE_SECONDS:
            break
        try:
            response = client.beta.messages.create(messages=messages, **request)
        except anthropic.AuthenticationError:
            logger.error("assistant: Anthropic rejected the API key")
            raise AssistantUnavailable("The AI service rejected this server's API key. Ask the platform administrator to check it.") from None
        except anthropic.PermissionDeniedError:
            raise AssistantUnavailable("The AI service account has no access to this model, or no credit left.") from None
        except anthropic.RateLimitError:
            raise AssistantUnavailable("The AI service is busy right now. Please try again in a minute.") from None
        except anthropic.BadRequestError as exc:
            # Out of credit comes back as a 400 with a billing message.
            logger.error("assistant: bad request: %s", exc.message)
            if "credit" in exc.message.lower():
                raise AssistantUnavailable("The AI service account is out of credit. Ask the platform administrator to top it up.") from None
            raise AssistantUnavailable("The AI service could not process this question. Please rephrase it.") from None
        except (anthropic.APIConnectionError, anthropic.APITimeoutError):
            raise AssistantUnavailable("Could not reach the AI service. Please try again.") from None
        except anthropic.APIStatusError as exc:
            logger.error("assistant: API error %s: %s", exc.status_code, exc.message)
            raise AssistantUnavailable("The AI service returned an error. Please try again later.") from None

        reply.rounds += 1
        reply.model = response.model
        reply.input_tokens += (response.usage.input_tokens or 0) + (response.usage.cache_read_input_tokens or 0) + (
            response.usage.cache_creation_input_tokens or 0
        )
        reply.output_tokens += response.usage.output_tokens or 0

        if response.stop_reason == "refusal":
            reply.answer = "Sorry, I can't help with that request."
            return reply

        if response.stop_reason == "pause_turn":
            messages.append({"role": "assistant", "content": response.content})
            continue

        tool_calls = [block for block in response.content if block.type == "tool_use"]
        if response.stop_reason != "tool_use" or not tool_calls:
            reply.answer = _final_text(response) or "I couldn't find an answer to that."
            if response.stop_reason == "max_tokens":
                reply.answer += "\n\n(The answer was cut short — ask a narrower question.)"
            return reply

        messages.append({"role": "assistant", "content": response.content})
        results = []
        for block in tool_calls:
            reply.tools_used.append(block.name)
            results.append(_tool_result_block(ctx, block, reply))
        messages.append({"role": "user", "content": results})

    reply.answer = "This question needed too many lookups to answer in time. Please ask something narrower."
    return reply
