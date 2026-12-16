import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Status colors (green/red/orange per the product palette) that Material's
/// ColorScheme has no slot for.
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors({required this.success, required this.danger, required this.warning, required this.neutral});

  final Color success;
  final Color danger;
  final Color warning;
  final Color neutral;

  @override
  StatusColors copyWith({Color? success, Color? danger, Color? warning, Color? neutral}) => StatusColors(
        success: success ?? this.success,
        danger: danger ?? this.danger,
        warning: warning ?? this.warning,
        neutral: neutral ?? this.neutral,
      );

  @override
  StatusColors lerp(StatusColors? other, double t) {
    if (other == null) return this;
    return StatusColors(
      success: Color.lerp(success, other.success, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      neutral: Color.lerp(neutral, other.neutral, t)!,
    );
  }
}

/// Tokens for GlassSurface: tint over the blurred backdrop, the thin
/// light rim, the solid fallback, and the faint background blobs.
@immutable
class GlassTokens extends ThemeExtension<GlassTokens> {
  const GlassTokens({
    required this.tint,
    required this.rimLight,
    required this.rimShade,
    required this.solid,
    required this.shadow,
    required this.blobOpacity,
    required this.highlight,
  });

  final Color tint;
  final Color rimLight;
  final Color rimShade;
  final Color solid;
  final Color shadow;
  final double blobOpacity;
  final Color highlight;

  static const light = GlassTokens(
    tint: Color(0x99FFFFFF),
    rimLight: Color(0xCCFFFFFF),
    rimShade: Color(0x1A0F172A),
    solid: Color(0xFFFFFFFF),
    shadow: Color(0x1F1E1B4B),
    blobOpacity: 0.16,
    highlight: Color(0x59FFFFFF),
  );

  static const dark = GlassTokens(
    tint: Color(0x99161C30),
    rimLight: Color(0x40FFFFFF),
    rimShade: Color(0x33000000),
    solid: Color(0xFF1E2538),
    shadow: Color(0x66000000),
    blobOpacity: 0.22,
    highlight: Color(0x1FFFFFFF),
  );

  /// System high-contrast: opaque, strongly outlined.
  GlassTokens highContrast(Brightness brightness) => copyWith(
        solid: brightness == Brightness.light ? Colors.white : Colors.black,
        rimShade: brightness == Brightness.light ? Colors.black : Colors.white,
      );

  @override
  GlassTokens copyWith({
    Color? tint,
    Color? rimLight,
    Color? rimShade,
    Color? solid,
    Color? shadow,
    double? blobOpacity,
    Color? highlight,
  }) =>
      GlassTokens(
        tint: tint ?? this.tint,
        rimLight: rimLight ?? this.rimLight,
        rimShade: rimShade ?? this.rimShade,
        solid: solid ?? this.solid,
        shadow: shadow ?? this.shadow,
        blobOpacity: blobOpacity ?? this.blobOpacity,
        highlight: highlight ?? this.highlight,
      );

  @override
  GlassTokens lerp(GlassTokens? other, double t) {
    if (other == null) return this;
    return GlassTokens(
      tint: Color.lerp(tint, other.tint, t)!,
      rimLight: Color.lerp(rimLight, other.rimLight, t)!,
      rimShade: Color.lerp(rimShade, other.rimShade, t)!,
      solid: Color.lerp(solid, other.solid, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      blobOpacity: blobOpacity + (other.blobOpacity - blobOpacity) * t,
      highlight: Color.lerp(highlight, other.highlight, t)!,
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
        ),
        glass: GlassTokens.dark,
      );

  static ThemeData _build({
    required Brightness brightness,
    required ColorScheme scheme,
    required Color background,
    required StatusColors status,
    required GlassTokens glass,
  }) {
    final base = ThemeData(brightness: brightness, colorScheme: scheme, useMaterial3: true);
    final text = base.textTheme.apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(Radii.md),
      borderSide: BorderSide(color: scheme.outlineVariant),
    );
    return base.copyWith(
      scaffoldBackgroundColor: background,
      textTheme: text.copyWith(
        headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.3),
        titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.2),
        titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
      extensions: [status, glass],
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
      cardTheme: CardThemeData(
        color: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.lg),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: 14),
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(borderSide: BorderSide(color: scheme.primary, width: 2)),
        errorBorder: inputBorder.copyWith(borderSide: BorderSide(color: scheme.error)),
        focusedErrorBorder: inputBorder.copyWith(borderSide: BorderSide(color: scheme.error, width: 2)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.md)),
          textStyle: text.labelLarge?.copyWith(fontSize: 16),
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
      // Selected segment in the brand primary: Material's default
      // secondary-container blue gave white text only 4.2:1.
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(kMinTouchTarget, kMinTouchTarget)),
          padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: Space.sm)),
          side: WidgetStatePropertyAll(BorderSide(color: scheme.outlineVariant)),
          textStyle: WidgetStatePropertyAll(text.labelLarge),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected) ? scheme.primary : scheme.surface,
          ),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return scheme.onSurfaceVariant;
            return states.contains(WidgetState.selected) ? scheme.onPrimary : scheme.onSurface;
          }),
        ),
      ),
    );
  }
}

extension ThemeX on BuildContext {
  ThemeData get theme => Theme.of(this);
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;
  StatusColors get status => Theme.of(this).extension<StatusColors>()!;
  GlassTokens get glassTokens => Theme.of(this).extension<GlassTokens>()!;
}
