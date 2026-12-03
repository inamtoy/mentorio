"use client";
import { useEffect, useRef, useState } from "react";
import { useTranslations } from "next-intl";
import {
  AlertTriangle,
  ArrowUp,
  CalendarClock,
  DoorOpen,
  GraduationCap,
  Plus,
  Presentation,
  Sparkles,
  Users2,
  Wallet,
  type LucideIcon,
} from "lucide-react";
import { ApiError } from "@/lib/api/client";
import type { AssistantStatus, AssistantTurn } from "@/lib/api/assistant";
import {
  useAskAssistantMutation,
  useAssistantStatusQuery,
  useConfirmAssistantActionMutation,
} from "@/lib/queries/assistant";
import { useAuthStore } from "@/lib/store/auth-store";
import { cn } from "@/lib/utils";
import { ActionCard, type ActionState } from "./_components/action-card";
import { AssistantMarkdown } from "./_components/assistant-markdown";

// Mirrors backend/assistant/views.py's MAX_QUESTION_CHARS / MAX_HISTORY_TURNS.
const MAX_QUESTION_CHARS = 1000;
const MAX_HISTORY_TURNS = 20;

// One card per area the assistant's tools cover (backend/assistant/tools.py).
// Colors follow the app palette: primary/blue/green/orange/red, each as a soft tint.
const TOPICS: { key: string; icon: LucideIcon; tint: string }[] = [
  { key: "Schedule", icon: CalendarClock, tint: "bg-blue-100 text-blue-600" },
  { key: "Rooms", icon: DoorOpen, tint: "bg-primary/15 text-primary" },
  { key: "Groups", icon: Users2, tint: "bg-emerald-100 text-emerald-600" },
  { key: "Students", icon: GraduationCap, tint: "bg-sky-100 text-sky-600" },
  { key: "Teachers", icon: Presentation, tint: "bg-orange-100 text-orange-600" },
  { key: "Debtors", icon: Wallet, tint: "bg-red-100 text-red-600" },
];

interface ChatMessage extends AssistantTurn {
  /** Set on a failed question: shown as an error bubble, never sent back as history. */
  error?: boolean;
  /** Changes the assistant proposed in this reply, each awaiting Confirm/Cancel. */
  actions?: ActionState[];
}

/** What goes back to the model as this turn: the reply plus what the admin
 * did with its cards, so a later answer never assumes an unconfirmed change. */
function historyContent(message: ChatMessage): string {
  const outcomes = (message.actions ?? [])
    .filter((a) => a.status === "confirmed" || a.status === "cancelled")
    .map((a) => `[${a.status === "confirmed" ? "Confirmed" : "Cancelled"}] ${a.action.kind}`);
  return outcomes.length ? [message.content, "", ...outcomes].join("\n") : message.content;
}

/** The assistant's mark: a glossy gradient sphere built from the theme's primary color. */
function Orb({ size = "lg" }: { size?: "lg" | "sm" }) {
  return (
    <div className={cn("relative flex-shrink-0", size === "lg" ? "h-24 w-24" : "h-8 w-8")} aria-hidden="true">
      {size === "lg" && (
        <div
          className="absolute inset-0 rounded-full blur-2xl opacity-60"
          style={{ background: "conic-gradient(from 180deg, var(--primary), #38bdf8, #a78bfa, #f0abfc, var(--primary))" }}
        />
      )}
      <div
        className={cn("relative h-full w-full rounded-full", size === "lg" && "motion-safe:animate-orb")}
        style={{
          background:
            "radial-gradient(circle at 30% 25%, rgba(255,255,255,0.95), rgba(255,255,255,0) 38%)," +
            "radial-gradient(circle at 70% 80%, rgba(255,255,255,0.45), rgba(255,255,255,0) 30%)," +
            "conic-gradient(from 200deg, var(--primary), #38bdf8, #a78bfa, #f0abfc, var(--primary))",
          boxShadow: "inset 0 -6px 16px rgba(30, 27, 75, 0.25), inset 0 4px 10px rgba(255,255,255,0.6)",
        }}
      />
    </div>
  );
}

interface ComposerProps {
  value: string;
  onChange: (value: string) => void;
  onSend: (text: string) => void;
  status: AssistantStatus | undefined;
  pending: boolean;
  disabled: boolean;
  suggestions?: string[];
}

