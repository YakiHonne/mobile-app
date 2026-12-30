import 'package:dio/dio.dart';

import '../repositories/api_session.dart';

enum WidgetApiError {
  loggedOut,
  quota,
  busy,
  tooLong,
  offline,
  server;

  static WidgetApiError of(Object error) {
    if (error is! DioException) {
      return server;
    }
    final response = error.response;
    if (ApiSession.isLoggedOut(response)) {
      return loggedOut;
    }
    return switch (response?.statusCode) {
      413 => tooLong,
      429 => _isSharedLimit(response!.headers) ? busy : quota,
      null => switch (error.type) {
          DioExceptionType.connectionError ||
          DioExceptionType.connectionTimeout ||
          DioExceptionType.sendTimeout =>
            offline,
          _ => server,
        },
      _ => server,
    };
  }

  static bool _isSharedLimit(Headers headers) {
    final remaining = int.tryParse(headers.value('ratelimit-remaining') ?? '');
    final reset = int.tryParse(headers.value('ratelimit-reset') ?? '');
    return remaining == 0 && reset != null && reset <= 60;
  }
}
