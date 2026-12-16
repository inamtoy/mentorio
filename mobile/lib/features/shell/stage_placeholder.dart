import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/glass_page.dart';

enum PlaceholderKind { home, schedule, homework, groups }

/// Stand-in for tabs built in stages 3–4. Shows no data at all — only the
/// real signed-in name on Home — so nothing here can pass for a finished
/// screen.
class StagePlaceholder extends ConsumerWidget {
  const StagePlaceholder({super.key, required this.kind});
  final PlaceholderKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final user = ref.watch(currentUserProvider);
    final title = switch (kind) {
      PlaceholderKind.home => user == null ? l.navHome : l.greeting(user.firstName),
      PlaceholderKind.schedule => l.navSchedule,
      PlaceholderKind.homework => l.navHomework,
      PlaceholderKind.groups => l.navGroups,
    };
    return GlassPage(
      title: title,
      showMark: kind == PlaceholderKind.home,
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(Space.xl),
              child: Text(
                l.sectionInProgress,
                textAlign: TextAlign.center,
                style: context.text.bodyLarge?.copyWith(color: context.colors.onSurfaceVariant),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
