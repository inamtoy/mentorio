import 'package:material_ui/material_ui.dart';

import '../../../core/format/formats.dart';
import '../../../core/l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/async_states.dart';
import '../../../core/widgets/task_card.dart';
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

/// Red once overdue, orange when less than two days are left, null (muted)
/// otherwise. Work already handed in is never urgent.
Color? dueDateColor(StatusColors status, HomeworkItem item, String todayIso) {
  if (item.submission != null) return null;
  final days = DateTime.parse(item.assignment.dueDate).difference(DateTime.parse(todayIso)).inDays;
  if (days < 0) return status.danger;
  return days < 2 ? status.warning : null;
}

/// A student's assignment as a [TaskCard].
class HomeworkTile extends StatelessWidget {
  const HomeworkTile({super.key, required this.item, required this.todayIso, required this.onTap});
  final HomeworkItem item;
  final String todayIso;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final a = item.assignment;
    final score = item.submission?.score;
    return TaskCard(
      title: a.title,
      group: a.groupName,
      chips: [homeworkStatusChip(context, item, todayIso)],
      due: context.l10n.hwDue(formatIsoDate(a.dueDate)),
      dueColor: dueDateColor(context.status, item, todayIso),
      hasFiles: a.attachments.isNotEmpty,
      trailing: score == null ? null : _ScoreBadge(score: score, max: a.maxScore),
      onTap: onTap,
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
          Text('$score', style: context.text.titleLarge?.copyWith(color: context.status.success)),
          Text('/ $max', style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant)),
        ],
      ),
    );
  }
}
