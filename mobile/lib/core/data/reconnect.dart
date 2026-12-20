import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_exception.dart';
import '../auth/auth_controller.dart';
import 'cached_fetch.dart';

/// [cachedFetch] for a provider. A saved copy is shown only until the server
/// answers again: then the provider reloads by itself (see [Reconnector]).
Future<Snapshot<T>> cachedQuery<T>(
  Ref ref, {
  required String key,
  required Future<Object?> Function() fetchJson,
  required T Function(Object? json) parse,
}) async {
  final snapshot = await cachedFetch(cache: ref.read(cacheStoreProvider), key: key, fetchJson: fetchJson, parse: parse);
  if (snapshot.isStale && ref.mounted) ref.read(reconnectorProvider).reloadWhenBack(ref);
  return snapshot;
}

final reconnectorProvider = Provider<Reconnector>((ref) {
  final reconnector = Reconnector(
    probe: () async {
      try {
        // Public and tiny. Any answer below 500 means the server is back.
        await ref.read(apiClientProvider).get('settings/platform/branding/');
        return true;
      } on ApiException catch (e) {
        return !e.isConnectivity && e.kind != ApiErrorKind.server;
      }
    },
  );
  ref.onDispose(reconnector.dispose);
  return reconnector;
});

/// While some provider shows a saved copy, asks the server now and then
/// whether it is back, and reloads exactly those providers when it is.
///
/// It asks the server instead of watching the phone's network state: being
/// on Wi-Fi does not mean the server can be reached. The pauses grow and
/// are randomised, so that phones do not all return at once after an
/// outage, and nothing runs while the app is in the background.
class Reconnector {
  Reconnector({required this.probe, Random? random}) : _random = random ?? Random();

  final Future<bool> Function() probe;
  final Random _random;

  static const firstPause = Duration(seconds: 4);
  static const longestPause = Duration(seconds: 60);

  /// An outage this long after the last one starts again at [firstPause].
  static const _calm = Duration(minutes: 2);

  final Set<Ref> _waiting = {};
  AppLifecycleListener? _lifecycle;
  Timer? _timer;
  DateTime? _lastStale;
  int _attempt = 0;
  bool _probing = false;
  bool _paused = false;
  bool _disposed = false;

  void reloadWhenBack(Ref ref) {
    final now = DateTime.now();
    if (_lastStale == null || now.difference(_lastStale!) > _calm) _attempt = 0;
    _lastStale = now;
    _lifecycle ??= AppLifecycleListener(onHide: _pause, onShow: _resume);
    _waiting.add(ref);
    // Runs before a reload too (pull to refresh, sign-out).
    ref.onDispose(() {
      _waiting.remove(ref);
      if (_waiting.isEmpty) _stopTimer();
    });
    _schedule();
  }

  void _schedule() {
    if (_disposed || _paused || _probing || _timer != null || _waiting.isEmpty) return;
    final doubled = firstPause * pow(2, min(_attempt, 10)).toInt();
    final pause = doubled > longestPause ? longestPause : doubled;
    _timer = Timer(pause * (0.75 + _random.nextDouble() * 0.5), _check);
  }

  Future<void> _check() async {
    _stopTimer();
    if (_probing || _waiting.isEmpty) return;
    _probing = true;
    _attempt++;
    var back = false;
    try {
      back = await probe();
    } finally {
      _probing = false;
    }
    if (_disposed) return;
    if (back) {
      final refs = _waiting.toList();
      _waiting.clear();
      for (final ref in refs) {
        if (ref.mounted) ref.invalidateSelf();
      }
    }
    _schedule();
  }

  void _pause() {
    _paused = true;
    _stopTimer();
  }

  /// The user is looking again: ask at once.
  void _resume() {
    _paused = false;
    _attempt = 0;
    if (_waiting.isNotEmpty) unawaited(_check());
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  void dispose() {
    _disposed = true;
    _stopTimer();
    _lifecycle?.dispose();
    _waiting.clear();
  }
}