function Composer({ value, onChange, onSend, status, pending, disabled, suggestions }: ComposerProps) {
  const t = useTranslations("AdminAssistant");
  const textareaRef = useRef<HTMLTextAreaElement>(null);
  const limitReached = status ? status.used_today >= status.daily_limit : false;

  // Grow with the text, up to max-h.
  useEffect(() => {
    const el = textareaRef.current;
    if (!el) return;
    el.style.height = "auto";
    el.style.height = `${el.scrollHeight}px`;
  }, [value]);

  return (
    <form
      className="rounded-3xl border border-border bg-card/90 backdrop-blur shadow-[0_8px_30px_rgba(15,23,42,0.06)] focus-within:ring-2 focus-within:ring-primary/30 transition-shadow"
      onSubmit={(e) => {
        e.preventDefault();
        onSend(value);
      }}
    >
      <div className="flex items-center justify-between gap-3 px-5 pt-3 text-xs text-muted-foreground">
        <span className="inline-flex items-center gap-1.5">
          <Sparkles className="h-3.5 w-3.5 text-primary" />
          {t("readOnlyHint")}
        </span>
        {status?.enabled && (
          <span className={cn("tabular-nums", limitReached && "text-red-600")}>
            {t("usage", { used: status.used_today, limit: status.daily_limit })}
          </span>
        )}
      </div>

      <div className="flex items-end gap-3 px-5 pt-2 pb-3">
        <label htmlFor="assistant-question" className="sr-only">
          {t("inputLabel")}
        </label>
        <textarea
          ref={textareaRef}
          id="assistant-question"
          value={value}
          onChange={(e) => onChange(e.target.value)}
          onKeyDown={(e) => {
            if (e.key === "Enter" && !e.shiftKey && !e.nativeEvent.isComposing) {
              e.preventDefault();
              onSend(value);
            }
          }}
          rows={1}
          maxLength={MAX_QUESTION_CHARS}
          placeholder={t("inputPlaceholder")}
          disabled={disabled}
          className="flex-1 max-h-40 min-h-[44px] bg-transparent py-2.5 text-[15px] text-foreground placeholder:text-muted-foreground focus:outline-none resize-none disabled:opacity-50"
        />
        <button
          type="submit"
          disabled={!value.trim() || disabled || pending || limitReached}
          aria-label={t("send")}
          className="h-10 w-10 flex-shrink-0 rounded-full bg-foreground text-background flex items-center justify-center shadow-sm transition-all hover:scale-105 disabled:opacity-30 disabled:hover:scale-100 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-primary"
        >
          {pending ? (
            <span className="animate-spin h-4 w-4 border-2 border-current border-t-transparent rounded-full" />
          ) : (
            <ArrowUp className="h-4 w-4" />
          )}
        </button>
      </div>

      {suggestions && suggestions.length > 0 && (
        <div className="flex flex-wrap gap-2 px-5 pb-4">
          {suggestions.map((text) => (
            <button
              key={text}
              type="button"
              onClick={() => onSend(text)}
              disabled={disabled || pending || limitReached}
              className="inline-flex items-center gap-1.5 rounded-full border border-border bg-background/60 px-3 py-1.5 text-xs font-medium text-foreground hover:border-primary/40 hover:bg-primary/5 transition-colors disabled:opacity-50 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-primary"
            >
              <Plus className="h-3 w-3 text-muted-foreground" />
              {text}
            </button>
          ))}
        </div>
      )}
    </form>
  );
}

