import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/data/cached_fetch.dart';
import '../../../core/format/formats.dart';
import '../../../core/l10n.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/async_states.dart';
import '../../../core/widgets/glass_page.dart';
import '../../../core/widgets/section_header.dart';
import '../../student/data/student_providers.dart';
import '../domain/lesson.dart';
import 'lesson_tile.dart';
import 'week_strip.dart';

/// Weekly schedule: a week strip and the selected day's lessons. The
/// student Schedule tab and the teacher's "My week" both use it, each with
/// its own week source. A week is one request; it opens from cache offline.
class ScheduleScreen extends ConsumerStatefulWidget {
  const ScheduleScreen({
    super.key,
    required this.weekOf,
    required this.refreshBase,
    this.title,
    this.showBack = false,
    this.showTeacher = true,
  });

  /// The student's lessons (their active groups).
  const ScheduleScreen.student({Key? key}) : this(key: key, weekOf: _studentWeek, refreshBase: _studentBase);

  final FutureProvider<Snapshot<List<Lesson>>> Function(String mondayIso) weekOf;

  /// Reloads what the week depends on (memberships, groups) before the week.
  final Future<void> Function(WidgetRef ref) refreshBase;
  final String? title;
  final bool showBack;
  final bool showTeacher;

  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

FutureProvider<Snapshot<List<Lesson>>> _studentWeek(String monday) => weekLessonsProvider(monday);

Future<void> _studentBase(WidgetRef ref) async {
  ref.invalidate(myMembershipsProvider);
  await ref.read(myMembershipsProvider.future);
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen> {
  late String _today = tashkentTodayIso();
  late String _selected = _today;

  String get _monday => mondayOf(_selected);

  Future<void> _refresh() async {
    try {
      await widget.refreshBase(ref);
      ref.invalidate(widget.weekOf(_monday));
      await ref.read(widget.weekOf(_monday).future);
    } on Object {
      // The error is shown by the list itself.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    _today = tashkentTodayIso();
    final week = ref.watch(widget.weekOf(_monday));
    final lessons = week.value?.data ?? const <Lesson>[];
    final busyDays = {
      for (final x in lessons)
        if (x.status != LessonStatus.cancelled) x.date,
    };
    final dayLessons = lessons.where((x) => x.date == _selected).toList()
      ..sort((a, b) => a.startKey.compareTo(b.startKey));
    final current = _selected == _today ? nextLesson(dayLessons, tashkentNowKey()) : null;

    return GlassPage(
      title: widget.title ?? l.navSchedule,
      showBack: widget.showBack,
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
          onRetry: () => ref.invalidate(widget.weekOf(_monday)),
          skeletonCount: 3,
          data: (_) => [
            SliverToBoxAdapter(child: SectionHeader(relativeDay(l, _selected, _today))),
            if (dayLessons.isEmpty)
              SliverToBoxAdapter(
                child: EmptyState(icon: Icons.event_available_rounded, title: l.noLessonsDay),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: Space.page),
                sliver: SliverList.separated(
                  itemCount: dayLessons.length,
                  separatorBuilder: (_, _) => const SizedBox(height: Space.md),
                  itemBuilder: (_, i) => LessonTile(
                    lesson: dayLessons[i],
                    highlight: dayLessons[i] == current,
                    showTeacher: widget.showTeacher,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
