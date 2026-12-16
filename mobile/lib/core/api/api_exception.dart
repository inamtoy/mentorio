import 'package:dio/dio.dart';

/// What went wrong, in terms the UI can act on. Screens map a kind to a
/// localized message; [ApiException.serverMessage] is the backend's own
/// (English) explanation, shown only where no better text exists.
enum ApiErrorKind {
  /// No connection, DNS failure, connection refused.
  offline,
  timeout,
  unauthorized,
  forbidden,
  notFound,
  validation,

  /// The account still has an admin-chosen password.
  passwordChangeRequired,
  rateLimited,
  server,
  unknown,
}

class ApiException implements Exception {
  const ApiException(
    this.kind, {
    this.serverMessage = '',
    this.statusCode,
    this.fieldErrors = const {},
  });

  final ApiErrorKind kind;
  final String serverMessage;
  final int? statusCode;

  /// `{"field": ["message", ...]}` from a 400 envelope.
  final Map<String, List<String>> fieldErrors;

  bool get isConnectivity => kind == ApiErrorKind.offline || kind == ApiErrorKind.timeout;

  String? firstFieldError(String field) {
    final messages = fieldErrors[field];
    return (messages == null || messages.isEmpty) ? null : messages.first;
  }

  /// Turns any Dio failure into an [ApiException], reading the backend's
  /// `{success, message, data}` error envelope when there is one.
  factory ApiException.fromDio(DioException error) {
    if (error.error is ApiException) return error.error! as ApiException;
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiException(ApiErrorKind.timeout);
      case DioExceptionType.connectionError:
        return const ApiException(ApiErrorKind.offline);
      case DioExceptionType.badCertificate:
      case DioExceptionType.cancel:
      case DioExceptionType.unknown:
        if (error.response == null) return const ApiException(ApiErrorKind.offline);
      case DioExceptionType.badResponse:
        break;
    }
    final response = error.response;
    final status = response?.statusCode;
    final body = response?.data;
    var message = '';
    final fields = <String, List<String>>{};
    if (body is Map) {
      message = (body['message'] as String?) ?? '';
      final data = body['data'];
      if (data is Map) {
        data.forEach((key, value) {
          if (value is List) {
            fields['$key'] = value.map((v) => '$v').toList();
          } else if (value is String) {
            fields['$key'] = [value];
          }
        });
      }
    }
    final codes = fields['code'] ?? const [];
    final ApiErrorKind kind;
    if (status == 403 && codes.contains('password_change_required')) {
      kind = ApiErrorKind.passwordChangeRequired;
    } else {
      kind = switch (status) {
        400 => ApiErrorKind.validation,
        401 => ApiErrorKind.unauthorized,
        403 => ApiErrorKind.forbidden,
        404 => ApiErrorKind.notFound,
        429 => ApiErrorKind.rateLimited,
        final int s when s >= 500 => ApiErrorKind.server,
        _ => ApiErrorKind.unknown,
      };
    }
    return ApiException(kind, serverMessage: message, statusCode: status, fieldErrors: fields);
  }

  @override
  String toString() => 'ApiException($kind, $statusCode, $serverMessage)';
}
