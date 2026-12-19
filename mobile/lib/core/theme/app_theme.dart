import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPageTransitionsBuilder;
import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Status colors (green/red/orange per the product palette) that Material's
/// ColorScheme has no slot for.
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors({
    required this.success,
    required this.danger,
    required this.warning,
    required this.neutral,
    required this.amber,
  });

  final Color success;
  final Color danger;

  /// Orange, readable as text.
  final Color warning;
  final Color neutral;

  /// Yellow for graphics (progress rings), too light for text.
  final Color amber;

  @override
  StatusColors copyWith({Color? success, Color? danger, Color? warning, Color? neutral, Color? amber}) => StatusColors(
    success: success ?? this.success,
    danger: danger ?? this.danger,
    warning: warning ?? this.warning,
    neutral: neutral ?? this.neutral,
    amber: amber ?? this.amber,
  );

  @override
  StatusColors lerp(StatusColors? other, double t) {
    if (other == null) return this;
    return StatusColors(
      success: Color.lerp(success, other.success, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      neutral: Color.lerp(neutral, other.neutral, t)!,
      amber: Color.lerp(amber, other.amber, t)!,
    );
  }
}

/// What glass is made of (see GlassContainer), and how strong the colored
/// blobs behind it are.
@immutable
class GlassTokens extends ThemeExtension<GlassTokens> {
  const GlassTokens({required this.fill, required this.border, required this.shadow, required this.blobOpacity});

  final Color fill;
  final Color border;
  final Color shadow;
  final double blobOpacity;

  static final light = GlassTokens(
    fill: Colors.white.withValues(alpha: 0.65),
    border: Colors.white.withValues(alpha: 0.5),
    shadow: Colors.black.withValues(alpha: 0.06),
    blobOpacity: 0.35,
  );

  static final dark = GlassTokens(
    fill: const Color(0xFF1A1A2E).withValues(alpha: 0.55),
    border: Colors.white.withValues(alpha: 0.08),
    shadow: Colors.black.withValues(alpha: 0.06),
    blobOpacity: 0.35,
  );

  @override
  GlassTokens copyWith({Color? fill, Color? border, Color? shadow, double? blobOpacity}) => GlassTokens(
    fill: fill ?? this.fill,
    border: border ?? this.border,
    shadow: shadow ?? this.shadow,
    blobOpacity: blobOpacity ?? this.blobOpacity,
  );

  @override
  GlassTokens lerp(GlassTokens? other, double t) {
    if (other == null) return this;
    return GlassTokens(
      fill: Color.lerp(fill, other.fill, t)!,
      border: Color.lerp(border, other.border, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      blobOpacity: blobOpacity + (other.blobOpacity - blobOpacity) * t,
    );
  }
}

abstract final class AppTheme {
  static ThemeData light() => _build(
    brightness: Brightness.light,
    scheme: const ColorScheme(
      brightness: Brightness.light,
      primary: LightPalette.primary,
      onPrimary: LightPalette.onPrimary,
      secondary: BrandColors.azure,
      onSecondary: Colors.white,
      error: LightPalette.danger,
      onError: Colors.white,
      surface: LightPalette.surface,
      onSurface: LightPalette.onSurface,
      onSurfaceVariant: LightPalette.onSurfaceMuted,
      surfaceContainerLowest: LightPalette.background,
      surfaceContainerLow: LightPalette.surfaceMuted,
      surfaceContainerHighest: LightPalette.surfaceMuted,
      outline: Color(0xFFCBD5E1),
      outlineVariant: LightPalette.outline,
    ),
    background: LightPalette.background,
    status: const StatusColors(
      success: LightPalette.success,
      danger: LightPalette.danger,
      warning: LightPalette.warning,
      neutral: LightPalette.onSurfaceMuted,
      amber: LightPalette.amber,
    ),
    glass: GlassTokens.light,
  );

  static ThemeData dark() => _build(
    brightness: Brightness.dark,
    scheme: const ColorScheme(
      brightness: Brightness.dark,
      primary: DarkPalette.primary,
      onPrimary: DarkPalette.onPrimary,
      secondary: Color(0xFF7DD3FC),
      onSecondary: Color(0xFF082F49),
      error: DarkPalette.danger,
      onError: Color(0xFF450A0A),
      surface: DarkPalette.surface,
      onSurface: DarkPalette.onSurface,
      onSurfaceVariant: DarkPalette.onSurfaceMuted,
      surfaceContainerLowest: DarkPalette.background,
      surfaceContainerLow: DarkPalette.surfaceMuted,
      surfaceContainerHighest: DarkPalette.surfaceMuted,
      outline: Color(0xFF475569),
      outlineVariant: DarkPalette.outline,
    ),
    background: DarkPalette.background,
    status: const StatusColors(
      success: DarkPalette.success,
      danger: DarkPalette.danger,
      warning: DarkPalette.warning,
      neutral: DarkPalette.onSurfaceMuted,
      amber: DarkPalette.amber,
    ),
    glass: GlassTokens.dark,
  );

