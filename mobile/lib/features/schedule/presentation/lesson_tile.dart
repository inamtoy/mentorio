import 'package:material_ui/material_ui.dart';

import '../../../core/glass/glass_container.dart';
import '../../../core/format/formats.dart';
import '../../../core/l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/async_states.dart';
import '../domain/lesson.dart';

/// One lesson in a day's list: times on the left, what/where/who on the
/// right.
class LessonTile extends StatelessWidget {
  const LessonTile({super.key, required this.lesson, this.showTeacher = true, this.highlight = false, this.footer});

  final Lesson lesson;
  final bool showTeacher;

  /// The lesson happening now or next today.
  final bool highlight;

  /// Extra row under the details (the teacher's attendance action).
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cancelled = lesson.status == LessonStatus.cancelled;
    final muted = context.colors.onSurfaceVariant;
    final details = [
      if (lesson.room != null) l.lessonRoom(lesson.room!),
      if (showTeacher && lesson.teacherName.isNotEmpty) lesson.teacherName,
    ];

    return Semantics(
      container: true,
      label: [
        '${formatTime(lesson.startTime)}–${formatTime(lesson.endTime)}',
        lesson.title,
        if (cancelled) l.lessonCancelled,
      ].join(', '),
      child: GlassCard(
        borderColor: highlight ? context.colors.primary : null,
        // No Opacity on the card: it would push the chip's text below
        // 4.5:1 contrast. A cancelled lesson is muted through its colors.
        child: Padding(
          padding: const EdgeInsets.all(Space.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                // Grows with the system text size, so times stay on one line.
                width: MediaQuery.textScalerOf(context).scale(48),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatTime(lesson.startTime),
                      style: context.text.titleMedium?.copyWith(color: cancelled ? muted : null),
                    ),
                    Text(formatTime(lesson.endTime), style: context.text.bodySmall?.copyWith(color: muted)),
                  ],
                ),
              ),
              Container(
                width: 3,
                height: 44,
                margin: const EdgeInsets.only(right: Space.md),
                decoration: BoxDecoration(
                  color: cancelled ? muted : context.colors.primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lesson.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleMedium?.copyWith(
                        decoration: cancelled ? TextDecoration.lineThrough : null,
                        color: cancelled ? muted : null,
                      ),
                    ),
                    if (lesson.courseName != null && lesson.courseName != lesson.groupName)
                      Text(
                        lesson.groupName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.bodyMedium?.copyWith(color: muted),
                      ),
                    if (details.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: Space.xs),
                        child: Text(details.join(' · '), style: context.text.bodyMedium?.copyWith(color: muted)),
                      ),
                    if (lesson.topic != null)
                      Padding(
                        padding: const EdgeInsets.only(top: Space.xs),
                        child: Text(lesson.topic!, style: context.text.bodyMedium),
                      ),
                    if (cancelled)
                      Padding(
                        padding: const EdgeInsets.only(top: Space.sm),
                        child: StatusChip(label: l.lessonCancelled, color: context.status.danger),
                      ),
                    if (footer != null)
                      Padding(
                        padding: const EdgeInsets.only(top: Space.md),
                        child: footer,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
