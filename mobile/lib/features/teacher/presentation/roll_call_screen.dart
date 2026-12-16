import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/data/cached_fetch.dart';
import '../../../core/format/formats.dart';
import '../../../core/glass/glass_backdrop.dart';
import '../../../core/glass/glass_surface.dart';
import '../../../core/l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/async_states.dart';
import '../../../core/widgets/form_widgets.dart';
import '../../../core/widgets/glass_page.dart';
import '../../attendance/domain/attendance_record.dart';
import '../../attendance/presentation/attendance_labels.dart';
import '../data/teacher_providers.dart';
import '../data/teacher_repository.dart';
import '../domain/roll_call.dart';
import '../domain/roster.dart';
import 'roll_call_controller.dart';

/// Today's roll-call for one group. Everyone starts "present"; one tap on
/// a student marks them absent (tap again to undo), the status chip
/// offers the other statuses. One Save sends the whole sheet. Only today
/// can be marked — the backend enforces the same rule.
class RollCallScreen extends ConsumerStatefulWidget {
  const RollCallScreen({super.key, required this.groupId});
  final String groupId;

  @override
  ConsumerState<RollCallScreen> createState() => _RollCallScreenState();
}

class _RollCallScreenState extends ConsumerState<RollCallScreen> {
  late final String _today = tashkentTodayIso();
  late final RollCallController _controller = RollCallController(
    ref.read(teacherRepositoryProvider),
    group: widget.groupId,
    date: _today,
  );
  bool _opening = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openWhenReady(Snapshot<List<RosterMember>>? roster, Snapshot<List<AttendanceRecord>>? marks) {
    if (_controller.call != null || _opening || roster == null || marks == null) return;
    _opening = true;
    _controller.open(roster: roster.data, saved: marks.data);
  }

  Future<void> _reload() async {
    try {
      ref.invalidate(rosterProvider(widget.groupId));
      ref.invalidate(groupDayMarksProvider(widget.groupId));
      await Future.wait([
        ref.read(rosterProvider(widget.groupId).future),
        ref.read(groupDayMarksProvider(widget.groupId).future),
      ]);
    } on Object {
      // Shown below.
    }
  }

  Future<void> _save() async {
    final ok = await _controller.save();
    if (!ok) return;
    unawaited(HapticFeedback.mediumImpact());
    ref.invalidate(todayMarksProvider);
    ref.invalidate(groupDayMarksProvider(widget.groupId));
  }

