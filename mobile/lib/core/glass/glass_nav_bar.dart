import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'glass_mode.dart';
import 'glass_surface.dart';
import 'pressable.dart';

class GlassNavItem {
  const GlassNavItem({required this.icon, required this.selectedIcon, required this.label});
  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// Floating capsule tab bar. The selected tab sits on a soft "drop" that
/// glides between tabs with a spring (instant under reduced motion). The
/// drop is a translucent fill, not a second blur — no glass on glass.
class GlassNavBar extends StatelessWidget {
  const GlassNavBar({super.key, required this.items, required this.currentIndex, required this.onSelected});

  final List<GlassNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelected;

  static const double height = 68;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = GlassScope.of(context).reduceMotion || MediaQuery.disableAnimationsOf(context);
    final colors = context.colors;
    final count = items.length;
    final x = count == 1 ? 0.0 : -1 + 2 * currentIndex / (count - 1);

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: Space.md),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.lg),
        child: GlassSurface(
          borderRadius: Radii.pill,
          child: SizedBox(
            height: height,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Stack(
                children: [
                  AnimatedAlign(
                    alignment: Alignment(x, 0),
                    duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 420),
                    // Gentle overshoot: the drop settles like liquid, not a bounce.
                    curve: const Cubic(0.34, 1.3, 0.64, 1),
                    child: FractionallySizedBox(
                      widthFactor: 1 / count,
                      heightFactor: 1,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(Radii.pill),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (var i = 0; i < count; i++)
                        Expanded(
                          child: _NavButton(
                            item: items[i],
                            selected: i == currentIndex,
                            onTap: () => onSelected(i),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.item, required this.selected, required this.onTap});

  final GlassNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? context.colors.primary : context.colors.onSurfaceVariant;
    return Semantics(
      selected: selected,
      child: Pressable(
        onTap: onTap,
        semanticLabel: item.label,
        child: ExcludeSemantics(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: kMinTouchTarget),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(selected ? item.selectedIcon : item.icon, color: color, size: 24),
                const SizedBox(height: 2),
                Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.labelSmall?.copyWith(
                    color: color,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
