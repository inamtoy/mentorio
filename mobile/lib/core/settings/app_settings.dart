import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The user's "Glass effect" choice in Profile. [auto] lets the app pick
/// [full] or [simple] from how the device copes (see GlassController).
enum GlassPreference { auto, full, simple, off }

class AppSettings {
  const AppSettings({this.locale, this.themeMode = ThemeMode.system, this.glass = GlassPreference.auto});

  /// null until chosen: then the signed-in user's server language, then uz.
  final Locale? locale;
  final ThemeMode themeMode;
  final GlassPreference glass;

  AppSettings copyWith({Locale? locale, ThemeMode? themeMode, GlassPreference? glass}) => AppSettings(
        locale: locale ?? this.locale,
        themeMode: themeMode ?? this.themeMode,
        glass: glass ?? this.glass,
      );
}

const supportedLanguageCodes = ['uz', 'ru'];

final settingsPrefsProvider = Provider<SharedPreferencesAsync>((ref) => SharedPreferencesAsync());

final appSettingsProvider = NotifierProvider<AppSettingsController, AppSettings>(AppSettingsController.new);

/// Preferences, not data: they survive logout (only tokens and cached API
/// data are wiped).
class AppSettingsController extends Notifier<AppSettings> {
  static const _localeKey = 'settings.locale';
  static const _themeKey = 'settings.theme';
  static const _glassKey = 'settings.glass';

  SharedPreferencesAsync get _prefs => ref.read(settingsPrefsProvider);

  @override
  AppSettings build() {
    unawaited(_load());
    return const AppSettings();
  }

  Future<void> _load() async {
    final code = await _prefs.getString(_localeKey);
    final theme = await _prefs.getString(_themeKey);
    final glass = await _prefs.getString(_glassKey);
    state = AppSettings(
      locale: supportedLanguageCodes.contains(code) ? Locale(code!) : null,
      themeMode: ThemeMode.values.firstWhere((m) => m.name == theme, orElse: () => ThemeMode.system),
      glass: GlassPreference.values.firstWhere((g) => g.name == glass, orElse: () => GlassPreference.auto),
    );
  }

  Future<void> setLocale(Locale locale) async {
    state = state.copyWith(locale: locale);
    await _prefs.setString(_localeKey, locale.languageCode);
  }

  /// Seeds the language from the account on a device that never chose one.
  Future<void> adoptServerLanguage(String code) async {
    if (state.locale != null || !supportedLanguageCodes.contains(code)) return;
    await setLocale(Locale(code));
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await _prefs.setString(_themeKey, mode.name);
  }

  Future<void> setGlass(GlassPreference glass) async {
    state = state.copyWith(glass: glass);
    await _prefs.setString(_glassKey, glass.name);
  }
}
