import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentorio/core/api/api_client.dart';
import 'package:mentorio/core/api/api_exception.dart';
import 'package:mentorio/core/auth/auth_controller.dart';
import 'package:mentorio/core/auth/session.dart';
import 'package:mentorio/core/auth/token_store.dart';
import 'package:mentorio/core/cache/cache_store.dart';

import '../support/fake_adapter.dart';

void main() {
  late MemoryTokenStore store;
  late MemoryCacheStore cache;

  ProviderContainer containerWith(FakeAdapter adapter) {
    final container = ProviderContainer(
      overrides: [
        tokenStoreProvider.overrideWithValue(store),
        cacheStoreProvider.overrideWithValue(cache),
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
    return container;
  }

  Future<AuthState> settled(ProviderContainer c) async {
    c.read(authControllerProvider);
    for (var i = 0; i < 20 && c.read(authControllerProvider) is AuthRestoring; i++) {
      await Future<void>.delayed(Duration.zero);
    }
    return c.read(authControllerProvider);
  }

  setUp(() {
    store = MemoryTokenStore();
    cache = MemoryCacheStore();
  });

  test('starts signed out with nothing stored', () async {
    final c = containerWith(FakeAdapter({}));
    expect(await settled(c), isA<SignedOut>());
  });

  test('restores a stored student session without a network call', () async {
    store = MemoryTokenStore(
      tokens: const AuthTokens(access: 'a', refresh: 'r'),
      user: SessionUser.fromJson(userJson()),
    );
    final adapter = FakeAdapter({});
    final c = containerWith(adapter);

    final state = await settled(c);

    expect(state, isA<SignedIn>());
    expect((state as SignedIn).user.studentProfileId, 'sp-1');
    expect(adapter.requests, isEmpty);
  });

  test('login stores tokens and user in the secure store', () async {
    final c = containerWith(
      FakeAdapter({
        'POST auth/mobile/login/': (r) {
          expect(r.data, {'login_id': '901234567', 'password': 'pw'});
          return FakeResponse(200, envelope({'user': userJson(role: 'teacher'), 'tokens': tokensJson('1')}));
        },
      }),
    );
    await settled(c);

    await c.read(authControllerProvider.notifier).login(' 901234567 ', 'pw');

    final state = c.read(authControllerProvider);
    expect(state, isA<SignedIn>());
    expect((state as SignedIn).user.role, AppRole.teacher);
    expect(store.current?.refresh, 'refresh-1');
    expect(store.user?.teacherProfileId, 'tp-1');
  });

  test('wrong password surfaces 401 and stays signed out', () async {
    final c = containerWith(
      FakeAdapter({
        'POST auth/mobile/login/': (_) =>
            FakeResponse(401, envelope(null, success: false, message: 'Invalid login ID or password.')),
      }),
    );
    await settled(c);

    await expectLater(
      c.read(authControllerProvider.notifier).login('x', 'y'),
      throwsA(isA<ApiException>().having((e) => e.kind, 'kind', ApiErrorKind.unauthorized)),
    );
    expect(c.read(authControllerProvider), isA<SignedOut>());
    expect(store.current, isNull);
  });

  for (final role in ['center_admin', 'parent', 'super_admin', null]) {
    test('role $role is turned away and its session closed on the server', () async {
      final adapter = FakeAdapter({
        'POST auth/mobile/login/': (_) => FakeResponse(
          200,
          envelope({
            'user': {...userJson(), 'role': role},
            'tokens': tokensJson('1'),
          }),
        ),
        'POST auth/logout/': (r) {
          expect(r.headers['Authorization'], 'Bearer access-1');
          expect(r.data, {'refresh': 'refresh-1'});
          return FakeResponse(200, envelope(null));
        },
      });
      final c = containerWith(adapter);
      await settled(c);

      await c.read(authControllerProvider.notifier).login('x', 'y');

      expect(c.read(authControllerProvider), isA<UnsupportedRole>());
      expect(adapter.count('POST auth/logout/'), 1);
      expect(store.current, isNull);
      expect(store.user, isNull);
    });
  }

  test('logout revokes on the server and wipes tokens and cache', () async {
    store = MemoryTokenStore(
      tokens: const AuthTokens(access: 'a', refresh: 'r'),
      user: SessionUser.fromJson(userJson()),
    );
    await cache.write('schedule', [1, 2]);
    final adapter = FakeAdapter({'POST auth/logout/': (_) => FakeResponse(200, envelope(null))});
    final c = containerWith(adapter);
    await settled(c);

    await c.read(authControllerProvider.notifier).logout();

    expect(c.read(authControllerProvider), isA<SignedOut>());
    expect(store.current, isNull);
    expect(cache.entries, isEmpty);
  });

  test('logout changes the state before anything is awaited, and sends the old tokens', () async {
    store = MemoryTokenStore(
      tokens: const AuthTokens(access: 'a', refresh: 'r'),
      user: SessionUser.fromJson(userJson()),
    );
    final adapter = FakeAdapter({'POST auth/logout/': (_) => FakeResponse(200, envelope(null))});
    final c = containerWith(adapter);
    await settled(c);

    final done = c.read(authControllerProvider.notifier).logout();
    expect(c.read(authControllerProvider), isA<SignedOut>());
    expect(store.current, isNull);

    await done;
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(adapter.requests.single.headers['Authorization'], 'Bearer a');
    expect(adapter.requests.single.data, {'refresh': 'r'});
  });

  test('logout with an expired access token still ends the server session, without touching a new sign-in', () async {
    store = MemoryTokenStore(
      tokens: const AuthTokens(access: 'old', refresh: 'r'),
      user: SessionUser.fromJson(userJson()),
    );
    final adapter = FakeAdapter({
      'POST auth/logout/': (r) => r.headers['Authorization'] == 'Bearer access-2'
          ? FakeResponse(200, envelope(null))
          : FakeResponse(401, envelope(null, success: false)),
      'POST auth/mobile/refresh/': (r) {
        expect(r.data, {'refresh': 'r'});
        return FakeResponse(200, envelope({'tokens': tokensJson('2')}));
      },
      'POST auth/mobile/login/': (_) =>
          FakeResponse(200, envelope({'user': userJson(role: 'teacher'), 'tokens': tokensJson('new')})),
    });
    final c = containerWith(adapter);
    await settled(c);
    final auth = c.read(authControllerProvider.notifier);

    await auth.logout();
    await auth.login('x', 'y');
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(adapter.count('POST auth/logout/'), 2);
    expect(store.current?.refresh, 'refresh-new');
    expect(c.read(authControllerProvider), isA<SignedIn>());
  });

  test('logout still signs out locally when offline', () async {
    store = MemoryTokenStore(
      tokens: const AuthTokens(access: 'a', refresh: 'r'),
      user: SessionUser.fromJson(userJson()),
    );
    final c = containerWith(FakeAdapter({}));
    await settled(c);

    await c.read(authControllerProvider.notifier).logout();

    expect(c.read(authControllerProvider), isA<SignedOut>());
    expect(store.current, isNull);
  });

  test('a refused refresh mid-session signs out with the expiry notice', () async {
    store = MemoryTokenStore(
      tokens: const AuthTokens(access: 'a', refresh: 'r'),
      user: SessionUser.fromJson(userJson()),
    );
    await cache.write('k', 1);
    final c = containerWith(
      FakeAdapter({
        'GET groups/': (_) => FakeResponse(401, envelope(null, success: false)),
        'POST auth/mobile/refresh/': (_) => FakeResponse(401, envelope(null, success: false)),
      }),
    );
    await settled(c);

    await expectLater(c.read(apiClientProvider).get('groups/'), throwsA(isA<ApiException>()));
    await Future<void>.delayed(Duration.zero);

    final state = c.read(authControllerProvider);
    expect(state, isA<SignedOut>());
    expect((state as SignedOut).sessionExpired, isTrue);
    expect(store.current, isNull);
    expect(cache.entries, isEmpty);
  });

  test('changing an admin-set password keeps the typed one only in memory', () async {
    final adapter = FakeAdapter({
      'POST auth/mobile/login/': (_) =>
          FakeResponse(200, envelope({'user': userJson(mustChange: true), 'tokens': tokensJson('1')})),
      'PATCH users/u-1/': (r) {
        expect(r.data, {'password': 'new-password', 'current_password': 'temp-pass'});
        return FakeResponse(200, envelope({'id': 'u-1'}));
      },
    });
    final c = containerWith(adapter);
    await settled(c);
    final auth = c.read(authControllerProvider.notifier);

    await auth.login('x', 'temp-pass');
    expect(auth.pendingCurrentPassword, 'temp-pass');
    expect(store.user?.toJson().values, isNot(contains('temp-pass')));

    await auth.changePassword(currentPassword: auth.pendingCurrentPassword!, newPassword: 'new-password');

    expect((c.read(authControllerProvider) as SignedIn).user.mustChangePassword, isFalse);
    expect(store.user?.mustChangePassword, isFalse);
    expect(auth.pendingCurrentPassword, isNull);
  });
}
