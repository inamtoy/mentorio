import 'package:material_ui/material_ui.dart';

import '../glass/glass_surface.dart';
import '../l10n.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';

/// Yes/no confirmation on a glass panel. Returns true when confirmed.
Future<bool> showGlassConfirm(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final result = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black.withValues(alpha: 0.25),
    transitionDuration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 220),
    pageBuilder: (context, _, _) {
      final l = context.l10n;
      return SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(Space.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Material(
                type: MaterialType.transparency,
                child: GlassSurface(
                  padding: const EdgeInsets.all(Space.xl),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(title, style: context.text.titleLarge),
                      const SizedBox(height: Space.sm),
                      Text(body, style: context.text.bodyMedium),
                      const SizedBox(height: Space.xl),
                      FilledButton(
                        style: destructive
                            ? FilledButton.styleFrom(
                                backgroundColor: context.status.danger,
                                foregroundColor: context.colors.onError,
                              )
                            : null,
                        onPressed: () => Navigator.of(context).pop(true),
                        child: Text(confirmLabel),
                      ),
                      const SizedBox(height: Space.sm),
                      TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l.cancel)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(scale: Tween(begin: 0.96, end: 1.0).animate(curved), child: child),
      );
    },
  );
  return result ?? false;
}
