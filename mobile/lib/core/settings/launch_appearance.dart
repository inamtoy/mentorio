import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/auth_controller.dart';
import 'app_settings.dart';

const launchAppearanceChannel = MethodChannel('uz.mentorio.app/appearance');

/// The look of the first screen after a launch: the sign-in pages are always
/// white, everything behind them follows the chosen theme.
ThemeMode launchThemeMode(AuthState auth, ThemeMode chosen) => auth is SignedIn ? chosen : ThemeMode.light;

/// Tells Android which look the next launch will have. Android draws the
/// splash before any of our code runs and, left alone, colors it by the
/// phone's dark mode: a black flash before a light app. Android 12+ remembers
/// what it is told here; older versions keep following the phone.
final launchAppearanceProvider = Provider<void>((ref) {
  final auth = ref.watch(authControllerProvider);
  final chosen = ref.watch(appSettingsProvider.select((s) => s.themeMode));
  if (auth is AuthRestoring) return;
  _tellAndroid(launchThemeMode(auth, chosen));
});

Future<void> _tellAndroid(ThemeMode mode) async {
  if (defaultTargetPlatform != TargetPlatform.android) return;
  try {
    await launchAppearanceChannel.invokeMethod<void>('setNightMode', mode.name);
  } on Object catch (e) {
    // Only the splash color depends on it.
    debugPrint('Setting the launch appearance failed: $e');
  }
}
