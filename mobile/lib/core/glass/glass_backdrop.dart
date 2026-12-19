import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/tokens.dart';

/// The page background: the scaffold color plus three soft blobs in
/// the logo's colors. Glass needs something behind it to blur, otherwise
/// it reads as flat grey. Static gradients only — no blur, no animation —
/// so it costs a few draw calls.
class GlassBackdrop extends StatelessWidget {
  const GlassBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final opacity = MediaQuery.highContrastOf(context) ? 0.0 : context.glassTokens.blobOpacity;
    return ColoredBox(
      color: context.theme.scaffoldBackgroundColor,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (opacity > 0)
            IgnorePointer(
              child: RepaintBoundary(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final w = box.maxWidth;
                    return Stack(
                      children: [
                        _Blob(
                          color: BrandColors.violet,
                          opacity: opacity,
                          size: w * 0.95,
                          left: -w * 0.35,
                          top: -w * 0.25,
                        ),
                        _Blob(
                          color: BrandColors.cyan,
                          opacity: opacity,
                          size: w * 0.8,
                          right: -w * 0.35,
                          top: box.maxHeight * 0.32,
                        ),
                        _Blob(
                          color: BrandColors.blue,
                          opacity: opacity * 0.8,
                          size: w * 0.9,
                          left: -w * 0.2,
                          bottom: -w * 0.35,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          child,
        ],
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({
    required this.color,
    required this.opacity,
    required this.size,
    this.left,
    this.top,
    this.right,
    this.bottom,
  });

  final Color color;
  final double opacity;
  final double size;
  final double? left, top, right, bottom;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: left,
      top: top,
      right: right,
      bottom: bottom,
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: opacity),
              // Falls off early and ends gently, so no edge shows.
              color.withValues(alpha: opacity * 0.35),
              color.withValues(alpha: 0),
            ],
            stops: const [0, 0.5, 1],
          ),
        ),
      ),
    );
  }
}
