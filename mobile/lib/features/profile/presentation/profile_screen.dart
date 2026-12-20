import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/glass/glass_container.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/auth/auth_controller.dart';
import '../../../core/auth/session.dart';
import '../../../core/l10n.dart';
import '../../../core/settings/app_settings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_segmented_control.dart';
import '../../../core/widgets/glass_dialog.dart';
import '../../../core/widgets/glass_page.dart';
import '../../../core/widgets/menu_tile.dart';
import '../../../core/widgets/section_header.dart';
import '../../student/data/student_providers.dart';
import '../../teacher/data/teacher_providers.dart';

/// Profile tab: who is signed in, the student's own records (groups,
/// attendance, grades, payments), then language, theme, sign-out.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final user = ref.watch(currentUserProvider);
    final settings = ref.watch(appSettingsProvider);
    final controller = ref.read(appSettingsProvider.notifier);
    final currentLocale = settings.locale ?? Localizations.localeOf(context);

    return GlassPage(
      title: l.navProfile,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.page),
          sliver: SliverList.list(
            children: [
              if (user != null) _UserCard(user: user),
              if (user?.role == AppRole.student) ...[
                const _StudentDetails(),
                SectionHeader(l.profileRecords, inset: false),
                MenuCard(
                  children: [
                    MenuTile(
                      icon: Icons.groups_outlined,
                      label: l.profileGroups,
                      onTap: () => context.push('/student/profile/groups'),
                    ),
                    MenuTile(
                      icon: Icons.fact_check_outlined,
                      label: l.profileAttendance,
                      onTap: () => context.push('/student/profile/attendance'),
                    ),
                    MenuTile(
                      icon: Icons.grade_outlined,
                      label: l.profileGrades,
                      onTap: () => context.push('/student/profile/grades'),
                    ),
                    MenuTile(
                      icon: Icons.receipt_long_outlined,
                      label: l.profilePayments,
                      onTap: () => context.push('/student/profile/payments'),
                    ),
                  ],
                ),
              ],
              if (user?.role == AppRole.teacher) ...[
                SectionHeader(l.profileWork, inset: false),
                MenuCard(
                  children: [
                    MenuTile(
                      icon: Icons.calendar_month_outlined,
                      label: l.profileMyWeek,
                      onTap: () => context.push('/teacher/profile/schedule'),
                    ),
                    MenuTile(
                      icon: Icons.account_balance_wallet_outlined,
                      label: l.profileSalary,
                      onTap: () => context.push('/teacher/profile/salary'),
                    ),
                  ],
                ),
              ],
              SectionHeader(l.settingsTitle, inset: false),
              MenuCard(
                children: [
                  _Setting(
                    label: l.language,
                    child: AppSegmentedControl<String>(
                      segments: [AppSegment('uz', l.languageUz), AppSegment('ru', l.languageRu)],
                      selected: currentLocale.languageCode,
                      onChanged: (v) => controller.setLocale(Locale(v)),
                    ),
                  ),
                  _Setting(
                    label: l.theme,
                    child: AppSegmentedControl<ThemeMode>(
                      segments: [
                        AppSegment(ThemeMode.system, l.themeSystem),
                        AppSegment(ThemeMode.light, l.themeLight),
                        AppSegment(ThemeMode.dark, l.themeDark),
                      ],
                      selected: settings.themeMode,
                      onChanged: controller.setThemeMode,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Space.xl),
              const _SignOutButton(),
            ],
          ),
        ),
      ],
    );
  }
}

class _SignOutButton extends ConsumerStatefulWidget {
  const _SignOutButton();

  @override
  ConsumerState<_SignOutButton> createState() => _SignOutButtonState();
}

class _SignOutButtonState extends ConsumerState<_SignOutButton> {
  /// From the tap until "Cancel"; for good once confirmed.
  bool _blocked = false;

  Future<void> _signOut() async {
    final l = context.l10n;
    setState(() => _blocked = true);
    final ok = await showGlassConfirm(
      context,
      title: l.logoutConfirmTitle,
      body: l.logoutConfirmBody,
      confirmLabel: l.logout,
      destructive: true,
      instantConfirm: true,
    );
    if (!mounted) return;
    if (ok) {
      // Only changes the auth state: the router's redirect does the rest.
      unawaited(ref.read(authControllerProvider.notifier).logout());
    } else {
      setState(() => _blocked = false);
    }
  }

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    style: OutlinedButton.styleFrom(foregroundColor: context.status.danger),
    icon: const Icon(Icons.logout_rounded),
    label: Text(context.l10n.logout),
    onPressed: _blocked ? null : _signOut,
  );
}

class _UserCard extends ConsumerWidget {
  const _UserCard({required this.user});
  final SessionUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final teacher = user.role == AppRole.teacher;
    final phone = teacher ? null : ref.watch(myStudentProfileProvider).value?.data.phone;
    final groups = teacher
        ? ref.watch(myTeachingGroupsProvider).value?.data.where((g) => g.isRunning).length
        : ref.watch(myMembershipsProvider).value?.data.where((m) => m.isActive).length;
    final initials = user.fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0])
        .join();
    final muted = context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant);
    return GlassCard(
      padding: const EdgeInsets.all(Space.lg),
      child: Row(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: context.colors.primary.withValues(alpha: 0.12),
            child: MediaQuery.withNoTextScaling(
              child: Text(
                initials.toUpperCase(),
                style: context.text.titleLarge?.copyWith(color: context.colors.primary),
              ),
            ),
          ),
          const SizedBox(width: Space.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user.fullName, style: context.text.titleLarge, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: Space.xs),
                Text(phone ?? 'ID: ${user.loginId}', style: muted, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(
                  [teacher ? l.roleTeacher : l.roleStudent, if (groups != null) l.groupsCount(groups)].join(' · '),
                  style: muted,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Setting extends StatelessWidget {
  const _Setting({required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(Space.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: context.text.titleMedium),
        const SizedBox(height: Space.md),
        child,
      ],
    ),
  );
}

/// Student code and branch (the phone is in the card above) — from the student's own record.
class _StudentDetails extends ConsumerWidget {
  const _StudentDetails();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final profile = ref.watch(myStudentProfileProvider).value?.data;
    if (profile == null) return const SizedBox.shrink();
    final rows = <(IconData, String, String)>[
      if (profile.studentCode != null) (Icons.badge_outlined, l.profileStudentCode, profile.studentCode!),
      if (profile.branchName != null) (Icons.apartment_outlined, l.profileBranch, profile.branchName!),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: Space.md),
      child: GlassCard(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.sm),
          child: Column(
            children: [
              for (final (icon, label, value) in rows)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Space.sm),
                  child: Row(
                    children: [
                      Icon(icon, size: 20, color: context.colors.onSurfaceVariant),
                      const SizedBox(width: Space.md),
                      // Label over value: a long branch name wraps instead of
                      // pushing the row off the screen.
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              label,
                              style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
                            ),
                            Text(value, style: context.text.bodyLarge),
                          ],
                        ),
                      ),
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
