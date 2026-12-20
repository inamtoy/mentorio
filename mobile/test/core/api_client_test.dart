import 'package:flutter_test/flutter_test.dart';
import 'package:mentorio/core/api/api_client.dart';
import 'package:mentorio/core/api/api_exception.dart';
import 'package:mentorio/core/auth/session.dart';
import 'package:mentorio/core/auth/token_store.dart';

import '../support/fake_adapter.dart';

void main() {
  late MemoryTokenStore store;
  late int expiredCalls;

  setUp(() {
    store = MemoryTokenStore(
      tokens: const AuthTokens(access: 'access-old', refresh: 'refresh-old'),
    );
    expiredCalls = 0;
  });

  ApiClient client(FakeAdapter adapter) => ApiClient(
    tokens: store,
    onSessionExpired: () => expiredCalls++,
    baseUrl: 'https://test/api/v1/',
    adapter: adapter,
  );

  test('sends the access token as Bearer and unwraps the envelope', () async {
    final adapter = FakeAdapter({
      'GET groups/': (r) => FakeResponse(200, envelope({'ok': r.headers['Authorization']})),
    });

    final data = await client(adapter).get('groups/');

    expect(data, {'ok': 'Bearer access-old'});
  });

  test('on 401 refreshes once, stores the rotated pair and retries', () async {
    final adapter = FakeAdapter({
      'GET groups/': (r) => r.headers['Authorization'] == 'Bearer access-new'
          ? FakeResponse(200, envelope('fresh'))
          : FakeResponse(401, envelope(null, success: false, message: 'Token expired')),
      'POST auth/mobile/refresh/': (r) {
        expect(r.data, {'refresh': 'refresh-old'});
        return FakeResponse(200, envelope({'role': 'student', 'tokens': tokensJson('new')}));
      },
    });

    final data = await client(adapter).get('groups/');

    expect(data, 'fresh');
    expect(adapter.count('POST auth/mobile/refresh/'), 1);
    expect(store.current?.access, 'access-new');
    expect(store.current?.refresh, 'refresh-new');
    expect(expiredCalls, 0);
  });

  test('concurrent 401s share a single refresh', () async {
    final adapter = FakeAdapter({
      'GET a/': (r) => r.headers['Authorization'] == 'Bearer access-new'
          ? FakeResponse(200, envelope('a'))
          : FakeResponse(401, envelope(null, success: false)),
      'GET b/': (r) => r.headers['Authorization'] == 'Bearer access-new'
          ? FakeResponse(200, envelope('b'))
          : FakeResponse(401, envelope(null, success: false)),
      'POST auth/mobile/refresh/': (_) => FakeResponse(200, envelope({'role': 'student', 'tokens': tokensJson('new')})),
    });
    final api = client(adapter);

    final results = await Future.wait([api.get('a/'), api.get('b/')]);

    expect(results, ['a', 'b']);
    expect(adapter.count('POST auth/mobile/refresh/'), 1);
  });

  test('a refused refresh signs out and surfaces 401 without looping', () async {
    final adapter = FakeAdapter({
      'GET groups/': (_) => FakeResponse(401, envelope(null, success: false)),
      'POST auth/mobile/refresh/': (_) => FakeResponse(401, envelope(null, success: false, message: 'revoked')),
    });

    await expectLater(
      client(adapter).get('groups/'),
      throwsA(isA<ApiException>().having((e) => e.kind, 'kind', ApiErrorKind.unauthorized)),
    );
    expect(expiredCalls, 1);
    expect(adapter.count('GET groups/'), 1);
  });

  for (final status in [200, 401]) {
    test('a refresh answered $status after switching accounts leaves the new session alone', () async {
      final adapter = FakeAdapter({
        'GET groups/': (_) => FakeResponse(401, envelope(null, success: false)),
        'POST auth/mobile/refresh/': (_) {
          // Meanwhile the user signed out and into another account.
          store.save(const AuthTokens(access: 'access-other', refresh: 'refresh-other'));
          return FakeResponse(status, envelope({'tokens': tokensJson('late')}));
        },
      });

      await expectLater(client(adapter).get('groups/'), throwsA(isA<ApiException>()));
      expect(store.current?.refresh, 'refresh-other');
      expect(expiredCalls, 0);
      expect(adapter.count('GET groups/'), 1);
    });
  }

  test('a still-401 retry does not refresh a second time', () async {
    final adapter = FakeAdapter({
      'GET groups/': (_) => FakeResponse(401, envelope(null, success: false)),
      'POST auth/mobile/refresh/': (_) => FakeResponse(200, envelope({'role': 'student', 'tokens': tokensJson('new')})),
    });

    await expectLater(client(adapter).get('groups/'), throwsA(isA<ApiException>()));
    expect(adapter.count('POST auth/mobile/refresh/'), 1);
    expect(adapter.count('GET groups/'), 2);
  });

  test('validation errors keep field messages', () async {
    final adapter = FakeAdapter({
      'POST attendance/bulk/': (_) => FakeResponse(
        400,
        envelope(
          {
            'date': ['Teachers can only mark attendance for today.'],
          },
          success: false,
          message: 'x',
        ),
      ),
    });

    try {
      await client(adapter).post('attendance/bulk/', body: {});
      fail('should throw');
    } on ApiException catch (e) {
      expect(e.kind, ApiErrorKind.validation);
      expect(e.firstFieldError('date'), contains('today'));
    }
  });

  test('password_change_required 403 is recognised', () async {
    final adapter = FakeAdapter({
      'GET groups/': (_) => FakeResponse(
        403,
        envelope({
          'password': ['Set a new password'],
          'code': ['password_change_required'],
        }, success: false),
      ),
    });

    await expectLater(
      client(adapter).get('groups/'),
      throwsA(isA<ApiException>().having((e) => e.kind, 'kind', ApiErrorKind.passwordChangeRequired)),
    );
  });

  test('getAll follows pagination', () async {
    final adapter = FakeAdapter({
      'GET groups/': (r) {
        final page = r.queryParameters['page'] as int;
        return FakeResponse(
          200,
          envelope({
            'results': [
              {'id': 'g$page'},
            ],
            'pagination': {'count': 2, 'page': page, 'next': page == 1 ? 'next-url' : null},
          }),
        );
      },
    });

    final rows = await client(adapter).getAll('groups/');

    expect(rows.map((r) => r['id']), ['g1', 'g2']);
  });
}
