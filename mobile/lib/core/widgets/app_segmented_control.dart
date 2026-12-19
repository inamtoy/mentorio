import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../glass/glass_container.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';

class AppSegment<T> {
  const AppSegment(this.value, this.label, {this.count = 0});
  final T value;
  final String label;

  /// Shown as a small badge when above zero.
  final int count;
}

/// Pick one of a few: a glass track with an indicator that slides to the
/// selected segment. Used for tabs and for settings.
class AppSegmentedControl<T> extends StatelessWidget {
  const AppSegmentedControl({super.key, required this.segments, required this.selected, required this.onChanged});

  final List<AppSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  static const double height = 52;

  @override
  Widget build(BuildContext context) {
    final count = segments.length;
    final index = segments.indexWhere((s) => s.value == selected);
    final still = MediaQuery.disableAnimationsOf(context);
    return GlassContainer(
      blur: false,
      radius: Radii.md,
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(Space.xs),
              child: AnimatedAlign(
                alignment: Alignment(count == 1 ? 0 : -1 + 2 * index / (count - 1), 0),
                duration: still ? Duration.zero : const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                child: FractionallySizedBox(
                  widthFactor: 1 / count,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: context.colors.primary,
                      borderRadius: BorderRadius.circular(Radii.sm),
                    ),
                  ),
                ),
              ),
            ),
            // Outside the track's padding, so each target is the full height.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.xs),
              child: Row(
                children: [
                  for (final s in segments)
                    Expanded(
                      child: _Segment(
                        segment: s,
                        small: segments.any((x) => x.count > 0),
                        selected: s.value == selected,
                        onTap: () {
                          if (s.value == selected) return;
                          HapticFeedback.selectionClick();
                          onChanged(s.value);
                        },
                      ),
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

class _Segment extends StatelessWidget {
  const _Segment({required this.segment, required this.small, required this.selected, required this.onTap});

  final AppSegment<Object?> segment;

  /// Labels that share their segment with a badge use the caption size.
  final bool small;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final label = segment.label;
    final count = segment.count;
    final style = (small ? context.text.bodySmall : context.text.bodyLarge)!.copyWith(
      color: selected ? colors.onPrimary : colors.onSurface,
      fontWeight: FontWeight.w600,
    );
    // Labels beside badges are already tight; keep them all one size.
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: small ? 1 : 1.3);
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: count > 0 ? '$label, $count' : label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.xs),
            // Never wraps or cuts: a tight label gets slightly smaller.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label, maxLines: 1, style: style, textScaler: scaler),
                  if (count > 0) ...[
                    const SizedBox(width: Space.xs),
                    Container(
                      constraints: const BoxConstraints(minWidth: 20),
                      padding: const EdgeInsets.symmetric(horizontal: Space.xs),
                      decoration: BoxDecoration(
                        color: selected ? colors.onPrimary : colors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(Radii.pill),
                      ),
                      child: Text(
                        '$count',
                        textAlign: TextAlign.center,
                        style: style.copyWith(color: colors.primary),
                        textScaler: scaler,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
