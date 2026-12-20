import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/data/auth_repository.dart';
import '../api/api_client.dart';
import '../api/api_exception.dart';
import '../cache/cache_store.dart';
import 'session.dart';
import 'token_store.dart';

sealed class AuthState {
  const AuthState();
}

/// Reading the keystore at start-up.
class AuthRestoring extends AuthState {
  const AuthRestoring();
}

class SignedOut extends AuthState {
  const SignedOut({this.sessionExpired = false});

  /// The server refused the refresh token — say so on the login screen.
  final bool sessionExpired;
}

class SignedIn extends AuthState {
  const SignedIn(this.user);
  final SessionUser user;
}

/// Admin, parent, super-admin: the session is already closed on the
/// server; the app only explains where to go instead.
class UnsupportedRole extends AuthState {
  const UnsupportedRole(this.roleSlug);
  final String? roleSlug;
}

final tokenStoreProvider = Provider<TokenStore>((ref) => SecureTokenStore());
final cacheStoreProvider = Provider<CacheStore>((ref) => PrefsCacheStore());

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    tokens: ref.watch(tokenStoreProvider),
    onSessionExpired: () => ref.read(authControllerProvider.notifier).sessionExpired(),
  );
});

final authRepositoryProvider = Provider<AuthRepository>((ref) => AuthRepository(ref.watch(apiClientProvider)));

final authControllerProvider = NotifierProvider<AuthController, AuthState>(AuthController.new);

/// The signed-in user, or null. Data providers watch this so they rebuild
/// (and drop the previous user's data) on sign-in and sign-out.
final currentUserProvider = Provider<SessionUser?>((ref) {
  final state = ref.watch(authControllerProvider);
  return state is SignedIn ? state.user : null;
});

class AuthController extends Notifier<AuthState> {
  /// The password typed at sign-in, kept in memory only while the account
  /// must replace an admin-chosen password, so that screen needn't ask for
  /// it again. Never persisted.
  String? _pendingCurrentPassword;

  String? get pendingCurrentPassword => _pendingCurrentPassword;

  TokenStore get _tokens => ref.read(tokenStoreProvider);
  AuthRepository get _repo => ref.read(authRepositoryProvider);

  /// Completes once the stored session has been read; never fails.
  late Future<void> restored;

  @override
  AuthState build() {
    restored = _restore();
    return const AuthRestoring();
  }

  Future<void> _restore() async {
    try {
      final tokens = await _tokens.readTokens();
      final user = await _tokens.readUser();
      if (tokens == null || user == null) {
        await _tokens.clear();
        state = const SignedOut();
      } else if (user.role == AppRole.other) {
        await _clearLocal();
        state = const SignedOut();
      } else {
        // Offline-friendly: trust the stored session; the first request
        // refreshes or signs out if the server disagrees.
        state = SignedIn(user);
      }
    } on Object catch (e, st) {
      debugPrint('Session restore failed: $e\n$st');
      await _clearLocal();
      state = const SignedOut();
    }
  }

  /// Throws [ApiException] for the login screen to explain.
  Future<void> login(String loginId, String password) async {
    final result = await _repo.login(loginId, password);
    if (result.user.role == AppRole.other) {
      // Close the session we just opened: this app won't use it.
      await _endServerSession(result.tokens);
      state = UnsupportedRole(result.user.roleSlug);
      return;
    }
    // A sign-out just before may still be deleting the old tokens.
    await _clearing;
    await _tokens.save(result.tokens, user: result.user);
    _pendingCurrentPassword = result.user.mustChangePassword ? password : null;
    state = SignedIn(result.user);
  }

  /// Signs out at once: the tokens leave memory and [state] changes (which
  /// resets the data providers and makes the router show the login screen)
  /// before this returns. The server is told in the background. The future
  /// only tells when the phone's storage is clean.
  Future<void> logout() {
    if (state is! SignedIn) return Future.value();
    final tokens = _tokens.current;
    final cleared = _clearLocal();
    state = const SignedOut();
    if (tokens != null) unawaited(_endServerSession(tokens));
    return cleared;
  }

  /// Best effort: if it fails, the session dies at refresh-token expiry or
  /// from the Active Sessions list on the web.
  Future<void> _endServerSession(AuthTokens tokens) async {
    try {
      await _repo.logout(tokens);
    } on Object catch (e) {
      debugPrint('Server logout failed: $e');
    }
  }

  void sessionExpired() {
    if (state is SignedOut) return;
    unawaited(_clearLocal());
    state = const SignedOut(sessionExpired: true);
  }

  Future<void> changePassword({required String currentPassword, required String newPassword}) async {
    final current = state;
    if (current is! SignedIn) return;
    await _repo.changePassword(userId: current.user.id, currentPassword: currentPassword, newPassword: newPassword);
    final updated = current.user.copyWith(mustChangePassword: false);
    await _tokens.saveUser(updated);
    _pendingCurrentPassword = null;
    state = SignedIn(updated);
  }

  /// From the unsupported-role screen back to the login form.
  void backToLogin() => state = const SignedOut();

  Future<void>? _clearing;

  /// Memory is cleared before this returns, storage when it completes.
  Future<void> _clearLocal() {
    _pendingCurrentPassword = null;
    Future<void> logged(Future<void> work) =>
        work.catchError((Object e) => debugPrint('Clearing local data failed: $e'));
    return _clearing = Future.wait([logged(_tokens.clear()), logged(ref.read(cacheStoreProvider).clearAll())]);
  }
}
