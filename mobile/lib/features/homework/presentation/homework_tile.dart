import 'package:material_ui/material_ui.dart';

import '../../../core/format/formats.dart';
import '../../../core/l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/async_states.dart';
import '../domain/homework.dart';

/// Status chip for a student's homework item.
Widget homeworkStatusChip(BuildContext context, HomeworkItem item, String todayIso) {
  final l = context.l10n;
  final s = context.status;
  if (item.isOverdue(todayIso)) {
    return StatusChip(label: l.hwOverdue, color: s.danger, icon: Icons.schedule_rounded);
  }
  return switch (item.status) {
    HomeworkStatus.fresh => StatusChip(label: l.hwNew, color: context.colors.primary),
    HomeworkStatus.submitted => StatusChip(label: l.hwSubmitted, color: s.warning, icon: Icons.hourglass_top_rounded),
    HomeworkStatus.graded => StatusChip(label: l.hwGraded, color: s.success, icon: Icons.check_rounded),
  };
}

class HomeworkTile extends StatelessWidget {
  const HomeworkTile({super.key, required this.item, required this.todayIso, required this.onTap});
  final HomeworkItem item;
  final String todayIso;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final a = item.assignment;
    final muted = context.colors.onSurfaceVariant;
    final overdue = item.isOverdue(todayIso);
    final score = item.submission?.score;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.lg),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Space.lg),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.title, style: context.text.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Text(a.groupName, style: context.text.bodyMedium?.copyWith(color: muted)),
                    const SizedBox(height: Space.sm),
                    Wrap(
                      spacing: Space.sm,
                      runSpacing: Space.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        homeworkStatusChip(context, item, todayIso),
                        Text(
                          l.hwDue(formatIsoDate(a.dueDate)),
                          style: context.text.bodySmall?.copyWith(
                            color: overdue ? context.status.danger : muted,
                            fontWeight: overdue ? FontWeight.w600 : null,
                          ),
                        ),
                        if (a.attachments.isNotEmpty) Icon(Icons.attach_file_rounded, size: 16, color: muted),
                      ],
                    ),
                  ],
                ),
              ),
              if (score != null) ...[
                const SizedBox(width: Space.md),
                _ScoreBadge(score: score, max: a.maxScore),
              ] else
                Icon(Icons.chevron_right_rounded, color: muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScoreBadge extends StatelessWidget {
  const _ScoreBadge({required this.score, required this.max});
  final int score;
  final int max;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.l10n.hwScoreOf(score, max),
      excludeSemantics: true,
      child: Column(
        children: [
          Text('$score', style: context.text.headlineSmall?.copyWith(color: context.status.success)),
          Text('/ $max', style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant)),
        ],
      ),
    );
  }
}
