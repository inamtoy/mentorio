"use client";
import { useTranslations } from "next-intl";
import { AlertTriangle, BookOpen, CalendarPlus, CheckCircle2, UserPlus, Users2, XCircle, type LucideIcon } from "lucide-react";
import { Button } from "@/components/ui/button";
import type { AssistantAction, AssistantActionKind } from "@/lib/api/assistant";
import { cn } from "@/lib/utils";

export type ActionStatus = "pending" | "confirming" | "confirmed" | "cancelled" | "failed";

export interface ActionState {
  action: AssistantAction;
  status: ActionStatus;
  error?: string;
  /** Set when an enrollment also issued the first month's invoice. */
  invoiceAmount?: string | null;
}

const ICONS: Record<AssistantActionKind, LucideIcon> = {
  create_course: BookOpen,
  create_group: Users2,
  create_lesson: CalendarPlus,
  enroll_student: UserPlus,
};

/** A change the assistant proposed: exactly what will be saved, and the
 * admin's Confirm/Cancel. Nothing happens until Confirm is pressed. */
export function ActionCard({
  state,
  onConfirm,
  onCancel,
}: {
  state: ActionState;
  onConfirm: () => void;
  onCancel: () => void;
}) {
  const t = useTranslations("AdminAssistant");
  const { action, status } = state;
  const Icon = ICONS[action.kind];
  const open = status === "pending" || status === "confirming" || status === "failed";

  function display(key: string, value: string): string {
    if (key === "days") return value.split(",").map((d) => (t.has(`day.${d}`) ? t(`day.${d}`) : d)).join(", ");
    if ((key === "level" || key === "status") && t.has(`value.${value}`)) return t(`value.${value}`);
    return value;
  }

  return (
    <div
      className={cn(
        "mt-3 rounded-2xl border-2 bg-card p-4 shadow-sm transition-opacity",
        status === "confirmed" ? "border-emerald-200" : open ? "border-primary/30" : "border-border",
        status === "cancelled" && "opacity-60"
      )}
    >
      <div className="flex items-center gap-2.5">
        <span className="h-8 w-8 rounded-xl bg-primary/10 text-primary flex items-center justify-center">
          <Icon className="h-4 w-4" />
        </span>
        <div className="min-w-0">
          <p className="text-sm font-semibold text-foreground">{t(`action.${action.kind}`)}</p>
          {/* The card, not the assistant's text above it, is what gets saved. */}
          <p className="text-xs text-muted-foreground">{t("actionCardNote")}</p>
        </div>
      </div>

      <dl className="mt-3 grid grid-cols-[auto_1fr] gap-x-4 gap-y-1.5 text-sm">
        {action.fields.map(({ key, value }) => (
          <div key={key} className="contents">
            <dt className="text-muted-foreground">{t.has(`field.${key}`) ? t(`field.${key}`) : key}</dt>
            <dd className="text-foreground font-medium break-words">{display(key, value)}</dd>
          </div>
        ))}
      </dl>

      {action.warnings.length > 0 && open && (
        <div className="mt-3 flex items-start gap-2 rounded-xl border border-amber-200 bg-amber-50 px-3 py-2 text-xs text-amber-800">
          <AlertTriangle className="h-3.5 w-3.5 mt-0.5 flex-shrink-0" />
          <div>
            <p className="font-medium">{t("actionWarningTitle")}</p>
            <ul className="mt-0.5 space-y-0.5">
              {action.warnings.map((w) => (
                <li key={w}>{w.replace(/^Room clash: /, "")}</li>
              ))}
            </ul>
          </div>
        </div>
      )}

      {status === "failed" && state.error && (
        <p className="mt-3 rounded-xl border border-red-200 bg-red-50 px-3 py-2 text-xs text-red-700">{state.error}</p>
      )}

      {open ? (
        <div className="mt-4 flex flex-wrap gap-2">
          <Button size="sm" onClick={onConfirm} loading={status === "confirming"}>
            <CheckCircle2 className="h-3.5 w-3.5" />
            {t("actionConfirm")}
          </Button>
          <Button size="sm" variant="outline" onClick={onCancel} disabled={status === "confirming"}>
            {t("actionCancel")}
          </Button>
        </div>
      ) : status === "confirmed" ? (
        <p className="mt-3 flex items-center gap-1.5 text-sm font-medium text-emerald-600">
          <CheckCircle2 className="h-4 w-4" />
          {t("actionDone")}
          {state.invoiceAmount && <span className="font-normal text-muted-foreground">· {t("actionInvoiceIssued", { amount: state.invoiceAmount })}</span>}
        </p>
      ) : (
        <p className="mt-3 flex items-center gap-1.5 text-sm text-muted-foreground">
          <XCircle className="h-4 w-4" />
          {t("actionCancelled")}
        </p>
      )}
    </div>
  );
}
