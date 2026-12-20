import 'package:material_ui/material_ui.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/auth/auth_controller.dart';
import 'core/settings/app_settings.dart';
import 'core/settings/launch_appearance.dart';

Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: binding);
  final container = ProviderContainer(
    // Riverpod 3 retries failing providers by default; screens show an
    // error with a "Retry" button instead, so the user stays in control.
    retry: (_, _) => null,
  );
  await readyForFirstFrame(container);
  // Kept alive for as long as the app runs.
  container.listen(launchAppearanceProvider, (_, _) {});
  runApp(UncontrolledProviderScope(container: container, child: const MentorioApp()));
  WidgetsBinding.instance.addPostFrameCallback((_) => FlutterNativeSplash.remove());
}

/// The splash stays until the theme, the language and the session are known:
/// a first frame drawn earlier would be in the wrong color. Both are short
/// reads from the phone. If one hangs, the app opens anyway and shows
/// StartupScreen meanwhile.
Future<void> readyForFirstFrame(ProviderContainer container) => Future.wait([
  container.read(appSettingsProvider.notifier).loaded,
  container.read(authControllerProvider.notifier).restored,
]).timeout(const Duration(seconds: 3), onTimeout: () => const []);
