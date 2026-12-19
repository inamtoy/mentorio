import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/auth/session.dart';
import '../../core/glass/glass_backdrop.dart';
import '../../core/glass/glass_bottom_nav.dart';
import '../../core/l10n.dart';
import '../../core/theme/tokens.dart';

/// Tab scaffold for one role: content scrolls under the floating glass bar
/// (extendBody), and each tab keeps its own navigation stack.
class RoleShell extends ConsumerWidget {
  const RoleShell({super.key, required this.role, required this.shell});

  final AppRole role;
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Signed out: this page stays under the login screen while that fades
    // in. Go blank (the login's white) at once instead of rebuilding every
    // screen without its user and redrawing all the blurs behind the fade.
    if (ref.watch(currentUserProvider.select((u) => u == null))) {
      return const ColoredBox(color: LightPalette.surface, child: SizedBox.expand());
    }
    final l = context.l10n;
    final items = role == AppRole.teacher
        ? [
            GlassNavItem(icon: Icons.home_outlined, selectedIcon: Icons.home_rounded, label: l.navHome),
            GlassNavItem(icon: Icons.groups_outlined, selectedIcon: Icons.groups_rounded, label: l.navGroups),
            GlassNavItem(icon: Icons.assignment_outlined, selectedIcon: Icons.assignment_rounded, label: l.navHomework),
            GlassNavItem(icon: Icons.person_outline_rounded, selectedIcon: Icons.person_rounded, label: l.navProfile),
          ]
        : [
            GlassNavItem(icon: Icons.home_outlined, selectedIcon: Icons.home_rounded, label: l.navHome),
            GlassNavItem(
              icon: Icons.calendar_month_outlined,
              selectedIcon: Icons.calendar_month_rounded,
              label: l.navSchedule,
            ),
            GlassNavItem(icon: Icons.assignment_outlined, selectedIcon: Icons.assignment_rounded, label: l.navHomework),
            GlassNavItem(icon: Icons.person_outline_rounded, selectedIcon: Icons.person_rounded, label: l.navProfile),
          ];

    return Scaffold(
      extendBody: true,
      body: GlassBackdrop(child: shell),
      bottomNavigationBar: GlassBottomNav(
        items: items,
        currentIndex: shell.currentIndex,
        onSelected: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
      ),
    );
  }
}
