import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/formats.dart';
import '../../../core/glass/glass_backdrop.dart';
import '../../../core/l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/async_states.dart';
import '../../../core/widgets/glass_page.dart';
import '../../attendance/domain/attendance_record.dart';
import '../../finance/domain/invoice.dart';
import '../../grades/domain/grade_row.dart';
import '../../groups/domain/group_membership.dart';
import '../data/student_providers.dart';

/// Pages opened from the student's Profile. Each is a pushed page inside
/// the Profile tab, with its own backdrop so it covers the page beneath.

Future<void> _refreshQuietly(Future<Object?> Function() load) async {
  try {
    await load();
  } on Object {
    // The page shows the error itself.
  }
}

Widget _list<T>(List<T> items, Widget Function(T) row) => SliverPadding(
  padding: const EdgeInsets.symmetric(horizontal: Space.lg),
  sliver: SliverList.separated(
    itemCount: items.length,
    separatorBuilder: (_, _) => const SizedBox(height: Space.md),
    itemBuilder: (_, i) => row(items[i]),
  ),
);

Widget _empty(IconData icon, String title) => SliverFillRemaining(
  hasScrollBody: false,
  child: Center(
    child: EmptyState(icon: icon, title: title),
  ),
);

// ── Groups ──────────────────────────────────────────────────────────────

class MyGroupsScreen extends ConsumerWidget {
  const MyGroupsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final value = ref.watch(myMembershipsProvider);
    return GlassBackdrop(
      child: GlassPage(
        title: l.profileGroups,
        showBack: true,
        onRefresh: () => _refreshQuietly(() => ref.refresh(myMembershipsProvider.future)),
        slivers: snapshotSlivers(
          context,
          value,
          onRetry: () => ref.invalidate(myMembershipsProvider),
          data: (all) {
            final sorted = [...all]..sort((a, b) => (a.isActive ? 0 : 1).compareTo(b.isActive ? 0 : 1));
            if (sorted.isEmpty) return [_empty(Icons.groups_outlined, l.groupsEmpty)];
            return [_list(sorted, (m) => _GroupRow(membership: m))];
          },
        ),
      ),
    );
  }
}

class _GroupRow extends StatelessWidget {
  const _GroupRow({required this.membership});
  final GroupMembership membership;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final status = context.status;
    final (label, color) = switch (membership.status) {
      'active' => (l.memberActive, status.success),
      'completed' => (l.memberCompleted, context.colors.primary),
      'suspended' => (l.memberSuspended, status.warning),
      'transferred' => (l.memberTransferred, status.neutral),
      _ => (l.memberDropped, status.neutral),
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(membership.groupName, style: context.text.titleMedium),
                  if (membership.courseName.isNotEmpty)
                    Text(
                      membership.courseName,
                      style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
                    ),
                ],
              ),
            ),
            StatusChip(label: label, color: color),
          ],
        ),
      ),
    );
  }
}

// ── Attendance history ──────────────────────────────────────────────────

String attendanceLabel(AppLocalizations l, String status) => switch (status) {
  'present' => l.attPresent,
  'absent' => l.attAbsent,
  'late' => l.attLate,
  'excused' => l.attExcused,
  'early_leave' => l.attEarlyLeave,
  'sick' => l.attSick,
  _ => status,
};

Color attendanceColor(BuildContext context, String status) => switch (status) {
  'present' => context.status.success,
  'absent' => context.status.danger,
  'late' || 'early_leave' => context.status.warning,
  _ => context.status.neutral,
};

class AttendanceHistoryScreen extends ConsumerWidget {
  const AttendanceHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final state = ref.watch(attendanceHistoryProvider);
    final notifier = ref.read(attendanceHistoryProvider.notifier);
    final summary = ref.watch(attendanceSummaryProvider).value?.data;

