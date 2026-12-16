/// Build-time configuration. Pass `--dart-define=API_URL=...` to point the
/// app at another backend, e.g. a local one through `adb reverse`:
/// `--dart-define=API_URL=http://127.0.0.1:8000/api/`.
abstract final class Env {
  static const String apiUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'https://mentorio.uz/api/',
  );

  /// Every endpoint lives under `/api/v1/`; [apiUrl] stops at `/api/`.
  static String get apiV1Base {
    final base = apiUrl.endsWith('/') ? apiUrl : '$apiUrl/';
    return '${base}v1/';
  }

  /// Where admins, parents and super-admins are sent instead.
  static const String webUrl = 'https://mentorio.uz';
}
