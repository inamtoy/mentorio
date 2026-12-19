import 'package:material_ui/material_ui.dart';

import '../glass/glass_container.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';

/// The one way to open a bottom sheet: a real route on the root navigator
/// (over the tab bar, closed by the system "back"), drawn on glass.
/// Choices return their value with `closeModal(context, value)`.
Future<T?> showGlassSheet<T>(BuildContext context, {required WidgetBuilder builder}) => showModalBottomSheet<T>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: Colors.transparent,
  elevation: 0,
  barrierColor: kModalBarrierColor,
  builder: (context) => SafeArea(
    top: false,
    minimum: const EdgeInsets.only(bottom: Space.md),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.md),
      child: GlassContainer(
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Not `showDragHandle`: that one is drawn outside the glass.
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Space.md),
                child: Center(
                  child: Container(
                    width: 32,
                    height: Space.xs,
                    decoration: BoxDecoration(
                      color: context.colors.onSurfaceVariant.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(Radii.pill),
                    ),
                  ),
                ),
              ),
              Flexible(child: SingleChildScrollView(child: builder(context))),
            ],
          ),
        ),
      ),
    ),
  ),
);
