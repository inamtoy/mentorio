import 'package:material_ui/material_ui.dart';

import '../glass/glass_container.dart';
import '../l10n.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'async_states.dart';

/// A headline number on a Home tab. With [percent] it is drawn as a ring.
class StatCard extends StatelessWidget {
  const StatCard({super.key, required this.icon, required this.label, required this.value, this.percent, this.onTap});
  final IconData icon;
  final String label;

  /// null while loading.
  final String? value;
  final int? percent;
  final VoidCallback? onTap;

  static const double _figureHeight = 64;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: '$label: ${value ?? context.l10n.loading}',
      excludeSemantics: true,
      onTap: onTap,
      child: GlassCard(
        onTap: onTap,
        padding: const EdgeInsets.all(Space.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: _figureHeight,
              child: value == null
                  ? const Center(child: SkeletonBox(height: 40, radius: Radii.sm))
                  : percent != null
                  ? PercentRing(percent: percent!, size: _figureHeight)
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(icon, color: context.colors.primary, size: 28),
                          const SizedBox(width: Space.md),
                          Text(value!, style: context.text.headlineSmall),
                        ],
                      ),
                    ),
            ),
            const SizedBox(height: Space.md),
            // One line, so both cards match; large text shrinks, never cuts.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Two stat cards side by side, always the same height.
class StatRow extends StatelessWidget {
  const StatRow({super.key, required this.left, required this.right});
  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: left),
        const SizedBox(width: Space.md),
        Expanded(child: right),
      ],
    ),
  );
}

/// Green from 80%, amber from 60%, red below.
Color percentColor(StatusColors status, int percent) =>
    percent >= 80 ? status.success : (percent >= 60 ? status.amber : status.danger);

class PercentRing extends StatelessWidget {
  const PercentRing({super.key, required this.percent, required this.size});
  final int percent;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = percentColor(context.status, percent);
    return SizedBox.square(
      dimension: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CircularProgressIndicator(
            value: percent / 100,
            strokeWidth: 6,
            strokeAlign: CircularProgressIndicator.strokeAlignInside,
            strokeCap: StrokeCap.round,
            color: color,
            backgroundColor: color.withValues(alpha: 0.16),
          ),
          Center(
            child: SizedBox(
              width: size - 20,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('$percent%', style: context.text.titleMedium),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
