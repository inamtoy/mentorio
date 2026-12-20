import 'package:material_ui/material_ui.dart';

/// Colors picked from logo/logo.png (purple → blue → cyan gradient) and the
/// web app's neutrals (frontend/app/globals.css), so both feel like one
/// product. Every text/background pair used for text was checked for
/// WCAG contrast ≥ 4.5:1 (values in comments).
abstract final class BrandColors {
  // Logo gradient stops, sampled from the mark.
  static const violet = Color(0xFF8436FC);
  static const indigo = Color(0xFF5A2DFA);
  static const blue = Color(0xFF303DFB);
  static const azure = Color(0xFF1F75FE);
  static const cyan = Color(0xFF15B3FD);

  static const gradient = LinearGradient(
    begin: Alignment.bottomLeft,
    end: Alignment.topRight,
    colors: [violet, indigo, azure, cyan],
    stops: [0, 0.35, 0.7, 1],
  );
}

abstract final class LightPalette {
  static const background = Color(0xFFF7F7FC);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceMuted = Color(0xFFF1F5F9);
  static const onSurface = Color(0xFF0F172A); // 17.9:1 on surface
  static const onSurfaceMuted = Color(0xFF475569); // 7.6:1 on surface
  static const outline = Color(0xFFE2E8F0);
  static const primary = BrandColors.indigo; // 6.6:1 on white
  static const onPrimary = Color(0xFFFFFFFF);
  // Dark enough for text on a chip tinted with the same color.
  static const success = Color(0xFF166534); // 7.1:1
  static const danger = Color(0xFFB91C1C); // 6.5:1
  static const warning = Color(0xFF9A3412); // 7.3:1
  static const amber = Color(0xFFD97706); // 3.2:1, graphics only
  static const field = Color(0xFFF5F5F8);
}

abstract final class DarkPalette {
  static const background = Color(0xFF0B1020);
  static const surface = Color(0xFF151B2E);
  static const surfaceMuted = Color(0xFF1E2538);
  static const onSurface = Color(0xFFF1F5F9); // 15.6:1 on surface
  static const onSurfaceMuted = Color(0xFF94A3B8); // 6.7:1 on surface
  static const outline = Color(0xFF2B3550);
  static const primary = Color(0xFFA99BFF); // 7.2:1 on surface
  static const onPrimary = Color(0xFF160B45); // 7.6:1 on primary
  static const success = Color(0xFF4ADE80); // 9.8:1
  static const danger = Color(0xFFF87171); // 6.2:1
  static const warning = Color(0xFFFDBA74); // 10:1
  static const amber = Color(0xFFFBBF24); // 10.2:1
}

/// Spacing scale (dp) — use these, not ad-hoc numbers.
abstract final class Space {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;

  /// Side margin of every page.
  static const page = 20.0;
}

abstract final class Radii {
  /// The indicator inside a segmented control.
  static const sm = 10.0;

  /// Buttons, inputs, segmented controls.
  static const md = 14.0;

  /// Cards and dialogs.
  static const lg = 20.0;

  /// Chips, badges, the tab bar.
  static const pill = 999.0;
}

/// Minimum touch target (Material / accessibility guidance).
const double kMinTouchTarget = 48;

/// Behind every dialog and bottom sheet: black, 35%.
const kModalBarrierColor = Color(0x59000000);
