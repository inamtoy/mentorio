import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/auth/auth_controller.dart';
import '../../../core/format/formats.dart';
import '../../../core/l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/async_states.dart';
import '../../../core/widgets/glass_page.dart';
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
          padding: const EdgeInsets.symmetric(horizontal: Space.lg),
          sliver: SliverToBoxAdapter(
            child: _section(
              context,
              lessons.whenData((s) => s.data),
              onRetry: () => ref.invalidate(upcomingLessonsProvider),
              height: 150,
              builder: (all) {
                final next = nextLesson(all, tashkentNowKey());
                if (next == null) return _EmptyCard(icon: Icons.event_busy_rounded, text: l.homeNoUpcoming);
                return _NextLessonCard(lesson: next, today: today, onTap: () => context.go('/student/schedule'));
              },
            ),
          ),
        ),
        SliverToBoxAdapter(child: SectionHeader(l.homeProgress)),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.lg),
          sliver: SliverToBoxAdapter(
            child: Row(
              children: [
                Expanded(
                  child: _StatCard(
                    icon: Icons.fact_check_outlined,
                    label: l.homeAttendance,
                    value: attendance.when(
                      data: (s) => s.data == null ? '—' : '${s.data}%',
                      loading: () => null,
                      error: (_, _) => '—',
                    ),
                    onTap: () => context.go('/student/profile/attendance'),
                  ),
                ),
                const SizedBox(width: Space.md),
                Expanded(
                  child: _StatCard(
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
              ],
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
          padding: const EdgeInsets.symmetric(horizontal: Space.lg),
          sliver: SliverToBoxAdapter(
            child: _section(
              context,
              homework.whenData((s) => s.data),
              onRetry: () => ref.invalidate(studentHomeworkProvider),
              height: 110,
              builder: (items) {
                final soon = dueSoon(items, shiftDays(today, _dueSoonDays)).take(3).toList();
                if (soon.isEmpty) return _EmptyCard(icon: Icons.task_alt_rounded, text: l.homeNothingDue);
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

  /// One home section: skeleton → data, or an inline error with retry.
  Widget _section<T>(
    BuildContext context,
    AsyncValue<T> value, {
    required Widget Function(T data) builder,
    required VoidCallback onRetry,
    required double height,
  }) {
    final data = value.value;
    if (data != null) {
      // A failed refresh keeps the earlier data; say so instead of hiding it.
      if (!value.hasError || value.isLoading) return builder(data);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RefreshFailedNotice(
            error: value.error!,
            onRetry: onRetry,
            padding: const EdgeInsets.only(bottom: Space.md),
          ),
          builder(data),
        ],
      );
    }
    if (value.hasError) {
      return Card(
        child: ErrorState(error: value.error!, onRetry: onRetry),
      );
    }
    return SkeletonBox(height: height);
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
    final rows = <(IconData, String)>[
      if (lesson.room != null) (Icons.meeting_room_outlined, l.lessonRoom(lesson.room!)),
      if (lesson.teacherName.isNotEmpty) (Icons.person_outline_rounded, lesson.teacherName),
    ];
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.lg),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Space.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                relativeDay(l, lesson.date, today),
                style: context.text.labelLarge?.copyWith(color: context.colors.primary),
              ),
              const SizedBox(height: Space.xs),
              Text(
                '${formatTime(lesson.startTime)} – ${formatTime(lesson.endTime)}',
                style: context.text.headlineSmall,
              ),
              const SizedBox(height: Space.xs),
              Text(lesson.title, style: context.text.titleMedium),
              if (lesson.courseName != null && lesson.courseName != lesson.groupName)
                Text(lesson.groupName, style: context.text.bodyMedium?.copyWith(color: muted)),
              if (rows.isNotEmpty) const SizedBox(height: Space.sm),
              for (final (icon, text) in rows)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Row(
                    children: [
                      Icon(icon, size: 18, color: muted),
                      const SizedBox(width: Space.sm),
                      Expanded(child: Text(text, style: context.text.bodyMedium)),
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

class _StatCard extends StatelessWidget {
  const _StatCard({required this.icon, required this.label, required this.value, required this.onTap});
  final IconData icon;
  final String label;

  /// null while loading.
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.lg),
        onTap: onTap,
        child: Semantics(
          button: true,
          label: '$label: ${value ?? context.l10n.loading}',
          excludeSemantics: true,
          child: Padding(
            padding: const EdgeInsets.all(Space.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: context.colors.primary),
                const SizedBox(height: Space.sm),
                value == null
                    ? const SkeletonBox(height: 30, radius: Radii.sm)
                    : Text(value!, style: context.text.headlineSmall),
                const SizedBox(height: 2),
                Text(label, style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(Space.lg),
      child: Row(
        children: [
          Icon(icon, color: context.colors.onSurfaceVariant),
          const SizedBox(width: Space.md),
          Expanded(child: Text(text, style: context.text.bodyLarge)),
        ],
      ),
    ),
  );
}
