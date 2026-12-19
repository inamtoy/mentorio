import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/formats.dart';
import '../../../core/l10n.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_segmented_control.dart';
import '../../../core/widgets/async_states.dart';
import '../../../core/widgets/glass_page.dart';
import '../../student/data/student_providers.dart';
import '../domain/homework.dart';
import 'homework_tile.dart';

/// Student Homework tab: New / Submitted / Graded.
class HomeworkScreen extends ConsumerStatefulWidget {
  const HomeworkScreen({super.key});

  @override
  ConsumerState<HomeworkScreen> createState() => _HomeworkScreenState();
}

class _HomeworkScreenState extends ConsumerState<HomeworkScreen> {
  HomeworkStatus _tab = HomeworkStatus.fresh;

  Future<void> _refresh() async {
    try {
      ref.invalidate(myMembershipsProvider);
      await ref.read(myMembershipsProvider.future);
      ref.invalidate(studentHomeworkProvider);
      await ref.read(studentHomeworkProvider.future);
    } on Object {
      // Shown by the list.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final today = tashkentTodayIso();
    final homework = ref.watch(studentHomeworkProvider);
    final items = homework.value?.data ?? const <HomeworkItem>[];
    int count(HomeworkStatus s) => items.where((i) => i.status == s).length;

    return GlassPage(
      title: l.navHomework,
      onRefresh: _refresh,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(Space.page, 0, Space.page, Space.md),
          sliver: SliverToBoxAdapter(
            child: AppSegmentedControl<HomeworkStatus>(
              segments: [
                AppSegment(HomeworkStatus.fresh, l.hwTabNew, count: count(HomeworkStatus.fresh)),
                AppSegment(HomeworkStatus.submitted, l.hwTabSubmitted, count: count(HomeworkStatus.submitted)),
                AppSegment(HomeworkStatus.graded, l.hwTabGraded, count: count(HomeworkStatus.graded)),
              ],
              selected: _tab,
              onChanged: (v) => setState(() => _tab = v),
            ),
          ),
        ),
        ...snapshotSlivers(
          context,
          homework,
          onRetry: () => ref.invalidate(studentHomeworkProvider),
          data: (all) {
            final shown = all.where((i) => i.status == _tab).toList();
            if (shown.isEmpty) {
              return [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: EmptyState(
                      icon: Icons.task_alt_rounded,
                      title: switch (_tab) {
                        HomeworkStatus.fresh => l.hwEmptyNew,
                        HomeworkStatus.submitted => l.hwEmptySubmitted,
                        HomeworkStatus.graded => l.hwEmptyGraded,
                      },
                      body: switch (_tab) {
                        HomeworkStatus.fresh => l.hwEmptyNewHint,
                        HomeworkStatus.submitted => l.hwEmptySubmittedHint,
                        HomeworkStatus.graded => l.hwEmptyGradedHint,
                      },
                    ),
                  ),
                ),
              ];
            }
            return [
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: Space.page),
                sliver: SliverList.separated(
                  itemCount: shown.length,
                  separatorBuilder: (_, _) => const SizedBox(height: Space.md),
                  itemBuilder: (_, i) => HomeworkTile(
                    item: shown[i],
                    todayIso: today,
                    onTap: () => context.push('/student/homework/${shown[i].assignment.id}'),
                  ),
                ),
              ),
            ];
          },
        ),
      ],
    );
  }
}
