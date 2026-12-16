import '../../../core/api/api_client.dart';
import '../../../core/auth/session.dart';

class LoginResult {
  const LoginResult(this.user, this.tokens);
  final SessionUser user;
  final AuthTokens tokens;
}

class PasswordResetTicket {
  const PasswordResetTicket({required this.token, required this.botUrl, required this.expiresInSeconds});
  final String token;
  final String botUrl;
  final int expiresInSeconds;
}

/// Calls to `auth/*` and the self-service password change.
class AuthRepository {
  AuthRepository(this._api);
  final ApiClient _api;

  Future<LoginResult> login(String loginId, String password) async {
    final data = await _api.post(
      'auth/mobile/login/',
      body: {'login_id': loginId.trim(), 'password': password},
      skipAuth: true,
    ) as Map<String, dynamic>;
    return LoginResult(
      SessionUser.fromJson(data['user'] as Map<String, dynamic>),
      AuthTokens.fromJson(data['tokens'] as Map<String, dynamic>),
    );
  }

  /// Ends the server session and revokes [refreshToken]. Callers sign out
  /// locally whatever happens here.
  Future<void> logout(String? refreshToken) async {
    await _api.post('auth/logout/', body: {'refresh': ?refreshToken});
  }

  Future<PasswordResetTicket> startPasswordReset(String loginId) async {
    final data = await _api.post(
      'auth/password-reset/start/',
      body: {'login_id': loginId.trim()},
      skipAuth: true,
    ) as Map<String, dynamic>;
    return PasswordResetTicket(
      token: data['token'] as String,
      botUrl: data['bot_url'] as String,
      expiresInSeconds: data['expires_in_seconds'] as int? ?? 300,
    );
  }

  Future<void> confirmPasswordReset({required String token, required String code, required String newPassword}) =>
      _api.post(
        'auth/password-reset/confirm/',
        body: {'token': token, 'code': code.trim(), 'new_password': newPassword},
        skipAuth: true,
      );

  /// The backend requires the current password for every self-service
  /// change and signs out every other device afterwards.
  Future<void> changePassword({
    required String userId,
    required String currentPassword,
    required String newPassword,
  }) =>
      _api.patch('users/$userId/', body: {'password': newPassword, 'current_password': currentPassword});
}
