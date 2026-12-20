import 'package:material_ui/material_ui.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';

void main() {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: binding);
  runApp(
    ProviderScope(
      // Riverpod 3 retries failing providers by default; screens show an
      // error with a "Retry" button instead, so the user stays in control.
      retry: (_, _) => null,
      child: const MentorioApp(),
    ),
  );
  // The Flutter startup screen shows the same mark, so drop the native
  // splash at the first frame.
  WidgetsBinding.instance.addPostFrameCallback((_) => FlutterNativeSplash.remove());
}
