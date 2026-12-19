import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/glass/glass_container.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/data/cached_fetch.dart';
import '../../../core/format/formats.dart';
import '../../../core/glass/glass_backdrop.dart';
import '../../../core/l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/async_states.dart';
import '../../../core/widgets/glass_page.dart';
import '../../../core/widgets/section_header.dart';
import '../../schedule/domain/lesson.dart';
import '../../schedule/presentation/schedule_screen.dart';
import '../data/teacher_providers.dart';
import '../domain/roster.dart';

/// The teacher's week, opened from Profile (and from Home's "My week").
class TeacherWeekScreen extends StatelessWidget {
  const TeacherWeekScreen({super.key});

  static FutureProvider<Snapshot<List<Lesson>>> _week(String monday) => teacherWeekProvider(monday);

  static Future<void> _base(WidgetRef ref) async {
    ref.invalidate(myTeachingGroupsProvider);
    await ref.read(myTeachingGroupsProvider.future);
  }

  @override
  Widget build(BuildContext context) => GlassBackdrop(
    child: ScheduleScreen(
      weekOf: _week,
      refreshBase: _base,
      title: context.l10n.profileMyWeek,
      showBack: true,
      showTeacher: false,
    ),
  );
}

String salaryTypeLabel(AppLocalizations l, String type) => switch (type) {
  'fixed' => l.salaryFixed,
  'hourly' => l.salaryHourly,
  'per_lesson' => l.salaryPerLesson,
  'per_student' => l.salaryPerStudent,
  'percentage' => l.salaryPercentage,
  _ => type,
};

String salaryAmount(AppLocalizations l, SalaryRate r) =>
    r.type == 'percentage' ? '${r.percentage ?? 0}%' : l.currencySum(formatAmount(r.amount));

/// The teacher's salary terms. View only: only a center admin changes them.
class SalaryScreen extends ConsumerWidget {
  const SalaryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final value = ref.watch(mySalaryProvider);
    final muted = context.colors.onSurfaceVariant;
    return GlassBackdrop(
      child: GlassPage(
        title: l.profileSalary,
        showBack: true,
        onRefresh: () async {
          try {
            ref.invalidate(mySalaryProvider);
            await ref.read(mySalaryProvider.future);
          } on Object {
            // Shown on the page.
          }
        },
        slivers: snapshotSlivers(
          context,
          value,
          onRetry: () => ref.invalidate(mySalaryProvider),
          data: (rates) {
            final current = rates.where((r) => r.isActive).firstOrNull;
            final history = rates.where((r) => r != current).toList();
            if (current == null && history.isEmpty) {
              return [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: EmptyState(icon: Icons.account_balance_wallet_outlined, title: l.salaryEmpty),
                  ),
                ),
              ];
            }
            return [
              if (current != null) ...[
                SliverToBoxAdapter(child: SectionHeader(l.salaryCurrent)),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.page),
                  sliver: SliverToBoxAdapter(
                    child: GlassCard(
                      child: Padding(
                        padding: const EdgeInsets.all(Space.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(salaryAmount(l, current), style: context.text.headlineSmall),
                            Text(salaryTypeLabel(l, current.type), style: context.text.bodyLarge),
                            const SizedBox(height: Space.sm),
                            Text(
                              l.salarySince(formatIsoDate(current.effectiveFrom)),
                              style: context.text.bodyMedium?.copyWith(color: muted),
                            ),
                            if (current.notes != null) ...[
                              const Divider(height: Space.xl),
                              Text(current.notes!, style: context.text.bodyMedium),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              if (history.isNotEmpty) ...[
                SliverToBoxAdapter(child: SectionHeader(l.salaryHistory)),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.page),
                  sliver: SliverList.separated(
                    itemCount: history.length,
                    separatorBuilder: (_, _) => const SizedBox(height: Space.sm),
                    itemBuilder: (context, i) {
                      final r = history[i];
                      return GlassCard(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${salaryAmount(l, r)} · ${salaryTypeLabel(l, r.type)}',
                                style: context.text.bodyLarge,
                              ),
                              Text(
                                [
                                  formatIsoDate(r.effectiveFrom),
                                  if (r.effectiveTo != null) formatIsoDate(r.effectiveTo!),
                                ].join(' – '),
                                style: context.text.bodySmall?.copyWith(color: muted),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(Space.lg),
                  child: Text(
                    l.salaryViewOnly,
                    textAlign: TextAlign.center,
                    style: context.text.bodySmall?.copyWith(color: muted),
                  ),
                ),
              ),
            ];
          },
        ),
      ),
    );
  }
}
