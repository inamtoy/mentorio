import { apiFetch } from "@/lib/api/client";

/**
 * Admin AI assistant — mirrors backend/assistant/views.py. Stateless on the
 * server: the page keeps the conversation and sends the visible turns back
 * as `history` with every question. Read-only: the assistant answers from
 * the center's data, it never changes anything. center_admin-only
 * (assistant:use).
 */

export interface AssistantTurn {
  role: "user" | "assistant";
  content: string;
}

export interface AssistantAnswer {
  answer: string;
  /** Names of the lookups the assistant ran, e.g. "list_lessons". */
  tools_used: string[];
}

export interface AssistantStatus {
  /** False until the server has an ANTHROPIC_API_KEY. */
  enabled: boolean;
  daily_limit: number;
  used_today: number;
}

export function askAssistant(input: { question: string; history: AssistantTurn[] }): Promise<AssistantAnswer> {
  return apiFetch<AssistantAnswer>("/api/v1/assistant/chat/", {
    method: "POST",
    body: JSON.stringify(input),
  });
}

export function getAssistantStatus(): Promise<AssistantStatus> {
  return apiFetch<AssistantStatus>("/api/v1/assistant/status/");
}
