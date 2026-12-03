import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import {
  askAssistant,
  confirmAssistantAction,
  getAssistantStatus,
  type AssistantActionKind,
  type AssistantTurn,
} from "@/lib/api/assistant";

export function useAssistantStatusQuery() {
  return useQuery({
    queryKey: ["assistant-status"],
    queryFn: getAssistantStatus,
  });
}

export function useAskAssistantMutation() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: (input: { question: string; history: AssistantTurn[] }) => askAssistant(input),
    // Every question (answered or not) may change today's usage count.
    onSettled: () => {
      queryClient.invalidateQueries({ queryKey: ["assistant-status"] });
    },
  });
}

// What each confirmed action changes, so the matching pages refetch.
const INVALIDATES: Record<AssistantActionKind, string[][]> = {
  create_course: [["courses"], ["courses-page"]],
  create_group: [["groups"], ["groups-page"], ["courses"], ["courses-page"]],
  create_lesson: [["lessons"]],
  enroll_student: [["group-members"], ["groups"], ["groups-page"], ["invoices"], ["invoices-page"]],
};

export function useConfirmAssistantActionMutation() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: (token: string) => confirmAssistantAction(token),
    onSuccess: (result) => {
      for (const queryKey of INVALIDATES[result.kind] ?? []) {
        queryClient.invalidateQueries({ queryKey });
      }
    },
  });
}
