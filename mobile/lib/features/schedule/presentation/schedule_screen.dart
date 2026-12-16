import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/formats.dart';
import '../../../core/l10n.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/async_states.dart';
import '../../../core/widgets/glass_page.dart';
import '../../student/data/student_providers.dart';
import '../domain/lesson.dart';
import 'lesson_tile.dart';
import 'week_strip.dart';

/// Student Schedule tab: a week strip and the selected day's lessons.
/// A week is one request; it opens from cache when offline.
class ScheduleScreen extends ConsumerStatefulWidget {
  const ScheduleScreen({super.key});

  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen> {
  late String _today = tashkentTodayIso();
  late String _selected = _today;

  String get _monday => mondayOf(_selected);

  Future<void> _refresh() async {
    try {
      ref.invalidate(myMembershipsProvider);
      await ref.read(myMembershipsProvider.future);
      ref.invalidate(weekLessonsProvider(_monday));
      await ref.read(weekLessonsProvider(_monday).future);
    } on Object {
      // The error is shown by the list itself.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    _today = tashkentTodayIso();
    final week = ref.watch(weekLessonsProvider(_monday));
    final lessons = week.value?.data ?? const <Lesson>[];
    final busyDays = {
      for (final x in lessons)
        if (x.status != LessonStatus.cancelled) x.date,
    };
    final dayLessons = lessons.where((x) => x.date == _selected).toList()
      ..sort((a, b) => a.startKey.compareTo(b.startKey));
    final current = _selected == _today ? nextLesson(dayLessons, tashkentNowKey()) : null;

    return GlassPage(
      title: l.navSchedule,
      onRefresh: _refresh,
      actions: [
        if (_monday != mondayOf(_today))
          TextButton(onPressed: () => setState(() => _selected = _today), child: Text(l.today)),
      ],
      slivers: [
        SliverToBoxAdapter(
          child: WeekStrip(
            monday: _monday,
            selected: _selected,
            today: _today,
            busyDays: busyDays,
            onSelect: (day) => setState(() => _selected = day),
            onWeek: (step) => setState(() => _selected = shiftDays(_selected, 7 * step)),
          ),
        ),
        // The day header sits inside the data slivers so an offline notice
        // (added by snapshotSlivers) appears above it, not between it and
        // its lessons.
        ...snapshotSlivers(
          context,
          week,
          onRetry: () => ref.invalidate(weekLessonsProvider(_monday)),
          skeletonCount: 3,
          data: (_) => [
            SliverToBoxAdapter(child: SectionHeader(relativeDay(l, _selected, _today))),
            if (dayLessons.isEmpty)
              SliverToBoxAdapter(
                child: EmptyState(icon: Icons.event_available_rounded, title: l.noLessonsDay),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: Space.lg),
                sliver: SliverList.separated(
                  itemCount: dayLessons.length,
                  separatorBuilder: (_, _) => const SizedBox(height: Space.md),
                  itemBuilder: (_, i) => LessonTile(lesson: dayLessons[i], highlight: dayLessons[i] == current),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
