import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/auth/auth_controller.dart';
import '../../../core/auth/session.dart';
import '../../../core/l10n.dart';
import '../../../core/settings/app_settings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/glass_dialog.dart';
import '../../../core/widgets/glass_page.dart';
import '../../student/data/student_providers.dart';

/// Profile tab: who is signed in, the student's own records (groups,
/// attendance, grades, payments), then language, theme, glass, sign-out.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final user = ref.watch(currentUserProvider);
    final settings = ref.watch(appSettingsProvider);
    final controller = ref.read(appSettingsProvider.notifier);
    final highContrast = MediaQuery.highContrastOf(context);
    final currentLocale = settings.locale ?? Localizations.localeOf(context);

    return GlassPage(
      title: l.navProfile,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.lg),
          sliver: SliverList.list(
            children: [
              if (user != null) _UserCard(user: user),
              if (user?.role == AppRole.student) ...[
                const _StudentDetails(),
                const SizedBox(height: Space.xl),
                _SectionTitle(l.profileRecords),
                Card(
                  child: Column(
                    children: [
                      _NavRow(
                        icon: Icons.groups_outlined,
                        label: l.profileGroups,
                        onTap: () => context.push('/student/profile/groups'),
                      ),
                      _NavRow(
                        icon: Icons.fact_check_outlined,
                        label: l.profileAttendance,
                        onTap: () => context.push('/student/profile/attendance'),
                      ),
                      _NavRow(
                        icon: Icons.grade_outlined,
                        label: l.profileGrades,
                        onTap: () => context.push('/student/profile/grades'),
                      ),
                      _NavRow(
                        icon: Icons.receipt_long_outlined,
                        label: l.profilePayments,
                        onTap: () => context.push('/student/profile/payments'),
                      ),
                    ],
                  ),
                ),
              ],
              if (user?.role == AppRole.teacher) ...[
                const SizedBox(height: Space.xl),
                _SectionTitle(l.profileWork),
                Card(
                  child: Column(
                    children: [
                      _NavRow(
                        icon: Icons.calendar_month_outlined,
                        label: l.profileMyWeek,
                        onTap: () => context.push('/teacher/profile/schedule'),
                      ),
                      _NavRow(
                        icon: Icons.account_balance_wallet_outlined,
                        label: l.profileSalary,
                        onTap: () => context.push('/teacher/profile/salary'),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: Space.xl),
              _SectionTitle(l.settingsTitle),
              _SettingTile(
                label: l.language,
                child: SegmentedButton<String>(
                  showSelectedIcon: false,
                  expandedInsets: EdgeInsets.zero,
                  segments: [
                    ButtonSegment(value: 'uz', label: Text(l.languageUz)),
                    ButtonSegment(value: 'ru', label: Text(l.languageRu)),
                  ],
                  selected: {currentLocale.languageCode},
                  onSelectionChanged: (v) => controller.setLocale(Locale(v.first)),
                ),
              ),
              _SettingTile(
                label: l.theme,
                child: SegmentedButton<ThemeMode>(
                  showSelectedIcon: false,
                  expandedInsets: EdgeInsets.zero,
                  segments: [
                    ButtonSegment(value: ThemeMode.system, label: Text(l.themeSystem)),
                    ButtonSegment(value: ThemeMode.light, label: Text(l.themeLight)),
                    ButtonSegment(value: ThemeMode.dark, label: Text(l.themeDark)),
                  ],
                  selected: {settings.themeMode},
                  onSelectionChanged: (v) => controller.setThemeMode(v.first),
                ),
              ),
              _SettingTile(
                label: l.glassEffect,
                hint: highContrast
                    ? l.glassHighContrast
                    : (settings.glass == GlassPreference.auto ? l.glassAutoHint : null),
                child: SegmentedButton<GlassPreference>(
                  showSelectedIcon: false,
                  expandedInsets: EdgeInsets.zero,
                  segments: [
                    ButtonSegment(value: GlassPreference.auto, label: Text(l.glassAuto)),
                    ButtonSegment(value: GlassPreference.full, label: Text(l.glassFull)),
                    ButtonSegment(value: GlassPreference.simple, label: Text(l.glassSimple)),
                    ButtonSegment(value: GlassPreference.off, label: Text(l.glassOff)),
                  ],
                  selected: {settings.glass},
                  onSelectionChanged: highContrast ? null : (v) => controller.setGlass(v.first),
                ),
              ),
              const SizedBox(height: Space.xl),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: context.status.danger),
                icon: const Icon(Icons.logout_rounded),
                label: Text(l.logout),
                onPressed: () async {
                  final ok = await showGlassConfirm(
                    context,
                    title: l.logoutConfirmTitle,
                    body: l.logoutConfirmBody,
                    confirmLabel: l.logout,
                    destructive: true,
                  );
                  if (ok) await ref.read(authControllerProvider.notifier).logout();
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _UserCard extends StatelessWidget {
  const _UserCard({required this.user});
  final SessionUser user;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final initials = user.fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0])
        .join();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: context.colors.primary.withValues(alpha: 0.12),
              child: Text(
                initials.toUpperCase(),
                style: context.text.titleMedium?.copyWith(color: context.colors.primary),
              ),
            ),
            const SizedBox(width: Space.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user.fullName, style: context.text.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    '${user.role == AppRole.teacher ? l.roleTeacher : l.roleStudent} · ${user.loginId}',
                    style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.sm, left: Space.xs),
    child: Semantics(
      header: true,
      child: Text(text, style: context.text.titleSmall?.copyWith(color: context.colors.onSurfaceVariant)),
    ),
  );
}

class _SettingTile extends StatelessWidget {
  const _SettingTile({required this.label, required this.child, this.hint});
  final String label;
  final String? hint;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.md),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(Space.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(label, style: context.text.titleMedium),
              if (hint != null) ...[
                const SizedBox(height: 2),
                Text(hint!, style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant)),
              ],
              const SizedBox(height: Space.md),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// Phone, student code and branch — from the student's own record.
class _StudentDetails extends ConsumerWidget {
  const _StudentDetails();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final profile = ref.watch(myStudentProfileProvider).value?.data;
    if (profile == null) return const SizedBox.shrink();
    final rows = <(IconData, String, String)>[
      if (profile.phone != null) (Icons.phone_outlined, l.profilePhone, profile.phone!),
      if (profile.studentCode != null) (Icons.badge_outlined, l.profileStudentCode, profile.studentCode!),
      if (profile.branchName != null) (Icons.apartment_outlined, l.profileBranch, profile.branchName!),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: Space.md),
      child: Card(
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
                      Expanded(
                        child: Text(
                          label,
                          style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
                        ),
                      ),
                      Text(value, style: context.text.bodyLarge),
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

class _NavRow extends StatelessWidget {
  const _NavRow({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    minTileHeight: 56,
    leading: Icon(icon, color: context.colors.primary),
    title: Text(label, style: context.text.bodyLarge),
    trailing: Icon(Icons.chevron_right_rounded, color: context.colors.onSurfaceVariant),
    onTap: onTap,
  );
}
