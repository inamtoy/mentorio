"""Admin AI assistant endpoints.

POST /api/v1/assistant/chat/   — ask one question (with the visible history)
GET  /api/v1/assistant/status/ — is it configured, and today's usage

`assistant:use` is center_admin-only by default (see permissions_catalog.py).
Each tool the model may call is additionally gated by the permission of the
page that shows that data, in assistant/tools.py.

Every question writes one audit-log row (action "read", entity_type
"assistant_query"): the assistant reads org-wide data, and those rows are
also what the per-user daily limit counts — no separate table needed.
"""

from __future__ import annotations

import time as monotonic_time
from datetime import datetime, time

from django.conf import settings
from django.utils import timezone
from rest_framework import serializers, status
from rest_framework.exceptions import APIException, PermissionDenied, Throttled
from rest_framework.response import Response
from rest_framework.views import APIView

from assistant import actions, service
from common.audit import audit_log
from common.context import get_current_org_id
from common.permissions import HasModulePermission
from foundation.models import AuditLog

ASSISTANT_PERMISSION = ("assistant", "use")
AUDIT_ENTITY_TYPE = "assistant_query"
MAX_QUESTION_CHARS = 1000
MAX_HISTORY_TURNS = 20
MAX_HISTORY_TURN_CHARS = 4000


class AssistantUnavailableError(APIException):
    status_code = status.HTTP_503_SERVICE_UNAVAILABLE
    default_detail = "The AI assistant is unavailable right now."
    default_code = "assistant_unavailable"


class HistoryTurnSerializer(serializers.Serializer):
    role = serializers.ChoiceField(choices=["user", "assistant"])
    content = serializers.CharField(max_length=MAX_HISTORY_TURN_CHARS, trim_whitespace=True)


class ChatRequestSerializer(serializers.Serializer):
    question = serializers.CharField(max_length=MAX_QUESTION_CHARS, trim_whitespace=True)
    history = HistoryTurnSerializer(many=True, required=False, default=list)

    def validate_history(self, history):
        history = history[-MAX_HISTORY_TURNS:]
        # The API needs user/assistant turns to alternate, starting with user.
        while history and history[0]["role"] != "user":
            history = history[1:]
        for previous, current in zip(history, history[1:]):
            if previous["role"] == current["role"]:
                raise serializers.ValidationError("History turns must alternate between user and assistant.")
        if history and history[-1]["role"] != "assistant":
            raise serializers.ValidationError("History must end with an assistant reply.")
        return history


def _start_of_today():
    return timezone.make_aware(datetime.combine(timezone.localdate(), time.min))


def _used_today(user) -> int:
    return AuditLog.objects.filter(
        user=user, entity_type=AUDIT_ENTITY_TYPE, created_at__gte=_start_of_today()
    ).count()


def _require_organization() -> str:
    organization_id = get_current_org_id()
    if not organization_id:
        # Platform (super-admin) sessions have no organization; RLS would let
        # them read across every center, so the assistant refuses outright.
        raise PermissionDenied("The assistant works inside one center's admin panel. Sign in as that center's admin.")
    return organization_id


class AssistantStatusView(APIView):
    permission_classes = [HasModulePermission]
    required_permission = ASSISTANT_PERMISSION

    def get(self, request):
        return Response(
            {
                "success": True,
                "message": "",
                "data": {
                    "enabled": bool(settings.ASSISTANT_ANTHROPIC_API_KEY),
                    "daily_limit": settings.ASSISTANT_DAILY_LIMIT_PER_USER,
                    "used_today": _used_today(request.user),
                },
            }
        )


class AssistantChatView(APIView):
    permission_classes = [HasModulePermission]
    required_permission = ASSISTANT_PERMISSION

    def post(self, request):
        organization_id = _require_organization()
        serializer = ChatRequestSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        limit = settings.ASSISTANT_DAILY_LIMIT_PER_USER
        if _used_today(request.user) >= limit:
            raise Throttled(detail=f"You have used today's {limit} assistant questions. The limit resets at midnight.")

        started = monotonic_time.monotonic()
        try:
            reply = service.ask(
                user=request.user,
                organization_id=organization_id,
                history=serializer.validated_data["history"],
                question=serializer.validated_data["question"],
            )
        except service.AssistantUnavailable as exc:
            raise AssistantUnavailableError(str(exc)) from None

        audit_log(
            request,
            action="read",
            entity_type=AUDIT_ENTITY_TYPE,
            metadata={
                # Truncated: enough to review what the assistant is used for.
                "question": serializer.validated_data["question"][:300],
                "tools": reply.tools_used,
                "model": reply.model,
                "rounds": reply.rounds,
                "input_tokens": reply.input_tokens,
                "output_tokens": reply.output_tokens,
                "intent_input_tokens": reply.intent_input_tokens,
                "intent_output_tokens": reply.intent_output_tokens,
                "requested_actions": reply.requested_actions,
                "proposed": [action["kind"] for action in reply.actions],
                "duration_ms": int((monotonic_time.monotonic() - started) * 1000),
            },
        )
        return Response(
            {
                "success": True,
                "message": "",
                "data": {
                    "answer": reply.answer,
                    "tools_used": sorted(set(reply.tools_used)),
                    # Proposed changes awaiting the admin's click; see assistant/actions.py.
                    "actions": reply.actions,
                },
            }
        )


class ConfirmActionSerializer(serializers.Serializer):
    token = serializers.CharField(max_length=20_000)


class AssistantConfirmActionView(APIView):
    """Executes one action the assistant proposed, after the admin pressed
    Confirm on its card. The token carries the exact payload shown on the
    card; it runs through the matching page's own ViewSet create path (its
    permission, validation and audit), see assistant/actions.py::confirm."""

    permission_classes = [HasModulePermission]
    required_permission = ASSISTANT_PERMISSION

    def post(self, request):
        organization_id = _require_organization()
        serializer = ConfirmActionSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        result = actions.confirm(request, serializer.validated_data["token"], organization_id)
        return Response({"success": True, "message": "", "data": result}, status=status.HTTP_201_CREATED)
