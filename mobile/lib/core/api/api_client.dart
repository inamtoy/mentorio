import 'dart:async';

import 'package:dio/dio.dart';

import '../auth/session.dart';
import '../auth/token_store.dart';
import '../config/env.dart';
import 'api_exception.dart';

/// Requests marked with this extra never carry a token and are never
/// retried after a refresh (login, refresh, password reset).
const String kSkipAuth = 'skipAuth';
const String _kRetried = 'retriedAfterRefresh';

/// Thin wrapper over Dio for the backend's `{success, message, data}`
/// envelope. Every method returns the envelope's `data` or throws an
/// [ApiException].
class ApiClient {
  ApiClient({
    required TokenStore tokens,
    required void Function() onSessionExpired,
    String? baseUrl,
    HttpClientAdapter? adapter,
  }) : _tokens = tokens {
    final options = BaseOptions(
      baseUrl: baseUrl ?? Env.apiV1Base,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 60),
      headers: {'Accept': 'application/json'},
    );
    dio = Dio(options);
    _refreshDio = Dio(options);
    if (adapter != null) {
      dio.httpClientAdapter = adapter;
      _refreshDio.httpClientAdapter = adapter;
    }
    dio.interceptors.add(_AuthInterceptor(this, onSessionExpired));
  }

  late final Dio dio;
  late final Dio _refreshDio;
  final TokenStore _tokens;
  Future<AuthTokens?>? _refreshing;

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => dio.get<dynamic>(path, queryParameters: _clean(query)));

  Future<dynamic> post(String path, {Object? body, bool skipAuth = false}) => _send(
    () => dio.post<dynamic>(
      path,
      data: body,
      options: Options(extra: {kSkipAuth: skipAuth}),
    ),
  );

  Future<dynamic> patch(String path, {Object? body}) => _send(() => dio.patch<dynamic>(path, data: body));

  /// Multipart upload; [onProgress] gets (sent, total) bytes.
  Future<dynamic> upload(String path, FormData form, {ProgressCallback? onProgress, CancelToken? cancel}) => _send(
    () => dio.post<dynamic>(
      path,
      data: form,
      onSendProgress: onProgress,
      cancelToken: cancel,
      options: Options(sendTimeout: const Duration(minutes: 3)),
    ),
  );

  /// Streams a file to [savePath] (authenticated, like every other call).
  Future<void> download(String path, String savePath, {ProgressCallback? onProgress}) async {
    try {
      await dio.download(path, savePath, onReceiveProgress: onProgress);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// Follows the backend's page-number pagination until the last page or
  /// [maxPages], whichever comes first.
  Future<List<Map<String, dynamic>>> getAll(
    String path, {
    Map<String, dynamic>? query,
    int pageSize = 100,
    int maxPages = 20,
  }) async {
    final results = <Map<String, dynamic>>[];
    for (var page = 1; page <= maxPages; page++) {
      final data = await get(path, query: {...?query, 'page': page, 'page_size': pageSize});
      final page0 = Page.fromData(data);
      results.addAll(page0.results);
      if (!page0.hasNext) break;
    }
    return results;
  }

  Future<Page> getPage(String path, {Map<String, dynamic>? query, int page = 1, int pageSize = 20}) async =>
      Page.fromData(await get(path, query: {...?query, 'page': page, 'page_size': pageSize}));

  Future<dynamic> _send(Future<Response<dynamic>> Function() call) async {
    try {
      final response = await call();
      final body = response.data;
      if (body is Map && body.containsKey('data')) return body['data'];
      return body;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  static Map<String, dynamic>? _clean(Map<String, dynamic>? query) =>
      query == null ? null : (Map.of(query)..removeWhere((_, v) => v == null || v == ''));

  /// Ends the server session of [tokens]. They are passed in, not read from
  /// the store: by now the app may have forgotten them, or hold the tokens
  /// of another account, which this must never touch.
  Future<void> endSession(AuthTokens tokens) => _send(() async {
    Future<Response<dynamic>> logout(AuthTokens t) => _refreshDio.post<dynamic>(
      'auth/logout/',
      data: {'refresh': t.refresh},
      options: Options(headers: {'Authorization': 'Bearer ${t.access}'}),
    );
    try {
      return await logout(tokens);
    } on DioException catch (e) {
      if (e.response?.statusCode != 401) rethrow;
      // The access token had expired; the endpoint needs a valid one.
      final response = await _refreshDio.post<dynamic>('auth/mobile/refresh/', data: {'refresh': tokens.refresh});
      final data = (response.data as Map)['data'] as Map<String, dynamic>;
      return logout(AuthTokens.fromJson(data['tokens'] as Map<String, dynamic>));
    }
  });

  /// One refresh at a time: concurrent 401s all wait on the same call.
  /// Returns null when the server refused the refresh token (signed out);
  /// throws [ApiException] when the refresh couldn't be attempted (offline).
  Future<AuthTokens?> refreshTokens() {
    return _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);
  }

  Future<AuthTokens?> _doRefresh() async {
    final current = await _tokens.readTokens();
    if (current == null) return null;
    try {
      final response = await _refreshDio.post<dynamic>('auth/mobile/refresh/', data: {'refresh': current.refresh});
      final data = (response.data as Map)['data'] as Map<String, dynamic>;
      final tokens = AuthTokens.fromJson(data['tokens'] as Map<String, dynamic>);
      _ensureSameSession(current);
      await _tokens.save(tokens);
      return tokens;
    } on DioException catch (e) {
      _ensureSameSession(current);
      final error = ApiException.fromDio(e);
      if (error.kind == ApiErrorKind.unauthorized || error.kind == ApiErrorKind.forbidden) return null;
      throw error;
    }
  }

  /// The user may sign out, or into another account, while a refresh is in
  /// flight. Its answer belongs to the old session: it must neither
  /// overwrite the new account's tokens nor sign that account out.
  void _ensureSameSession(AuthTokens used) {
    if (_tokens.current?.refresh != used.refresh) throw const ApiException(ApiErrorKind.unauthorized);
  }
}

class _AuthInterceptor extends Interceptor {
  _AuthInterceptor(this._client, this._onSessionExpired);

  final ApiClient _client;
  final void Function() _onSessionExpired;

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    if (options.extra[kSkipAuth] != true) {
      final tokens = await _client._tokens.readTokens();
      if (tokens != null) options.headers['Authorization'] = 'Bearer ${tokens.access}';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final request = err.requestOptions;
    final eligible =
        err.response?.statusCode == 401 && request.extra[kSkipAuth] != true && request.extra[_kRetried] != true;
    if (!eligible) return handler.next(err);

    final AuthTokens? fresh;
    try {
      fresh = await _client.refreshTokens();
    } on ApiException catch (e) {
      return handler.next(DioException(requestOptions: request, error: e, type: DioExceptionType.unknown));
    }
    if (fresh == null) {
      _onSessionExpired();
      return handler.next(err);
    }
    request.extra[_kRetried] = true;
    request.headers['Authorization'] = 'Bearer ${fresh.access}';
    // A FormData body can be sent only once; the retry needs a fresh copy.
    if (request.data is FormData) request.data = (request.data as FormData).clone();
    try {
      handler.resolve(await _client.dio.fetch<dynamic>(request));
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}

/// One page of a paginated list envelope.
class Page {
  const Page({required this.results, required this.count, required this.page, required this.hasNext});

  final List<Map<String, dynamic>> results;
  final int count;
  final int page;
  final bool hasNext;

  factory Page.fromData(dynamic data) {
    if (data is List) {
      return Page(results: data.cast<Map<String, dynamic>>(), count: data.length, page: 1, hasNext: false);
    }
    final map = data as Map<String, dynamic>;
    final pagination = (map['pagination'] as Map<String, dynamic>?) ?? const {};
    final results = (map['results'] as List? ?? const []).cast<Map<String, dynamic>>();
    return Page(
      results: results,
      count: pagination['count'] as int? ?? results.length,
      page: pagination['page'] as int? ?? 1,
      hasNext: pagination['next'] != null,
    );
  }
}
