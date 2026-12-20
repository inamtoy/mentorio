import 'package:material_ui/material_ui.dart';

import '../glass/glass_container.dart';
import '../l10n.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';

/// Closes the dialog or sheet that [context] is in, with [result]. A second
/// quick tap, while it is already closing, must not pop the page below.
void closeModal<T>(BuildContext context, [T? result]) {
  if (ModalRoute.of(context)?.isCurrent ?? false) Navigator.of(context).pop(result);
}

/// Yes/no confirmation on a glass panel. Returns true when confirmed.
///
/// With [instantConfirm] the confirmed dialog disappears without its fade:
/// for actions that replace the whole screen, where it would otherwise
/// still be fading out on top of the next one.
Future<bool> showGlassConfirm(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
  bool destructive = false,
  bool instantConfirm = false,
}) async {
  final result = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: kModalBarrierColor,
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
                child: GlassContainer(
                  padding: const EdgeInsets.all(Space.xl),
                  // Scrolls on a short (landscape) screen or with large text.
                  child: SingleChildScrollView(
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
                          onPressed: () {
                            final route = ModalRoute.of(context);
                            if (instantConfirm && route != null && route.isCurrent) {
                              Navigator.of(context).removeRoute(route, true);
                            } else {
                              closeModal(context, true);
                            }
                          },
                          child: Text(confirmLabel),
                        ),
                        const SizedBox(height: Space.sm),
                        TextButton(onPressed: () => closeModal(context, false), child: Text(l.cancel)),
                      ],
                    ),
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
