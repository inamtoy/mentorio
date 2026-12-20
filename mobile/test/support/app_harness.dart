import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mentorio/app.dart';
import 'package:mentorio/core/api/api_client.dart';
import 'package:mentorio/core/auth/auth_controller.dart';
import 'package:mentorio/core/auth/session.dart';
import 'package:mentorio/core/auth/token_store.dart';
import 'package:mentorio/core/cache/cache_store.dart';
import 'package:mentorio/core/router/app_router.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'fake_adapter.dart';

/// The real app (router, theme, l10n, providers) over a fake API, so a
/// screen test exercises what the user sees and not one isolated widget.
class AppHarness {
  AppHarness._(this.container, this.adapter);

  final ProviderContainer container;
  final FakeAdapter adapter;

  GoRouter get router => container.read(routerProvider);

  /// [role] null starts signed out. [size] is in logical pixels.
  static Future<AppHarness> pump(
    WidgetTester tester, {
    required Map<String, FakeHandler> api,
    String? role,
    String locale = 'uz',
    Size size = const Size(360, 780),
    double textScale = 1,
    bool dark = false,
    FakeViewPadding padding = FakeViewPadding.zero,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size
      ..padding = padding
      ..viewPadding = padding;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.withData({
      'settings.locale': locale,
      'settings.theme': dark ? 'dark' : 'light',
    });

    final adapter = FakeAdapter(api);
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        tokenStoreProvider.overrideWithValue(
          role == null
              ? MemoryTokenStore()
              : MemoryTokenStore(
                  tokens: const AuthTokens(access: 'a', refresh: 'r'),
                  user: SessionUser.fromJson(userJson(role: role)),
                ),
        ),
        cacheStoreProvider.overrideWithValue(MemoryCacheStore()),
        apiClientProvider.overrideWith(
          (ref) => ApiClient(
            tokens: ref.watch(tokenStoreProvider),
            onSessionExpired: () => ref.read(authControllerProvider.notifier).sessionExpired(),
            baseUrl: 'https://test/api/v1/',
            adapter: adapter,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const MentorioApp()));
    final harness = AppHarness._(container, adapter);
    await harness.settle(tester);
    return harness;
  }

  Future<void> open(WidgetTester tester, String location) async {
    router.go(location);
    await settle(tester);
  }

  /// Like pumpAndSettle, but bounded: skeletons pulse for as long as they
  /// are on screen, which would make pumpAndSettle time out.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
}

/// Tests draw text with a font of square glyphs, about twice as wide as
/// the real one, so every overflow check would lie. Roboto ships with the
/// Flutter SDK. Called once per file by `test/screens/flutter_test_config.dart`:
/// loading inside a test would leave a pending relayout behind.
Future<void> loadRealFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) fail('FLUTTER_ROOT is not set; run these tests with `flutter test`.');
  // Matched without case: file names differ between SDK versions.
  final files = {
    for (final f in Directory('$root/bin/cache/artifacts/material_fonts').listSync().whereType<File>())
      f.uri.pathSegments.last.toLowerCase(): f,
  };
  Future<ByteData> read(String name) async => ByteData.sublistView(files[name]!.readAsBytesSync());
  final roboto = FontLoader('Roboto');
  for (final weight in ['regular', 'medium', 'bold']) {
    roboto.addFont(read('roboto-$weight.ttf'));
  }
  await roboto.load();
  final icons = FontLoader('MaterialIcons')..addFont(read('materialicons-regular.otf'));
  await icons.load();
}
