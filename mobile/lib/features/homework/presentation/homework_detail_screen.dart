import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/formats.dart';
import '../../../core/glass/glass_backdrop.dart';
import '../../../core/l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/async_states.dart';
import '../../../core/widgets/glass_page.dart';
import '../../student/data/student_providers.dart';
import '../domain/homework.dart';
import 'attachment_tile.dart';
import 'homework_tile.dart';

/// One assignment: the task, the teacher's files, and the student's own
/// work — the grade and feedback once marked.
class HomeworkDetailScreen extends ConsumerWidget {
  const HomeworkDetailScreen({super.key, required this.assignmentId});
  final String assignmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final today = tashkentTodayIso();
    final homework = ref.watch(studentHomeworkProvider);

    // Own backdrop: a pushed page must cover the list beneath it.
    return GlassBackdrop(
      child: GlassPage(
        title: l.hwDetailTitle,
        showBack: true,
        onRefresh: () async {
          try {
            ref.invalidate(studentHomeworkProvider);
            await ref.read(studentHomeworkProvider.future);
          } on Object {
            // Shown below.
          }
        },
        slivers: snapshotSlivers(
          context,
          homework,
          onRetry: () => ref.invalidate(studentHomeworkProvider),
          skeletonCount: 3,
          skeletonHeight: 120,
          data: (items) {
            final item = items.where((i) => i.assignment.id == assignmentId).firstOrNull;
            if (item == null) {
              return [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: EmptyState(icon: Icons.search_off_rounded, title: l.hwNotFound),
                  ),
                ),
              ];
            }
            return [
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: Space.lg),
                sliver: SliverList.list(
                  children: _sections(context, item, today, offline: homework.value!.isStale || homework.hasError),
                ),
              ),
            ];
          },
        ),
      ),
    );
  }

  List<Widget> _sections(BuildContext context, HomeworkItem item, String today, {required bool offline}) {
    final l = context.l10n;
    final a = item.assignment;
    final s = item.submission;
    final muted = context.colors.onSurfaceVariant;
    return [
      InfoPanel(
        children: [
          Text(a.title, style: context.text.titleLarge),
          const SizedBox(height: Space.xs),
          Text(a.groupName, style: context.text.bodyMedium?.copyWith(color: muted)),
          const SizedBox(height: Space.md),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              homeworkStatusChip(context, item, today),
              if (!a.isActive) StatusChip(label: l.hwClosed, color: context.status.neutral),
            ],
          ),
          const SizedBox(height: Space.md),
          FactRow(icon: Icons.event_rounded, text: l.hwDue(formatIsoDate(a.dueDate))),
          FactRow(icon: Icons.star_outline_rounded, text: l.hwMaxScore(a.maxScore)),
          if (a.description != null) ...[
            const Divider(height: Space.xl),
            SelectableText(a.description!, style: context.text.bodyLarge),
          ],
          if (a.attachments.isNotEmpty) ...[
            const SizedBox(height: Space.lg),
            Text(l.hwTeacherFiles, style: context.text.titleSmall),
            const SizedBox(height: Space.sm),
            for (final f in a.attachments)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.sm),
                child: AttachmentTile(attachment: f),
              ),
          ],
        ],
      ),
      if (s != null && s.isGraded) _GradePanel(submission: s, maxScore: a.maxScore),
      if (s != null)
        InfoPanel(
          children: [
            Text(l.hwYourAnswer, style: context.text.titleMedium),
            const SizedBox(height: Space.xs),
            if (s.submittedAt != null)
              Text(
                l.hwSubmittedAt(formatDateTime(toTashkent(s.submittedAt!))),
                style: context.text.bodySmall?.copyWith(color: muted),
              ),
            if (s.isLate)
              Padding(
                padding: const EdgeInsets.only(top: Space.xs),
                child: StatusChip(label: l.hwLate, color: context.status.warning),
              ),
            if (s.content != null) ...[
              const SizedBox(height: Space.md),
              SelectableText(s.content!, style: context.text.bodyLarge),
            ],
            if (s.attachments.isNotEmpty) ...[
              const SizedBox(height: Space.md),
              for (final f in s.attachments)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.sm),
                  child: AttachmentTile(attachment: f),
                ),
            ],
          ],
        ),
      const SizedBox(height: Space.sm),
      if (item.canEdit)
        FilledButton.icon(
          onPressed: offline ? null : () => context.push('/student/homework/${a.id}/submit'),
          icon: Icon(s == null ? Icons.upload_rounded : Icons.edit_rounded),
          label: Text(s == null ? l.hwSubmitAction : l.hwEditAction),
        )
      else if (s == null && !a.isActive)
        Text(
          l.hwClosedNoSubmit,
          textAlign: TextAlign.center,
          style: context.text.bodyMedium?.copyWith(color: muted),
        ),
      if (item.canEdit && offline)
        Padding(
          padding: const EdgeInsets.only(top: Space.sm),
          child: Text(
            l.hwOfflineSubmit,
            textAlign: TextAlign.center,
            style: context.text.bodySmall?.copyWith(color: muted),
          ),
        ),
    ];
  }
}

class InfoPanel extends StatelessWidget {
  const InfoPanel({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.md),
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      ),
    ),
  );
}

class FactRow extends StatelessWidget {
  const FactRow({super.key, required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.xs),
    child: Row(
      children: [
        Icon(icon, size: 18, color: context.colors.onSurfaceVariant),
        const SizedBox(width: Space.sm),
        Expanded(child: Text(text, style: context.text.bodyMedium)),
      ],
    ),
  );
}

class _GradePanel extends StatelessWidget {
  const _GradePanel({required this.submission, required this.maxScore});
  final Submission submission;
  final int maxScore;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final success = context.status.success;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.md),
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.lg),
          side: BorderSide(color: success.withValues(alpha: 0.5)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(Space.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.hwGrade, style: context.text.titleMedium),
              const SizedBox(height: Space.sm),
              Semantics(
                label: l.hwScoreOf(submission.score!, maxScore),
                excludeSemantics: true,
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '${submission.score}',
                        style: context.text.displaySmall?.copyWith(color: success, fontWeight: FontWeight.w700),
                      ),
                      TextSpan(
                        text: ' / $maxScore',
                        style: context.text.titleLarge?.copyWith(color: context.colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ),
              if (submission.feedback != null) ...[
                const SizedBox(height: Space.md),
                Text(l.hwFeedback, style: context.text.titleSmall),
                const SizedBox(height: Space.xs),
                SelectableText(submission.feedback!, style: context.text.bodyLarge),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
