import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/glass/glass_container.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/auth/auth_controller.dart';
import '../../../core/format/formats.dart';
import '../../../core/l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/async_states.dart';
import '../../../core/widgets/glass_page.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/stat_card.dart';
import '../../../core/widgets/home_widgets.dart';
import '../../homework/domain/homework.dart';
import '../../homework/presentation/homework_tile.dart';
import '../../schedule/domain/lesson.dart';
import '../../schedule/presentation/week_strip.dart';
import '../data/student_providers.dart';

/// Student Home: the next lesson, attendance, and homework due soon.
class StudentHomeScreen extends ConsumerWidget {
  const StudentHomeScreen({super.key});

  static const _dueSoonDays = 7;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final user = ref.watch(currentUserProvider);
    final today = tashkentTodayIso();
    final lessons = ref.watch(upcomingLessonsProvider);
    final homework = ref.watch(studentHomeworkProvider);
    final attendance = ref.watch(attendanceSummaryProvider);

    Future<void> refresh() async {
      try {
        ref.invalidate(myMembershipsProvider);
        await ref.read(myMembershipsProvider.future);
        await Future.wait([
          ref.refresh(upcomingLessonsProvider.future),
          ref.refresh(studentHomeworkProvider.future),
          ref.refresh(attendanceSummaryProvider.future),
        ]);
      } on Object {
        // Each section shows its own error.
      }
    }

    final stale = [lessons, homework].any((v) => v.value?.isStale ?? false);
    final staleAt = [lessons.value?.savedAt, homework.value?.savedAt].whereType<DateTime>().firstOrNull;

    return GlassPage(
      title: user == null ? l.navHome : l.greeting(user.firstName),
      showMark: true,
      onRefresh: refresh,
      slivers: [
        if (stale && staleAt != null) SliverToBoxAdapter(child: StaleNotice(savedAt: staleAt)),
        SliverToBoxAdapter(child: SectionHeader(l.homeNextLesson)),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.page),
          sliver: SliverToBoxAdapter(
            child: asyncSection(
              context,
              lessons.whenData((s) => s.data),
              onRetry: () => ref.invalidate(upcomingLessonsProvider),
              height: 150,
              builder: (all) {
                final next = nextLesson(all, tashkentNowKey());
                if (next == null) return InlineEmptyCard(icon: Icons.event_busy_rounded, text: l.homeNoUpcoming);
                return _NextLessonCard(lesson: next, today: today, onTap: () => context.go('/student/schedule'));
              },
            ),
          ),
        ),
        SliverToBoxAdapter(child: SectionHeader(l.homeProgress)),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.page),
          sliver: SliverToBoxAdapter(
            child: StatRow(
              left: StatCard(
                icon: Icons.fact_check_outlined,
                label: l.homeAttendance,
                percent: attendance.value?.data,
                value: attendance.when(
                  data: (s) => s.data == null ? '—' : '${s.data}%',
                  loading: () => null,
                  error: (_, _) => '—',
                ),
                onTap: () => context.go('/student/profile/attendance'),
              ),
              right: StatCard(
                icon: Icons.assignment_late_outlined,
                label: l.homeOpenHomework,
                value: homework.when(
                  data: (s) => '${s.data.where((i) => i.status == HomeworkStatus.fresh && i.canEdit).length}',
                  loading: () => null,
                  error: (_, _) => '—',
                ),
                onTap: () => context.go('/student/homework'),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SectionHeader(
            l.homeDueSoon,
            trailing: TextButton(onPressed: () => context.go('/student/homework'), child: Text(l.seeAll)),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.page),
          sliver: SliverToBoxAdapter(
            child: asyncSection(
              context,
              homework.whenData((s) => s.data),
              onRetry: () => ref.invalidate(studentHomeworkProvider),
              height: 110,
              builder: (items) {
                final soon = dueSoon(items, shiftDays(today, _dueSoonDays)).take(3).toList();
                if (soon.isEmpty) return InlineEmptyCard(icon: Icons.task_alt_rounded, text: l.homeNothingDue);
                return Column(
                  children: [
                    for (final item in soon)
                      Padding(
                        padding: const EdgeInsets.only(bottom: Space.md),
                        child: HomeworkTile(
                          item: item,
                          todayIso: today,
                          onTap: () => context.go('/student/homework/${item.assignment.id}'),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _NextLessonCard extends StatelessWidget {
  const _NextLessonCard({required this.lesson, required this.today, required this.onTap});
  final Lesson lesson;
  final String today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final muted = context.colors.onSurfaceVariant;
    final date = DateTime.parse(lesson.date);
    final facts = [
      if (lesson.room != null) (Icons.meeting_room_outlined, lesson.room!),
      if (lesson.teacherName.isNotEmpty) (Icons.person_outline_rounded, lesson.teacherName),
    ];
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.xs,
            children: [
              if (lesson.date == today) StatusChip(label: l.today, color: context.status.success),
              StatusChip(
                label: '${weekdayLong(l, date.weekday)}, ${formatDate(date)}',
                color: context.colors.primary,
                icon: Icons.event_rounded,
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '${formatTime(lesson.startTime)} – ${formatTime(lesson.endTime)}',
              maxLines: 1,
              style: context.text.headlineSmall,
            ),
          ),
          const SizedBox(height: Space.sm),
          Text(lesson.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.titleMedium),
          if (lesson.courseName != null && lesson.courseName != lesson.groupName) ...[
            const SizedBox(height: Space.xs),
            Text(
              lesson.groupName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.bodyMedium?.copyWith(color: muted),
            ),
          ],
          if (facts.isNotEmpty) ...[
            const SizedBox(height: Space.md),
            Row(
              children: [
                for (final (i, (icon, text)) in facts.indexed) ...[
                  if (i > 0) const SizedBox(width: Space.lg),
                  Icon(icon, size: 20, color: muted),
                  const SizedBox(width: Space.xs),
                  Flexible(
                    child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.bodyMedium),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}