export default function AdminAssistantPage() {
  const t = useTranslations("AdminAssistant");
  const firstName = useAuthStore((s) => s.user?.fullName.split(" ")[0] ?? "");
  const { data: status } = useAssistantStatusQuery();
  const ask = useAskAssistantMutation();
  const confirmAction = useConfirmAssistantActionMutation();
  const [messages, setMessages] = useState<ChatMessage[]>([]);
  const [draft, setDraft] = useState("");
  const [topic, setTopic] = useState(TOPICS[0].key);
  const listEndRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    listEndRef.current?.scrollIntoView({ behavior: "smooth", block: "end" });
  }, [messages, ask.isPending]);

  const disabled = status?.enabled === false;
  const suggestions = [t(`topic${topic}Example1`), t(`topic${topic}Example2`)];

  function errorText(err: unknown): string {
    if (err instanceof ApiError) {
      if (err.status === 429) return t("errorLimit");
      if (err.status === 503) return t("errorUnavailable", { reason: err.message });
    }
    return t("errorGeneric");
  }

  function send(text: string) {
    const question = text.trim();
    if (!question || ask.isPending || disabled) return;
    // Only successful question/answer pairs go back as context.
    const history: AssistantTurn[] = messages
      .filter((m) => !m.error)
      .map((m) => ({ role: m.role, content: historyContent(m) }))
      .slice(-MAX_HISTORY_TURNS);
    setMessages((prev) => [...prev, { role: "user", content: question }]);
    setDraft("");
    ask.mutate(
      { question, history },
      {
        onSuccess: (data) =>
          setMessages((prev) => [
            ...prev,
            {
              role: "assistant",
              content: data.answer,
              actions: data.actions.map((action) => ({ action, status: "pending" as const })),
            },
          ]),
        onError: (err) =>
          setMessages((prev) => [
            ...prev.slice(0, -1),
            { role: "user", content: question, error: true },
            { role: "assistant", content: errorText(err), error: true },
          ]),
      }
    );
  }

  function updateAction(messageIndex: number, actionId: string, patch: Partial<ActionState>) {
    setMessages((prev) =>
      prev.map((m, i) =>
        i === messageIndex
          ? { ...m, actions: m.actions?.map((a) => (a.action.id === actionId ? { ...a, ...patch } : a)) }
          : m
      )
    );
  }

  function confirm(messageIndex: number, state: ActionState) {
    updateAction(messageIndex, state.action.id, { status: "confirming", error: undefined });
    confirmAction.mutate(state.action.token, {
      onSuccess: (result) =>
        updateAction(messageIndex, state.action.id, { status: "confirmed", invoiceAmount: result.invoice_amount }),
      onError: (err) =>
        updateAction(messageIndex, state.action.id, {
          status: "failed",
          error: err instanceof ApiError ? err.message : t("errorGeneric"),
        }),
    });
  }

  const composer = (props: Partial<ComposerProps>) => (
    <Composer
      value={draft}
      onChange={setDraft}
      onSend={send}
      status={status}
      pending={ask.isPending}
      disabled={disabled}
      {...props}
    />
  );

  return (
    <div className="relative isolate overflow-hidden rounded-3xl border border-border bg-card min-h-[calc(100vh-9rem)] flex flex-col">
      {/* Soft background glow, like frosted glass behind the content. */}
      <div aria-hidden="true" className="pointer-events-none absolute inset-0 -z-10">
        <div className="absolute -top-32 left-1/2 h-80 w-[36rem] -translate-x-1/2 rounded-full bg-primary/15 blur-3xl" />
        <div className="absolute bottom-0 -left-24 h-72 w-72 rounded-full bg-sky-300/20 blur-3xl" />
        <div className="absolute bottom-10 -right-24 h-72 w-72 rounded-full bg-fuchsia-300/15 blur-3xl" />
      </div>

      {disabled && (
        <div className="mx-4 sm:mx-8 mt-4 flex items-start gap-3 rounded-2xl border border-amber-200 bg-amber-50/90 px-4 py-3 text-sm text-amber-800">
          <AlertTriangle className="h-4 w-4 mt-0.5 flex-shrink-0" />
          <p>{t("notConfigured")}</p>
        </div>
      )}

      {messages.length === 0 ? (
        <div className="flex-1 flex flex-col items-center justify-center px-4 sm:px-8 py-10">
          <Orb />
          <h1 className="mt-6 text-center text-2xl sm:text-3xl font-bold tracking-tight text-foreground">
            {firstName ? t("greeting", { name: firstName }) : t("greetingFallback")}
            <span className="block mt-1 text-lg sm:text-xl font-semibold text-muted-foreground">{t("headline")}</span>
          </h1>

          <div
            role="radiogroup"
            aria-label={t("topicsLabel")}
            className="mt-8 grid w-full max-w-3xl grid-cols-3 sm:grid-cols-6 gap-2 sm:gap-3"
          >
            {TOPICS.map(({ key, icon: Icon, tint }) => {
              const selected = topic === key;
              return (
                <button
                  key={key}
                  type="button"
                  role="radio"
                  aria-checked={selected}
                  onClick={() => setTopic(key)}
                  className={cn(
                    "group flex flex-col items-center gap-2 rounded-2xl border px-2 py-3.5 text-xs sm:text-sm font-medium transition-all focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-primary",
                    selected
                      ? "border-primary/30 bg-gradient-to-br from-primary/15 via-sky-100/60 to-fuchsia-100/50 text-foreground shadow-sm"
                      : "border-border bg-card/70 text-muted-foreground hover:-translate-y-0.5 hover:bg-card hover:text-foreground hover:shadow-sm"
                  )}
                >
                  <span className={cn("h-9 w-9 rounded-xl flex items-center justify-center", tint)}>
                    <Icon className="h-[18px] w-[18px]" />
                  </span>
                  {t(`topic${key}`)}
                </button>
              );
            })}
          </div>

          <div className="mt-5 w-full max-w-3xl">{composer({ suggestions })}</div>
        </div>
      ) : (
        <>
          <div className="flex items-center justify-between gap-3 px-4 sm:px-8 pt-4">
            <div className="flex items-center gap-2 text-sm font-semibold text-foreground">
              <Orb size="sm" />
              {t("title")}
            </div>
            <button
              type="button"
              onClick={() => setMessages([])}
              disabled={ask.isPending}
              className="inline-flex items-center gap-1.5 rounded-full border border-border bg-card/80 px-3 py-1.5 text-xs font-medium text-foreground hover:bg-secondary transition-colors disabled:opacity-50 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-primary"
            >
              <Plus className="h-3.5 w-3.5" />
              {t("newChat")}
            </button>
          </div>

          <div className="flex-1 overflow-y-auto px-4 sm:px-8 py-6" aria-live="polite">
            <div className="mx-auto max-w-3xl space-y-5">
              {messages.map((message, index) =>
                message.role === "user" ? (
                  <div key={index} className="flex justify-end">
                    <div
                      className={cn(
                        "max-w-[85%] rounded-3xl rounded-br-lg px-4 py-2.5 text-sm whitespace-pre-wrap break-words text-primary-foreground shadow-sm",
                        message.error ? "bg-primary/60" : "bg-primary"
                      )}
                    >
                      {message.content}
                    </div>
                  </div>
                ) : (
                  <div key={index} className="flex items-start gap-3">
                    <Orb size="sm" />
                    {message.error ? (
                      <div className="max-w-[85%] rounded-3xl rounded-tl-lg px-4 py-2.5 text-sm whitespace-pre-wrap break-words bg-red-50 text-red-700 border border-red-200">
                        {message.content}
                      </div>
                    ) : (
                      // min-w-0 lets a wide table scroll inside the bubble instead of widening the page.
                      <div className="min-w-0 max-w-[calc(100%-2.75rem)] rounded-3xl rounded-tl-lg px-4 py-3 bg-card/90 border border-border shadow-sm">
                        <AssistantMarkdown text={message.content} />
                        {message.actions?.map((state) => (
                          <ActionCard
                            key={state.action.id}
                            state={state}
                            onConfirm={() => confirm(index, state)}
                            onCancel={() => updateAction(index, state.action.id, { status: "cancelled" })}
                          />
                        ))}
                      </div>
                    )}
                  </div>
                )
              )}
              {ask.isPending && (
                <div className="flex items-center gap-3">
                  <Orb size="sm" />
                  <div className="rounded-3xl rounded-tl-lg border border-border bg-card/90 px-4 py-3 shadow-sm">
                    <span className="sr-only">{t("thinking")}</span>
                    <span className="flex gap-1" aria-hidden="true">
                      {[0, 150, 300].map((delay) => (
                        <span
                          key={delay}
                          className="h-1.5 w-1.5 rounded-full bg-muted-foreground motion-safe:animate-bounce"
                          style={{ animationDelay: `${delay}ms` }}
                        />
                      ))}
                    </span>
                  </div>
                </div>
              )}
              <div ref={listEndRef} />
            </div>
          </div>

          <div className="px-4 sm:px-8 pb-5">
            <div className="mx-auto max-w-3xl">{composer({})}</div>
          </div>
        </>
      )}
    </div>
  );
}
