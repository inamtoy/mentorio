import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A cached API payload and when it was fetched, so screens can open
/// offline and say how old the data is.
class Cached<T> {
  const Cached(this.value, this.savedAt);
  final T value;
  final DateTime savedAt;
}

/// Last-known schedule/homework payloads, keyed per user. Not secret
/// (no tokens), but wiped on logout with everything else — including
/// homework files downloaded to open (HomeworkRepository.download).
abstract class CacheStore {
  Future<void> write(String key, Object? json);
  Future<Cached<dynamic>?> read(String key);
  Future<void> clearAll();
}

class PrefsCacheStore implements CacheStore {
  PrefsCacheStore([SharedPreferencesAsync? prefs]) : _prefs = prefs ?? SharedPreferencesAsync();

  static const _prefix = 'cache.';
  final SharedPreferencesAsync _prefs;

  @override
  Future<void> write(String key, Object? json) =>
      _prefs.setString('$_prefix$key', jsonEncode({'at': DateTime.now().toUtc().toIso8601String(), 'v': json}));

  @override
  Future<Cached<dynamic>?> read(String key) async {
    final raw = await _prefs.getString('$_prefix$key');
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return Cached<dynamic>(map['v'], DateTime.parse(map['at'] as String));
    } on Object {
      await _prefs.remove('$_prefix$key');
      return null;
    }
  }

  @override
  Future<void> clearAll() async {
    final keys = await _prefs.getKeys();
    for (final key in keys.where((k) => k.startsWith(_prefix))) {
      await _prefs.remove(key);
    }
    try {
      final files = Directory('${(await getTemporaryDirectory()).path}/attachments');
      if (await files.exists()) await files.delete(recursive: true);
    } on Object {
      // Best effort: the OS also clears the temp directory under pressure.
    }
  }
}

class MemoryCacheStore implements CacheStore {
  final Map<String, Cached<dynamic>> entries = {};

  @override
  Future<void> write(String key, Object? json) async => entries[key] = Cached<dynamic>(json, DateTime.now());

  @override
  Future<Cached<dynamic>?> read(String key) async => entries[key];

  @override
  Future<void> clearAll() async => entries.clear();
}