  /// Sign-in and password screens: always light, on plain white.
  static ThemeData auth() {
    final base = light();
    _FilledFieldBorder border(Color color, [double width = 1]) => _FilledFieldBorder(
      borderRadius: BorderRadius.circular(Radii.md),
      borderSide: BorderSide(color: color, width: width),
    );
    final scheme = base.colorScheme;
    return base.copyWith(
      scaffoldBackgroundColor: LightPalette.surface,
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        fillColor: LightPalette.field,
        contentPadding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.sm),
        border: border(LightPalette.field),
        enabledBorder: border(LightPalette.field),
        disabledBorder: border(LightPalette.field),
        focusedBorder: border(scheme.primary, 1.5),
        errorBorder: border(scheme.error),
        focusedErrorBorder: border(scheme.error, 1.5),
      ),
    );
  }

  static ThemeData _build({
    required Brightness brightness,
    required ColorScheme scheme,
    required Color background,
    required StatusColors status,
    required GlassTokens glass,
  }) {
    final base = ThemeData(brightness: brightness, colorScheme: scheme, useMaterial3: true);
    final text = _textTheme(base.textTheme, scheme.onSurface);
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(Radii.md),
      borderSide: BorderSide(color: scheme.outlineVariant),
    );
    return base.copyWith(
      scaffoldBackgroundColor: background,
      textTheme: text,
      extensions: [status, glass],
      // Not Flutter's default on Android (PredictiveBackPageTransitionsBuilder).
      // There, a page takes the "back" swipe for itself when it is on top of
      // its OWN navigator. Our pages live in per-tab navigators, dialogs and
      // sheets in the root one, so a swipe popped the page underneath and
      // left the sheet open. This is the same animation without that: every
      // "back" goes through the router, which closes the topmost route.
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: scheme.onSurface,
        centerTitle: false,
        titleTextStyle: text.titleLarge,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.lg),
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(borderSide: BorderSide(color: scheme.primary, width: 1.5)),
        errorMaxLines: 3,
        errorBorder: inputBorder.copyWith(borderSide: BorderSide(color: scheme.error)),
        focusedErrorBorder: inputBorder.copyWith(borderSide: BorderSide(color: scheme.error, width: 1.5)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.md)),
          textStyle: text.titleMedium,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.md)),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(minimumSize: const Size(kMinTouchTarget, kMinTouchTarget)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.md)),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1, thickness: 1),
    );
  }

  /// The whole scale: 28/700, 20/600, 16/600, 15/400 and 13/500. Every
  /// Material role maps to one of these, so no widget brings its own size.
  static TextTheme _textTheme(TextTheme base, Color color) {
    TextStyle style(double size, FontWeight weight, double height) =>
        base.bodyLarge!.copyWith(fontSize: size, fontWeight: weight, height: height, letterSpacing: 0, color: color);
    final h1 = style(28, FontWeight.w700, 1.2);
    final h2 = style(20, FontWeight.w600, 1.3);
    final title = style(16, FontWeight.w600, 1.35);
    final body = style(15, FontWeight.w400, 1.35);
    final caption = style(13, FontWeight.w500, 1.35);
    return TextTheme(
      displayLarge: h1,
      displayMedium: h1,
      displaySmall: h1,
      headlineLarge: h1,
      headlineMedium: h1,
      headlineSmall: h1,
      titleLarge: h2,
      titleMedium: title,
      titleSmall: title,
      bodyLarge: body,
      bodyMedium: body,
      bodySmall: caption,
      labelLarge: body.copyWith(fontWeight: FontWeight.w600),
      labelMedium: caption,
      labelSmall: caption,
    );
  }
}

/// A rounded field border that keeps the floating label inside the fill.
/// OutlineInputBorder would put it on the top edge, half out of the field.
class _FilledFieldBorder extends OutlineInputBorder {
  const _FilledFieldBorder({super.borderSide, super.borderRadius});

  @override
  bool get isOutline => false;

  @override
  _FilledFieldBorder copyWith({BorderSide? borderSide, BorderRadius? borderRadius, double? gapPadding}) =>
      _FilledFieldBorder(borderSide: borderSide ?? this.borderSide, borderRadius: borderRadius ?? this.borderRadius);

  @override
  _FilledFieldBorder scale(double t) =>
      _FilledFieldBorder(borderSide: borderSide.scale(t), borderRadius: borderRadius * t);

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) => a is _FilledFieldBorder ? _lerp(a, this, t) : super.lerpFrom(a, t);

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) => b is _FilledFieldBorder ? _lerp(this, b, t) : super.lerpTo(b, t);

  static _FilledFieldBorder _lerp(_FilledFieldBorder a, _FilledFieldBorder b, double t) => _FilledFieldBorder(
    borderSide: BorderSide.lerp(a.borderSide, b.borderSide, t),
    borderRadius: BorderRadius.lerp(a.borderRadius, b.borderRadius, t)!,
  );

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0,
    double gapPercentage = 0,
    TextDirection? textDirection,
  }) => super.paint(canvas, rect, textDirection: textDirection); // No gap: the label is not on the line.
}

extension ThemeX on BuildContext {
  ThemeData get theme => Theme.of(this);
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;
  StatusColors get status => Theme.of(this).extension<StatusColors>()!;
  GlassTokens get glassTokens => Theme.of(this).extension<GlassTokens>()!;
}