  Future<void> _pickStatus(RosterMember m, List<AttendanceStatusOption> options) async {
    final l = context.l10n;
    final current = _controller.call!.statusOf(m.studentProfile);
    final picked = await showModalBottomSheet<String>(
      context: context,
      // Over the tab bar, not under it; scrolls if the list is long.
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.sm),
                child: Text(m.name, style: context.text.titleMedium),
              ),
              for (final o in options)
                ListTile(
                  minTileHeight: 56,
                  leading: Icon(attendanceIcon(o.value), color: attendanceColor(context, o.value)),
                  title: Text(attendanceLabel(l, o.value, fallback: o.label)),
                  trailing: o.value == current ? Icon(Icons.check_rounded, color: context.colors.primary) : null,
                  selected: o.value == current,
                  onTap: () => Navigator.pop(context, o.value),
                ),
              const SizedBox(height: Space.sm),
            ],
          ),
        ),
      ),
    );
    if (picked != null) _controller.set(m.studentProfile, picked);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final roster = ref.watch(rosterProvider(widget.groupId));
    final marks = ref.watch(groupDayMarksProvider(widget.groupId));
    final statuses = ref.watch(attendanceStatusesProvider).value?.data;
    final group = ref.watch(myTeachingGroupsProvider).value?.data.where((g) => g.id == widget.groupId).firstOrNull;
    _openWhenReady(roster.value, marks.value);

    // The server's list when known; otherwise the statuses the backend has
    // always had, so marking works on a first offline open too.
    final options =
        statuses ??
        const [
          AttendanceStatusOption('present', 'Present'),
          AttendanceStatusOption('absent', 'Absent'),
          AttendanceStatusOption('late', 'Late'),
          AttendanceStatusOption('excused', 'Excused'),
        ];

    final loadError = roster.hasError && roster.value == null
        ? roster.error
        : (marks.hasError && marks.value == null ? marks.error : null);
    final stale = roster.value?.savedAt ?? marks.value?.savedAt;

    return GlassBackdrop(
      child: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final call = _controller.call;
          final bottomInset = MediaQuery.paddingOf(context).bottom;
          return Stack(
            children: [
              GlassPage(
                title: group?.name ?? l.rcTitle,
                showBack: true,
                onRefresh: call == null ? _reload : null,
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.md),
                      child: Text(
                        '${l.today}, ${formatIsoDate(_today)}',
                        style: context.text.titleSmall?.copyWith(color: context.colors.onSurfaceVariant),
                      ),
                    ),
                  ),
                  if (stale != null) SliverToBoxAdapter(child: StaleNotice(savedAt: stale)),
                  if (loadError != null)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: ErrorState(error: loadError, onRetry: _reload),
                    )
                  else if (call == null)
                    const SkeletonList(count: 8, itemHeight: 56)
                  else if (call.roster.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: EmptyState(icon: Icons.group_off_outlined, title: l.rcEmptyRoster),
                      ),
                    )
                  else ...[
                    SliverToBoxAdapter(
                      child: _Summary(call: call, options: options),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: Space.lg),
                      sliver: SliverList.separated(
                        itemCount: call.roster.length,
                        separatorBuilder: (_, _) => const SizedBox(height: Space.sm),
                        itemBuilder: (context, i) {
                          final m = call.roster[i];
                          final status = call.statusOf(m.studentProfile);
                          final option = options.where((o) => o.value == status).firstOrNull;
                          return _StudentRow(
                            member: m,
                            status: status,
                            label: attendanceLabel(l, status, fallback: option?.label),
                            enabled: !_controller.saving,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              _controller.toggle(m.studentProfile);
                            },
                            onPick: () => _pickStatus(m, options),
                          );
                        },
                      ),
                    ),
                    // Room for the floating save bar.
                    const SliverToBoxAdapter(child: SizedBox(height: 132)),
                  ],
                ],
              ),
              if (call != null && call.roster.isNotEmpty)
                Positioned(
                  left: Space.lg,
                  right: Space.lg,
                  bottom: bottomInset + Space.sm,
                  child: _SaveBar(controller: _controller, onSave: _save),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.call, required this.options});
  final RollCall call;
  final List<AttendanceStatusOption> options;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final counts = call.counts();
    final order = [for (final o in options) o.value, ...counts.keys.where((k) => !options.any((o) => o.value == k))];
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.sm,
            children: [
              for (final s in order)
                if ((counts[s] ?? 0) > 0)
                  StatusChip(
                    label:
                        '${attendanceLabel(l, s, fallback: options.where((o) => o.value == s).firstOrNull?.label)} · ${counts[s]}',
                    color: attendanceColor(context, s),
                    icon: attendanceIcon(s),
                  ),
            ],
          ),
          const SizedBox(height: Space.sm),
          Text(l.rcHint, style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _StudentRow extends StatelessWidget {
  const _StudentRow({
    required this.member,
    required this.status,
    required this.label,
    required this.enabled,
    required this.onTap,
    required this.onPick,
  });

  final RosterMember member;
  final String status;
  final String label;
  final bool enabled;
  final VoidCallback onTap;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final color = attendanceColor(context, status);
    final isPresent = status == RollCall.present;
    return Card(
      clipBehavior: Clip.antiAlias,
      // An exception is tinted so absentees stand out when scrolling back.
      color: isPresent ? null : Color.alphaBlend(color.withValues(alpha: 0.08), context.colors.surface),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: '${member.name}, $label',
              hint: isPresent ? l.rcTapAbsent : l.rcTapPresent,
              excludeSemantics: true,
              child: InkWell(
                onTap: enabled ? onTap : null,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 60),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.sm),
                    child: Row(
                      children: [
                        Icon(attendanceIcon(status), color: color),
                        const SizedBox(width: Space.md),
                        Expanded(
                          child: Text(
                            member.name,
                            style: context.text.bodyLarge,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: Space.sm),
            child: Semantics(
              button: true,
              label: l.rcPickStatus,
              child: InkWell(
                borderRadius: BorderRadius.circular(Radii.md),
                onTap: enabled ? onPick : null,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: kMinTouchTarget, minWidth: kMinTouchTarget),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Space.xs),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        StatusChip(label: label, color: color),
                        Icon(Icons.expand_more_rounded, size: 20, color: context.colors.onSurfaceVariant),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SaveBar extends StatelessWidget {
  const _SaveBar({required this.controller, required this.onSave});
  final RollCallController controller;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final call = controller.call!;
    final String? note = controller.error != null
        ? '${describeError(l, controller.error!)} ${l.rcDraftKept}'
        : controller.justSaved
        ? l.rcSaved
        : (call.wasSaved && !call.hasUnsavedChanges)
        ? l.rcAlreadySaved
        : null;
    return GlassSurface(
      borderRadius: Radii.lg,
      padding: const EdgeInsets.all(Space.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (note != null)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.sm),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  note,
                  textAlign: TextAlign.center,
                  style: context.text.bodySmall?.copyWith(
                    color: controller.error != null ? context.status.danger : context.colors.onSurface,
                  ),
                ),
              ),
            ),
          BusyButton(
            label: l.rcSaveCount(call.roster.length),
            busy: controller.saving,
            onPressed: call.hasUnsavedChanges || controller.error != null ? onSave : null,
          ),
        ],
      ),
    );
  }
}