    final List<Widget> body;
    if (state.items.isEmpty && state.error != null) {
      body = [
        SliverFillRemaining(
          hasScrollBody: false,
          child: ErrorState(error: state.error!, onRetry: notifier.refresh),
        ),
      ];
    } else if (state.items.isEmpty && state.loading) {
      body = [const SkeletonList(count: 6, itemHeight: 64)];
    } else if (state.items.isEmpty) {
      body = [_empty(Icons.fact_check_outlined, l.attendanceEmpty)];
    } else {
      body = [
        if (summary != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.md),
              child: Text(l.attendanceRate(summary), style: context.text.titleMedium),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.lg),
          sliver: SliverList.separated(
            itemCount: state.items.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: Space.sm),
            itemBuilder: (context, i) {
              if (i == state.items.length) {
                if (state.error != null) {
                  return Center(
                    child: TextButton.icon(
                      onPressed: notifier.loadMore,
                      icon: const Icon(Icons.refresh_rounded),
                      label: Text('${describeError(l, state.error!)} ${l.retry}'),
                    ),
                  );
                }
                if (!state.hasMore) return const SizedBox.shrink();
                // Reaching the end of what's loaded asks for the next page.
                WidgetsBinding.instance.addPostFrameCallback((_) => notifier.loadMore());
                return const Padding(
                  padding: EdgeInsets.all(Space.lg),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              return _AttendanceRow(record: state.items[i]);
            },
          ),
        ),
      ];
    }

    return GlassBackdrop(
      child: GlassPage(
        title: l.profileAttendance,
        showBack: true,
        onRefresh: () async {
          await notifier.refresh();
          await _refreshQuietly(() => ref.refresh(attendanceSummaryProvider.future));
        },
        slivers: body,
      ),
    );
  }
}

class _AttendanceRow extends StatelessWidget {
  const _AttendanceRow({required this.record});
  final AttendanceRecord record;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final color = attendanceColor(context, record.status);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.md),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(formatIsoDate(record.date), style: context.text.titleSmall),
                  Text(
                    record.courseName.isNotEmpty ? '${record.courseName} · ${record.groupName}' : record.groupName,
                    style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
                  ),
                  if (record.notes != null) Text(record.notes!, style: context.text.bodySmall),
                ],
              ),
            ),
            StatusChip(label: attendanceLabel(l, record.status), color: color),
          ],
        ),
      ),
    );
  }
}

// ── Grades ──────────────────────────────────────────────────────────────

class GradesScreen extends ConsumerWidget {
  const GradesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final value = ref.watch(gradeSummaryProvider);
    return GlassBackdrop(
      child: GlassPage(
        title: l.profileGrades,
        showBack: true,
        onRefresh: () => _refreshQuietly(() => ref.refresh(gradeSummaryProvider.future)),
        slivers: snapshotSlivers(
          context,
          value,
          onRetry: () => ref.invalidate(gradeSummaryProvider),
          skeletonHeight: 140,
          data: (rows) =>
              rows.isEmpty ? [_empty(Icons.grade_outlined, l.gradesEmpty)] : [_list(rows, (r) => _GradeCard(row: r))],
        ),
      ),
    );
  }
}

String _pct(double? v) => v == null ? '—' : '${v.round()}%';

