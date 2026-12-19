import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

typedef FakeHandler = FakeResponse Function(RequestOptions request);

class FakeResponse {
  const FakeResponse(this.status, this.body);
  final int status;
  final Object? body;
}

/// Answers Dio requests from [handlers] keyed by "METHOD path" (path
/// relative to the base URL), and records every request it saw.
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.handlers);

  final Map<String, FakeHandler> handlers;
  final List<RequestOptions> requests = [];

  /// How long the server takes to answer, per "METHOD path".
  final Map<String, Duration> delays = {};

  int count(String key) => requests.where((r) => '${r.method} ${r.path}' == key).length;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final key = '${options.method} ${options.path}';
    final handler = handlers[key];
    if (delays[key] case final delay?) await Future<void>.delayed(delay);
    if (handler == null) {
      return ResponseBody.fromString(
        jsonEncode({'success': false, 'message': 'No fake for $key', 'data': null}),
        404,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    final response = handler(options);
    return ResponseBody.fromString(
      jsonEncode(response.body),
      response.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> envelope(Object? data, {bool success = true, String message = ''}) => {
  'success': success,
  'message': message,
  'data': data,
};

Map<String, dynamic> userJson({String role = 'student', bool mustChange = false}) => {
  'id': 'u-1',
  'login_id': '901234567',
  'full_name': 'Ali Valiyev',
  'organization_id': 'org-1',
  'status': 'active',
  'role': role,
  'language': 'ru',
  'must_change_password': mustChange,
  'student_profile_id': role == 'student' ? 'sp-1' : null,
  'teacher_profile_id': role == 'teacher' ? 'tp-1' : null,
};

Map<String, dynamic> tokensJson(String suffix) => {
  'access': 'access-$suffix',
  'refresh': 'refresh-$suffix',
  'access_expires_in': 900,
};
