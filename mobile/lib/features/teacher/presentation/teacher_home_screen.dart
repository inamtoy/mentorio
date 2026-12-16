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
import '../../../core/widgets/home_widgets.dart';
import '../../schedule/domain/lesson.dart';
import '../../schedule/presentation/lesson_tile.dart';
import '../../schedule/presentation/week_strip.dart';
import '../data/teacher_providers.dart';

/// Teacher Home: today's classes, each with its roll-call state and a
/// one-tap way into it, plus what still needs doing (unmarked classes,
/// ungraded work).
class TeacherHomeScreen extends ConsumerWidget {
  const TeacherHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final user = ref.watch(currentUserProvider);
    final today = tashkentTodayIso();
    final monday = mondayOf(today);
    final week = ref.watch(teacherWeekProvider(monday));
    final marks = ref.watch(todayMarksProvider);
    final homework = ref.watch(teacherHomeworkProvider);

    Future<void> refresh() async {
      try {
        ref.invalidate(myTeachingGroupsProvider);
        await ref.read(myTeachingGroupsProvider.future);
        ref
          ..invalidate(teacherWeekProvider(monday))
          ..invalidate(todayMarksProvider)
          ..invalidate(teacherHomeworkProvider);
        await Future.wait([
          ref.read(teacherWeekProvider(monday).future),
          ref.read(todayMarksProvider.future),
          ref.read(teacherHomeworkProvider.future),
        ]);
      } on Object {
        // Each section shows its own error.
      }
    }

    List<Lesson> todays(List<Lesson> all) => all.where((x) => x.date == today).toList();
    final marked = marks.value?.data ?? const <String, int>{};
    int unmarked(List<Lesson> all) => todays(all)
        .where((x) => x.status != LessonStatus.cancelled && (marked[x.group] ?? 0) == 0)
        .map((x) => x.group)
        .toSet()
        .length;

    final staleAt = [
      week.value?.savedAt,
      marks.value?.savedAt,
      homework.value?.savedAt,
    ].whereType<DateTime>().firstOrNull;

    return GlassPage(
      title: user == null ? l.navHome : l.greeting(user.firstName),
      showMark: true,
      onRefresh: refresh,
      slivers: [
        if (staleAt != null) SliverToBoxAdapter(child: StaleNotice(savedAt: staleAt)),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.lg),
          sliver: SliverToBoxAdapter(
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: StatCard(
                      icon: Icons.fact_check_outlined,
                      label: l.thStatUnmarked,
                      value: week.value == null || marks.value == null
                          ? (week.hasError || marks.hasError ? '—' : null)
                          : '${unmarked(week.value!.data)}',
                    ),
                  ),
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: StatCard(
                      icon: Icons.rate_review_outlined,
                      label: l.thStatUngraded,
                      value: homework.when(
                        data: (s) => '${s.data.fold<int>(0, (n, a) => n + a.ungraded)}',
                        loading: () => null,
                        error: (_, _) => '—',
                      ),
                      onTap: () => context.go('/teacher/homework'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SectionHeader(
            '${l.thTodayLessons} · ${formatIsoDate(today)}',
            trailing: TextButton(onPressed: () => context.push('/teacher/profile/schedule'), child: Text(l.thMyWeek)),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.lg),
          sliver: SliverToBoxAdapter(
            child: asyncSection(
              context,
              week.whenData((s) => todays(s.data)),
              onRetry: () => ref.invalidate(teacherWeekProvider(monday)),
              height: 140,
              builder: (lessons) {
                if (lessons.isEmpty) {
                  return InlineEmptyCard(icon: Icons.event_available_rounded, text: l.thNoLessonsToday);
                }
                final current = nextLesson(lessons, tashkentNowKey());
                return Column(
                  children: [
                    for (final lesson in lessons)
                      Padding(
                        padding: const EdgeInsets.only(bottom: Space.md),
                        child: LessonTile(
                          lesson: lesson,
                          showTeacher: false,
                          highlight: lesson == current,
                          footer: lesson.status == LessonStatus.cancelled
                              ? null
                              : _AttendanceAction(
                                  marked: marks.value == null ? null : (marked[lesson.group] ?? 0) > 0,
                                  onTap: () => context.push('/teacher/home/attendance/${lesson.group}'),
                                ),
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

class _AttendanceAction extends StatelessWidget {
  const _AttendanceAction({required this.marked, required this.onTap});

  /// null while today's marks load.
  final bool? marked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final done = marked ?? false;
    // State on its own line, then a full-width button: an easy target in
    // a hurry, and no overflow in Russian or with large text.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (marked != null) ...[
          StatusChip(
            label: done ? l.thAttendanceDone : l.thAttendanceTodo,
            color: done ? context.status.success : context.status.warning,
            icon: done ? Icons.check_rounded : Icons.pending_outlined,
          ),
          const SizedBox(height: Space.md),
        ],
        SizedBox(
          width: double.infinity,
          child: done
              ? OutlinedButton(onPressed: onTap, child: Text(l.thEditAttendance))
              : FilledButton(onPressed: onTap, child: Text(l.thTakeAttendance)),
        ),
      ],
    );
  }
}
