import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'glass_mode.dart';

/// The ONE way to draw glass in this app. Use it only for layers that
/// float over content — bottom bar, scrolled top bar, sheets, dialogs,
/// floating buttons, segmented pickers — never for list rows or forms, and
/// never glass inside glass (a backdrop read of a backdrop read).
///
/// Budget: at most three of these blurring at once on a screen.
///
/// Modes (resolved by [GlassScope], or forced with [mode]):
/// * full — backdrop blur + saturation boost (colors behind "bend" brighter
///   through the glass, a cheap stand-in for refraction), specular highlight
///   and a light rim;
/// * simple — blur + tint + rim;
/// * off — opaque surface with a hairline border (also used for system
///   high-contrast).
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = Radii.xl,
    this.padding,
    this.blurSigma = 22,
    this.mode,
    this.shadow = true,
  });

  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final double blurSigma;
  final GlassMode? mode;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final resolved = mode ?? GlassScope.of(context).mode;
    final tokens = MediaQuery.highContrastOf(context)
        ? context.glassTokens.highContrast(Theme.of(context).brightness)
        : context.glassTokens;
    final radius = BorderRadius.circular(borderRadius);
    final content = padding == null ? child : Padding(padding: padding!, child: child);

    final shadows = shadow
        ? [BoxShadow(color: tokens.shadow, blurRadius: 24, spreadRadius: -6, offset: const Offset(0, 10))]
        : const <BoxShadow>[];

    if (resolved == GlassMode.off) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: tokens.solid,
          borderRadius: radius,
          border: Border.all(color: tokens.rimShade),
          boxShadow: shadows,
        ),
        child: content,
      );
    }

    final full = resolved == GlassMode.full;
    final ui.ImageFilter filter = full
        ? ui.ImageFilter.compose(
            outer: const ColorFilter.matrix(_saturate160),
            inner: ui.ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma, tileMode: TileMode.mirror),
          )
        : ui.ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma, tileMode: TileMode.mirror);

    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: radius, boxShadow: shadows),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: filter,
          child: CustomPaint(
            foregroundPainter: _RimPainter(
              radius: borderRadius,
              light: tokens.rimLight,
              shade: tokens.rimShade,
              width: full ? 1.2 : 1,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: tokens.tint,
                gradient: full
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [tokens.highlight, tokens.tint, tokens.tint],
                        stops: const [0, 0.45, 1],
                      )
                    : null,
              ),
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}

/// Saturation ×1.6 (luminance-preserving), applied to what the glass shows.
const List<double> _saturate160 = [
  1.4725, -0.4290, -0.0434, 0, 0, //
  -0.1275, 1.1710, -0.0434, 0, 0, //
  -0.1275, -0.4290, 1.5566, 0, 0, //
  0, 0, 0, 1, 0, //
];

/// The thin edge: bright where light hits (top-left), faint shade opposite.
class _RimPainter extends CustomPainter {
  _RimPainter({required this.radius, required this.light, required this.shade, required this.width});

  final double radius;
  final Color light;
  final Color shade;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect.deflate(width / 2), Radius.circular(radius));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [light, light.withValues(alpha: 0), shade],
        stops: const [0, 0.5, 1],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(_RimPainter old) =>
      old.radius != radius || old.light != light || old.shade != shade || old.width != width;
}
