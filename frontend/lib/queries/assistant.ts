import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { askAssistant, getAssistantStatus, type AssistantTurn } from "@/lib/api/assistant";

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
