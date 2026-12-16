import '../api/api_exception.dart';
import '../cache/cache_store.dart';

/// Data for a screen, plus where it came from. When [savedAt] is set the
/// network failed and this is the last saved copy: screens show it with a
/// "as of …" notice instead of an error.
class Snapshot<T> {
  const Snapshot(this.data, {this.savedAt, this.error});

  final T data;

  /// When the cached copy was saved; null for fresh data.
  final DateTime? savedAt;

  /// Why the fresh load failed (only with [savedAt]).
  final Object? error;

  bool get isStale => savedAt != null;
}

/// Loads [fetchJson] and saves it under [key]. If the network is the
/// problem (offline, timeout, server down) and a saved copy exists, returns
/// that copy marked stale instead of failing. Any other error (403, 404,
/// validation) is real and rethrown: a cached copy must never hide it.
Future<Snapshot<T>> cachedFetch<T>({
  required CacheStore cache,
  required String key,
  required Future<Object?> Function() fetchJson,
  required T Function(Object? json) parse,
}) async {
  try {
    final json = await fetchJson();
    final data = parse(json);
    await cache.write(key, json);
    return Snapshot(data);
  } on ApiException catch (e) {
    final networkProblem = e.isConnectivity || e.kind == ApiErrorKind.server;
    if (!networkProblem) rethrow;
    final cached = await cache.read(key);
    if (cached == null) rethrow;
    return Snapshot(parse(cached.value), savedAt: cached.savedAt, error: e);
  }
}

/// `List<dynamic>` of JSON maps → typed list.
List<T> parseList<T>(Object? json, T Function(Map<String, dynamic>) fromJson) =>
    (json as List? ?? const []).map((e) => fromJson(e as Map<String, dynamic>)).toList();
