import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/tokens.dart';

/// The ONE way to draw glass in this app: a translucent fill, a hairline
/// light edge and a soft shadow, over a blurred backdrop.
///
/// [blur] is for layers that content scrolls under: the pinned header, the
/// bottom bar, dialogs, floating bars. Cards and segmented controls sit on
/// the page background, which is already a smooth gradient: blurring it
/// again looks the same and costs a backdrop read per card, so they pass
/// `blur: false` (see [GlassCard]).
class GlassContainer extends StatelessWidget {
  const GlassContainer({
    super.key,
    required this.child,
    this.radius = Radii.lg,
    this.padding,
    this.blur = true,
    this.strength = 1,
    this.tint,
    this.borderColor,
  });

  static const double _sigma = 24;

  final Widget child;

  /// 0 for a full-width bar: then only its bottom edge is drawn.
  final double radius;
  final EdgeInsetsGeometry? padding;
  final bool blur;

  /// 0..1, fades the whole effect in (the header does this on scroll).
  final double strength;

  /// Laid over the fill, e.g. to mark an absent student.
  final Color? tint;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glassTokens;
    // The system's high-contrast setting keeps the effect but makes the fill
    // nearly opaque, so text never depends on what is behind it.
    final highContrast = MediaQuery.highContrastOf(context);
    final borderRadius = BorderRadius.circular(radius);
    var fill = highContrast ? tokens.fill.withValues(alpha: 0.95) : tokens.fill;
    if (tint != null) fill = Color.alphaBlend(tint!, fill);
    final edge = borderColor ?? (highContrast ? context.colors.onSurface : tokens.border);

    Widget surface = DecoratedBox(
      decoration: BoxDecoration(
        color: fill.withValues(alpha: fill.a * strength),
        borderRadius: borderRadius,
        border: radius == 0
            ? Border(
                bottom: BorderSide(color: edge.withValues(alpha: edge.a * strength)),
              )
            : Border.all(color: edge.withValues(alpha: edge.a * strength)),
      ),
      child: padding == null ? child : Padding(padding: padding!, child: child),
    );
    if (blur) {
      surface = ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(
            sigmaX: _sigma * strength,
            sigmaY: _sigma * strength,
            // Edge pixels repeat instead of fading to transparent black.
            tileMode: TileMode.mirror,
          ),
          child: surface,
        ),
      );
    }
    surface = CustomPaint(
      painter: _OuterShadowPainter(
        radius: radius,
        color: tokens.shadow.withValues(alpha: tokens.shadow.a * strength),
      ),
      child: surface,
    );
    return blur ? RepaintBoundary(child: surface) : surface;
  }
}

/// A glass card for page content; ink ripples are clipped to its corners.
class GlassCard extends StatelessWidget {
  const GlassCard({super.key, required this.child, this.onTap, this.padding, this.tint, this.borderColor});

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;
  final Color? tint;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final content = padding == null ? child : Padding(padding: padding!, child: child);
    return GlassContainer(
      blur: false,
      tint: tint,
      borderColor: borderColor,
      child: Material(
        type: MaterialType.transparency,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.lg)),
        clipBehavior: Clip.antiAlias,
        child: onTap == null ? content : InkWell(onTap: onTap, child: content),
      ),
    );
  }
}

/// y 8, blur 24, painted only outside the shape: an ordinary BoxShadow would
/// show through the translucent fill as a grey smudge.
class _OuterShadowPainter extends CustomPainter {
  const _OuterShadowPainter({required this.radius, required this.color});

  final double radius;
  final Color color;

  static const _shadow = BoxShadow(blurRadius: 24, offset: Offset(0, 8));

  @override
  void paint(Canvas canvas, Size size) {
    final shape = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius));
    final around = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect((Offset.zero & size).inflate(48))
      ..addRRect(shape);
    canvas
      ..save()
      ..clipPath(around)
      ..drawRRect(
        shape.shift(_shadow.offset),
        Paint()
          ..color = color
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, _shadow.blurSigma),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_OuterShadowPainter old) => old.radius != radius || old.color != color;
}
