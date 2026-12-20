import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'glass_container.dart';
import 'pressable.dart';

class GlassNavItem {
  const GlassNavItem({required this.icon, required this.selectedIcon, required this.label});
  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// Floating capsule tab bar. The selected tab sits on a soft "drop" that
/// glides between tabs (instant under reduced motion). The drop is a
/// translucent fill, not a second blur.
class GlassBottomNav extends StatelessWidget {
  const GlassBottomNav({super.key, required this.items, required this.currentIndex, required this.onSelected});

  final List<GlassNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelected;

  static const double height = 68;

  @override
  Widget build(BuildContext context) {
    final count = items.length;
    final still = MediaQuery.disableAnimationsOf(context);
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: Space.md),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.page),
        child: MediaQuery.withClampedTextScaling(
          // Four labels share one narrow line: beyond this only some of them
          // would fit, and they would end up in different sizes.
          maxScaleFactor: 1.1,
          child: GlassContainer(
            radius: Radii.pill,
            child: SizedBox(
              height: height,
              child: Padding(
                padding: const EdgeInsets.all(Space.xs),
                child: Stack(
                  children: [
                    AnimatedAlign(
                      alignment: Alignment(count == 1 ? 0 : -1 + 2 * currentIndex / (count - 1), 0),
                      duration: still ? Duration.zero : const Duration(milliseconds: 320),
                      curve: Curves.easeOutCubic,
                      child: FractionallySizedBox(
                        widthFactor: 1 / count,
                        heightFactor: 1,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: context.colors.primary.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(Radii.pill),
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        for (final (i, item) in items.indexed)
                          Expanded(
                            child: _NavButton(item: item, selected: i == currentIndex, onTap: () => onSelected(i)),
                          ),
                      ],
                    ),
                  ],
                ),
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
          child: SizedBox(
            height: double.infinity,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.xs),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(selected ? item.selectedIcon : item.icon, color: color, size: 24),
                  // The bar has a fixed height: labels shrink to fit their
                  // tab instead of being cut off.
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        item.label,
                        maxLines: 1,
                        style: context.text.bodySmall?.copyWith(
                          color: color,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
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
