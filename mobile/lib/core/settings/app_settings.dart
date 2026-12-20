import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  const AppSettings({this.locale, this.themeMode = ThemeMode.system});

  /// null until chosen: then the signed-in user's server language, then uz.
  final Locale? locale;
  final ThemeMode themeMode;

  AppSettings copyWith({Locale? locale, ThemeMode? themeMode}) =>
      AppSettings(locale: locale ?? this.locale, themeMode: themeMode ?? this.themeMode);
}

const supportedLanguageCodes = ['uz', 'ru'];

final settingsPrefsProvider = Provider<SharedPreferencesAsync>((ref) => SharedPreferencesAsync());

final appSettingsProvider = NotifierProvider<AppSettingsController, AppSettings>(AppSettingsController.new);

/// Preferences, not data: they survive logout (only tokens and cached API
/// data are wiped).
class AppSettingsController extends Notifier<AppSettings> {
  static const _localeKey = 'settings.locale';
  static const _themeKey = 'settings.theme';

  SharedPreferencesAsync get _prefs => ref.read(settingsPrefsProvider);

  /// Completes once the saved choices are in [state]; never fails.
  late Future<void> loaded;

  @override
  AppSettings build() {
    loaded = _load().catchError((Object e) => debugPrint('Reading settings failed: $e'));
    return const AppSettings();
  }

  Future<void> _load() async {
    // Left over from versions with a choice of glass effect.
    await _prefs.clear(allowList: {'settings.glass', 'glass.autoDemoted'});
    final code = await _prefs.getString(_localeKey);
    final theme = await _prefs.getString(_themeKey);
    state = AppSettings(
      locale: supportedLanguageCodes.contains(code) ? Locale(code!) : null,
      themeMode: ThemeMode.values.firstWhere((m) => m.name == theme, orElse: () => ThemeMode.system),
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
}
