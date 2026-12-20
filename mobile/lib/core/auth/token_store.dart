import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'session.dart';

/// Tokens and the signed-in user live only in the OS keystore
/// (Keychain / Android Keystore-backed storage), never in plain prefs.
/// Values are mirrored in memory so every request doesn't hit the keystore.
abstract class TokenStore {
  Future<AuthTokens?> readTokens();
  Future<SessionUser?> readUser();
  Future<void> save(AuthTokens tokens, {SessionUser? user});
  Future<void> saveUser(SessionUser user);

  /// [current] is null as soon as this is called; the future completes when
  /// the keystore is empty too.
  Future<void> clear();

  /// Synchronous view of the last known tokens (null until [readTokens]).
  AuthTokens? get current;
}

class SecureTokenStore implements TokenStore {
  SecureTokenStore([FlutterSecureStorage? storage])
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(),
            iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device),
          );

  static const _tokensKey = 'auth.tokens';
  static const _userKey = 'auth.user';

  final FlutterSecureStorage _storage;
  AuthTokens? _tokens;

  /// Memory is the truth from the first read, save or clear on. Without
  /// this, a request finishing right after sign-out could read the old
  /// tokens back before the keystore has deleted them.
  bool _loaded = false;

  @override
  AuthTokens? get current => _tokens;

  @override
  Future<AuthTokens?> readTokens() async {
    if (_loaded) return _tokens;
    final raw = await _storage.read(key: _tokensKey);
    if (_loaded) return _tokens; // Saved or cleared meanwhile.
    _loaded = true;
    if (raw == null) return null;
    try {
      _tokens = AuthTokens.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      await _storage.delete(key: _tokensKey);
    }
    return _tokens;
  }

  @override
  Future<SessionUser?> readUser() async {
    final raw = await _storage.read(key: _userKey);
    if (raw == null) return null;
    try {
      return SessionUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      await _storage.delete(key: _userKey);
      return null;
    }
  }

  @override
  Future<void> save(AuthTokens tokens, {SessionUser? user}) async {
    _loaded = true;
    _tokens = tokens;
    await _storage.write(key: _tokensKey, value: jsonEncode(tokens.toJson()));
    if (user != null) await saveUser(user);
  }

  @override
  Future<void> saveUser(SessionUser user) => _storage.write(key: _userKey, value: jsonEncode(user.toJson()));

  @override
  Future<void> clear() async {
    _loaded = true;
    _tokens = null;
    await _storage.delete(key: _tokensKey);
    await _storage.delete(key: _userKey);
  }
}

/// For tests.
class MemoryTokenStore implements TokenStore {
  MemoryTokenStore({AuthTokens? tokens, this.user}) : _tokens = tokens;

  AuthTokens? _tokens;
  SessionUser? user;

  @override
  AuthTokens? get current => _tokens;

  @override
  Future<AuthTokens?> readTokens() async => _tokens;

  @override
  Future<SessionUser?> readUser() async => user;

  @override
  Future<void> save(AuthTokens tokens, {SessionUser? user}) async {
    _tokens = tokens;
    if (user != null) this.user = user;
  }

  @override
  Future<void> saveUser(SessionUser user) async => this.user = user;

  @override
  Future<void> clear() async {
    _tokens = null;
    user = null;
  }
}