class _GradeCard extends StatelessWidget {
  const _GradeCard({required this.row});
  final GradeRow row;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final muted = context.colors.onSurfaceVariant;
    final trendIcon = switch (row.trend) {
      'up' => (Icons.trending_up_rounded, context.status.success, l.trendUp),
      'down' => (Icons.trending_down_rounded, context.status.danger, l.trendDown),
      'stable' => (Icons.trending_flat_rounded, muted, l.trendStable),
      _ => null,
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(row.subject.isNotEmpty ? row.subject : row.groupName, style: context.text.titleMedium),
                      Text(
                        [
                          if (row.subject.isNotEmpty) row.groupName,
                          row.teacherName,
                        ].where((s) => s.isNotEmpty).join(' · '),
                        style: context.text.bodyMedium?.copyWith(color: muted),
                      ),
                    ],
                  ),
                ),
                Semantics(
                  label: '${l.gradeFinal}: ${_pct(row.finalGrade)}',
                  excludeSemantics: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (trendIcon != null)
                            Tooltip(
                              message: trendIcon.$3,
                              child: Icon(trendIcon.$1, color: trendIcon.$2, size: 20),
                            ),
                          const SizedBox(width: Space.xs),
                          Text(_pct(row.finalGrade), style: context.text.headlineSmall),
                        ],
                      ),
                      Text(l.gradeFinal, style: context.text.bodySmall?.copyWith(color: muted)),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: Space.xl),
            Row(
              children: [
                _Metric(label: l.gradeHomework, value: _pct(row.assignmentAvg)),
                _Metric(label: l.gradeExams, value: _pct(row.examAvg)),
                _Metric(label: l.homeAttendance, value: _pct(row.attendancePct)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: context.text.titleMedium),
        Text(label, style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant)),
      ],
    ),
  );
}

// ── Payments (view only) ────────────────────────────────────────────────

class PaymentsScreen extends ConsumerWidget {
  const PaymentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final value = ref.watch(myInvoicesProvider);
    return GlassBackdrop(
      child: GlassPage(
        title: l.profilePayments,
        showBack: true,
        onRefresh: () => _refreshQuietly(() => ref.refresh(myInvoicesProvider.future)),
        slivers: snapshotSlivers(
          context,
          value,
          onRetry: () => ref.invalidate(myInvoicesProvider),
          data: (invoices) {
            if (invoices.isEmpty) return [_empty(Icons.receipt_long_outlined, l.paymentsEmpty)];
            final debt = invoices.where((i) => i.isOpen).fold<num>(0, (sum, i) => sum + i.balance);
            return [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.md),
                sliver: SliverToBoxAdapter(child: _BalanceCard(debt: debt)),
              ),
              _list(invoices, (i) => _InvoiceRow(invoice: i)),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(Space.lg),
                  child: Text(
                    l.paymentsWebHint,
                    textAlign: TextAlign.center,
                    style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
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

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.debt});
  final num debt;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final owes = debt > 0;
    final color = owes ? context.status.danger : context.status.success;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: Row(
          children: [
            Icon(owes ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded, color: color, size: 32),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(owes ? l.paymentsDebt : l.paymentsAllPaid, style: context.text.titleMedium),
                  if (owes)
                    Text(l.currencySum(formatAmount(debt)), style: context.text.headlineSmall?.copyWith(color: color)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InvoiceRow extends StatelessWidget {
  const _InvoiceRow({required this.invoice});
  final Invoice invoice;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final s = context.status;
    final muted = context.colors.onSurfaceVariant;
    final (label, color) = switch (invoice.status) {
      'paid' => (l.invPaid, s.success),
      'partially_paid' => (l.invPartial, s.warning),
      'overdue' => (l.invOverdue, s.danger),
      'cancelled' => (l.invCancelled, s.neutral),
      'refunded' => (l.invRefunded, s.neutral),
      'draft' => (l.invDraft, s.neutral),
      _ => (l.invPending, context.colors.primary),
    };
    final period = invoice.billingPeriod;
    final title = invoice.groupName ?? invoice.number;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(title, style: context.text.titleMedium)),
                StatusChip(label: label, color: color),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              [
                if (period != null && period.length >= 7) l.invPeriod(period.substring(5, 7), period.substring(0, 4)),
                l.invDue(formatIsoDate(invoice.dueDate)),
              ].join(' · '),
              style: context.text.bodyMedium?.copyWith(color: muted),
            ),
            const SizedBox(height: Space.md),
            Row(
              children: [
                _Metric(label: l.invTotal, value: l.currencySum(formatAmount(invoice.total))),
                _Metric(label: l.invPaidAmount, value: l.currencySum(formatAmount(invoice.paid))),
                if (invoice.isOpen) _Metric(label: l.invBalance, value: l.currencySum(formatAmount(invoice.balance))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
