import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mentorio/core/auth/auth_controller.dart';
import 'package:mentorio/core/auth/session.dart';
import 'package:mentorio/core/auth/token_store.dart';
import 'package:mentorio/core/cache/cache_store.dart';
import 'package:mentorio/core/settings/app_settings.dart';
import 'package:mentorio/core/settings/launch_appearance.dart';
import 'package:mentorio/main.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../support/fake_adapter.dart';

class _HangingTokenStore extends MemoryTokenStore {
  @override
  Future<AuthTokens?> readTokens() => Completer<AuthTokens?>().future;
}

/// On a phone in dark mode the splash was black and the app then turned
/// white. What Android is told decides the splash of the next launch.
void main() {
  final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  late List<Object?> told;

  setUp(() {
    told = [];
    messenger.setMockMethodCallHandler(launchAppearanceChannel, (call) async {
      told.add(call.arguments);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(launchAppearanceChannel, null));
  });

  ProviderContainer start({required bool signedIn, String? theme, TokenStore? tokens}) {
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.withData({'settings.theme': ?theme});
    final container = ProviderContainer(
      overrides: [
        cacheStoreProvider.overrideWithValue(MemoryCacheStore()),
        tokenStoreProvider.overrideWithValue(
          tokens ??
              (signedIn
                  ? MemoryTokenStore(
                      tokens: const AuthTokens(access: 'a', refresh: 'r'),
                      user: SessionUser.fromJson(userJson()),
                    )
                  : MemoryTokenStore()),
        ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  for (final (signedIn, theme, expected) in [
    (true, 'light', 'light'),
    (true, 'dark', 'dark'),
    (true, null, 'system'),
    (false, 'dark', 'light'),
    (false, null, 'light'),
  ]) {
    test('signed in: $signedIn, theme: $theme → $expected, told once', () async {
      final container = start(signedIn: signedIn, theme: theme);
      await readyForFirstFrame(container);
      container.listen(launchAppearanceProvider, (_, _) {});
      await pumpEventQueue();
      expect(told, [expected]);
    });
  }

  test('a new theme and a sign-out are passed on', () async {
    final container = start(signedIn: true, theme: 'light');
    await readyForFirstFrame(container);
    container.listen(launchAppearanceProvider, (_, _) {});
    await pumpEventQueue();
    await container.read(appSettingsProvider.notifier).setThemeMode(ThemeMode.dark);
    await pumpEventQueue();
    expect(container.read(authControllerProvider), isA<SignedIn>());
    container.read(authControllerProvider.notifier).sessionExpired();
    await pumpEventQueue();
    expect(told, ['light', 'dark', 'light']);
  });

  test('the first frame waits for the saved theme and session', () async {
    final container = start(signedIn: true, theme: 'dark');
    await readyForFirstFrame(container);
    expect(container.read(appSettingsProvider).themeMode, ThemeMode.dark);
    expect(container.read(authControllerProvider), isA<SignedIn>());
  });

  testWidgets('a keystore that never answers does not block the app', (tester) async {
    final container = start(signedIn: true, tokens: _HangingTokenStore());
    var ready = false;
    unawaited(readyForFirstFrame(container).then((_) => ready = true));
    await tester.pump(const Duration(seconds: 2));
    expect(ready, isFalse);
    await tester.pump(const Duration(seconds: 2));
    expect(ready, isTrue);
  });
}
