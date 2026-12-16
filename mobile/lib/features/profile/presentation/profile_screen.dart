import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_controller.dart';
import '../../../core/auth/session.dart';
import '../../../core/l10n.dart';
import '../../../core/settings/app_settings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/glass_dialog.dart';
import '../../../core/widgets/glass_page.dart';

/// Profile tab. Stage 2: who is signed in, language, theme, glass, sign-out.
/// Personal data, groups, attendance, grades and payments come in stage 3.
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
