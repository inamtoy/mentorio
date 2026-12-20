import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/glass/glass_container.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/formats.dart';
import '../../../core/glass/glass_backdrop.dart';
import '../../../core/l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/async_states.dart';
import '../../../core/widgets/glass_page.dart';
import '../../../core/widgets/section_header.dart';
import '../../schedule/presentation/week_strip.dart';
import '../data/teacher_providers.dart';
import '../domain/roster.dart';
import '../domain/teaching_group.dart';

/// "Mon, Wed, Fri · 14:00–15:30" in the app's language; null without a
/// regular timetable.
String? groupTimetable(AppLocalizations l, TeachingGroup g) {
  if (g.daysOfWeek.isEmpty || g.startTime == null || g.endTime == null) return null;
  const order = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  final days = [
    for (final (i, code) in order.indexed)
      if (g.daysOfWeek.contains(code)) weekdayShort(l, i + 1),
  ];
  final when = days.length == 7 ? l.everyDay : days.join(', ');
  return '$when · ${formatTime(g.startTime!)}–${formatTime(g.endTime!)}';
}

(String, Color) groupStatus(BuildContext context, String status) {
  final l = context.l10n;
  final s = context.status;
  return switch (status) {
    'active' => (l.groupActive, s.success),
    'forming' => (l.groupForming, context.colors.primary),
    'completed' => (l.groupCompleted, s.neutral),
    'cancelled' => (l.groupCancelled, s.danger),
    _ => (l.groupArchived, s.neutral),
  };
}

Future<void> _quietly(Future<void> Function() f) async {
  try {
    await f();
  } on Object {
    // Shown on the page.
  }
}

/// Teacher Groups tab: the groups they teach, running ones first.
class TeacherGroupsScreen extends ConsumerWidget {
  const TeacherGroupsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final value = ref.watch(myTeachingGroupsProvider);
    return GlassPage(
      title: l.navGroups,
      onRefresh: () => _quietly(() async {
        ref.invalidate(myTeachingGroupsProvider);
        await ref.read(myTeachingGroupsProvider.future);
      }),
      slivers: snapshotSlivers(
        context,
        value,
        onRetry: () => ref.invalidate(myTeachingGroupsProvider),
        data: (groups) => groups.isEmpty
            ? [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: EmptyState(icon: Icons.groups_outlined, title: l.groupsEmptyTeacher),
                  ),
                ),
              ]
            : [
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.page),
                  sliver: SliverList.separated(
                    itemCount: groups.length,
                    separatorBuilder: (_, _) => const SizedBox(height: Space.md),
                    itemBuilder: (context, i) =>
                        _GroupCard(group: groups[i], onTap: () => context.push('/teacher/groups/${groups[i].id}')),
                  ),
                ),
              ],
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.group, required this.onTap});
  final TeachingGroup group;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final muted = context.colors.onSurfaceVariant;
    final (label, color) = groupStatus(context, group.status);
    final timetable = groupTimetable(l, group);
    return GlassCard(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Space.lg),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(group.name, style: context.text.titleMedium),
                    if (group.courseName.isNotEmpty)
                      Text(group.courseName, style: context.text.bodyMedium?.copyWith(color: muted)),
                    const SizedBox(height: Space.sm),
                    Text(timetable ?? l.groupNoTimetable, style: context.text.bodyMedium),
                    Text(l.groupStudents(group.enrolledCount), style: context.text.bodyMedium?.copyWith(color: muted)),
                    const SizedBox(height: Space.sm),
                    StatusChip(label: label, color: color),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: muted),
            ],
          ),
        ),
      ),
    );
  }
}

/// One group: its timetable, the roster, and today's roll-call.
class TeacherGroupScreen extends ConsumerWidget {
  const TeacherGroupScreen({super.key, required this.groupId});
  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final group = ref.watch(myTeachingGroupsProvider).value?.data.where((g) => g.id == groupId).firstOrNull;
    final roster = ref.watch(rosterProvider(groupId));
    final muted = context.colors.onSurfaceVariant;

    return GlassBackdrop(
      child: GlassPage(
        title: group?.name ?? l.navGroups,
        showBack: true,
        onRefresh: () => _quietly(() async {
          ref.invalidate(rosterProvider(groupId));
          await ref.read(rosterProvider(groupId).future);
        }),
        slivers: [
          if (group != null)
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: Space.page),
              sliver: SliverToBoxAdapter(
                child: GlassCard(
                  child: Padding(
                    padding: const EdgeInsets.all(Space.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (group.courseName.isNotEmpty) Text(group.courseName, style: context.text.titleMedium),
                        const SizedBox(height: Space.sm),
                        for (final (icon, text) in [
                          (Icons.schedule_rounded, groupTimetable(l, group) ?? l.groupNoTimetable),
                          if (group.room != null) (Icons.meeting_room_outlined, l.lessonRoom(group.room!)),
                          (Icons.people_outline_rounded, l.groupStudents(group.enrolledCount)),
                        ])
                          Padding(
                            padding: const EdgeInsets.only(top: Space.xs),
                            child: Row(
                              children: [
                                Icon(icon, size: 18, color: muted),
                                const SizedBox(width: Space.sm),
                                Expanded(child: Text(text, style: context.text.bodyMedium)),
                              ],
                            ),
                          ),
                        if (group.isRunning) ...[
                          const SizedBox(height: Space.lg),
                          FilledButton.icon(
                            onPressed: () => context.push('/teacher/groups/$groupId/attendance'),
                            icon: const Icon(Icons.fact_check_outlined),
                            label: Text(l.thTakeAttendance),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          SliverToBoxAdapter(child: SectionHeader(l.groupRoster)),
          ...snapshotSlivers(
            context,
            roster,
            onRetry: () => ref.invalidate(rosterProvider(groupId)),
            skeletonHeight: 64,
            data: (members) => members.isEmpty
                ? [
                    SliverToBoxAdapter(
                      child: EmptyState(icon: Icons.group_off_outlined, title: l.rcEmptyRoster),
                    ),
                  ]
                : [
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: Space.page),
                      sliver: SliverList.separated(
                        itemCount: members.length,
                        separatorBuilder: (_, _) => const SizedBox(height: Space.sm),
                        itemBuilder: (_, i) => _MemberRow(member: members[i], index: i + 1),
                      ),
                    ),
                  ],
          ),
        ],
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({required this.member, required this.index});
  final RosterMember member;
  final int index;

  @override
  Widget build(BuildContext context) {
    final muted = context.colors.onSurfaceVariant;
    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.md),
        child: Row(
          children: [
            SizedBox(
              width: 28,
              child: Text('$index', style: context.text.bodyMedium?.copyWith(color: muted)),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(member.name, style: context.text.bodyLarge),
                  Text(
                    [member.loginId, ?member.phone].where((s) => s.isNotEmpty).join(' · '),
                    style: context.text.bodySmall?.copyWith(color: muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
