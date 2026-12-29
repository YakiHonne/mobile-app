import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';

import '../utils/utils.dart';

typedef LoginAnswer = Map<String, dynamic>;
typedef LoginMessage = Map<String, dynamic>;

class ApiSession {
  ApiSession({
    required this.account,
    required this.buildMessage,
    required this.sendMessage,
    required this.forgetCookies,
    this.now = DateTime.now,
  });

  static const _messageLifetime = Duration(seconds: 55);
  static const _pause = Duration(minutes: 1);

  final String? Function() account;
  final Future<LoginMessage?> Function() buildMessage;
  final Future<LoginAnswer?> Function(LoginMessage message) sendMessage;
  final Future<void> Function() forgetCookies;
  final DateTime Function() now;

  int _logins = 0;
  int _logouts = 0;
  String? _loggedInAccount;
  String? _loggedOutAccount;
  String? _pausedAccount;
  DateTime? _pausedUntil;
  ({String account, int logouts, Future<LoginAnswer?> answer})? _running;
  Future<void> _lastSend = Future.value();

  int get mark => _logins;

  Future<LoginAnswer?> logIn() {
    final pubkey = account();
    if (pubkey == null) {
      return Future.value();
    }
    _loggedOutAccount = null;
    return _logInOnce(pubkey);
  }

  Future<bool> renew(String? pubkey, {required int since}) async {
    if (pubkey == null || pubkey != account() || pubkey == _loggedOutAccount) {
      return false;
    }
    if (_logins > since && _loggedInAccount == pubkey) {
      return true;
    }
    if (!_isRunningFor(pubkey) && _isPaused(pubkey)) {
      return false;
    }
    return await _logInOnce(pubkey) != null && pubkey == account();
  }

  void pause(String pubkey, [Duration duration = _pause]) {
    _pausedAccount = pubkey;
    _pausedUntil = now().add(duration);
  }

  Future<void> logOut(Future<void> Function() send) async {
    _logouts++;
    _loggedOutAccount = account();
    final done = Completer<void>();
    _lastSend = Future.wait([_lastSend, done.future]);
    try {
      await send();
    } finally {
      await _forget();
      done.complete();
    }
  }

  bool _isPaused(String pubkey) =>
      _pausedAccount == pubkey && (_pausedUntil?.isAfter(now()) ?? false);

  bool _isRunningFor(String pubkey) =>
      _running?.account == pubkey && _running?.logouts == _logouts;

  Future<LoginAnswer?> _logInOnce(String pubkey) {
    if (_isRunningFor(pubkey)) {
      return _running!.answer;
    }
    final answer = _logIn(pubkey, _logouts);
    final running = (account: pubkey, logouts: _logouts, answer: answer);
    _running = running;
    unawaited(
      answer.whenComplete(() {
        if (identical(_running?.answer, running.answer)) {
          _running = null;
        }
      }),
    );
    return answer;
  }

  Future<LoginAnswer?> _logIn(String pubkey, int logouts) async {
    bool isCurrent() => account() == pubkey && _logouts == logouts;

    LoginMessage? message;
    final builtAt = now();
    try {
      message = await buildMessage().timeout(_messageLifetime);
    } catch (e) {
      lg.i('[session] login message failed: ${e.runtimeType}');
    }
    if (message == null) {
      pause(pubkey);
      return null;
    }

    final previous = _lastSend;
    final done = Completer<void>();
    _lastSend = done.future;
    try {
      await previous;
      if (!isCurrent() || now().difference(builtAt) > _messageLifetime) {
        return null;
      }
      final answer = await sendMessage(message);
      if (!isCurrent()) {
        await _forget();
        return null;
      }
      if (answer == null) {
        pause(pubkey);
        return null;
      }
      _logins++;
      _loggedInAccount = pubkey;
      _pausedUntil = null;
      return answer;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      lg.i('[session] login failed: status=$status type=${e.type}');
      if (!isCurrent()) {
        await _forget();
      } else if (status == 429) {
        pause(pubkey, _waitOf(e.response!));
      } else if (status != null) {
        pause(pubkey);
      }
      return null;
    } catch (e) {
      lg.i('[session] login failed: ${e.runtimeType}');
      return null;
    } finally {
      done.complete();
    }
  }

  Future<void> _forget() async {
    try {
      await forgetCookies();
    } catch (e) {
      lg.i('[session] cookies not removed: ${e.runtimeType}');
    }
  }

  static Duration _waitOf(Response<dynamic> response) {
    final seconds = int.tryParse(
      response.headers.value('retry-after') ??
          response.headers.value('ratelimit-reset') ??
          '',
    );
    return seconds == null
        ? _pause
        : Duration(seconds: seconds.clamp(1, 3600));
  }

  static bool isLoggedOut(Response<dynamic>? response) {
    final status = response?.statusCode;
    return status == 401 ||
        (status == 403 && _messageOf(response!.data).contains('logged out'));
  }

  static String _messageOf(dynamic data) {
    var body = data;
    if (body is String) {
      try {
        body = jsonDecode(body);
      } catch (_) {
        return '';
      }
    }
    return body is Map
        ? '${body['message'] ?? body['reason'] ?? body['error'] ?? ''}'
            .toLowerCase()
        : '';
  }
}

class ApiSessionInterceptor extends Interceptor {
  ApiSessionInterceptor(this._dio, this._session);

  static const _accountKey = 'session_account';
  static const _markKey = 'session_mark';
  static const _repeatedKey = 'session_repeated';
  static const _ownPaths = {'/api/v1/login', '/api/v1/logout'};

  final Dio _dio;
  final ApiSession _session;

  static final _api = Uri.parse(apiBaseUrl);

  static bool _isCovered(Uri uri) =>
      uri.scheme == _api.scheme &&
      uri.host == _api.host &&
      uri.port == _api.port &&
      !_ownPaths.contains(uri.path);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (_isCovered(options.uri)) {
      options.extra
        ..putIfAbsent(_accountKey, _session.account)
        ..putIfAbsent(_markKey, () => _session.mark);
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final pubkey = options.extra[_accountKey] as String?;
    final mark = options.extra[_markKey] as int?;
    if (pubkey == null ||
        mark == null ||
        !ApiSession.isLoggedOut(err.response)) {
      handler.next(err);
      return;
    }
    if (options.extra[_repeatedKey] == true) {
      _session.pause(pubkey);
      handler.next(err);
      return;
    }
    if (options.data is Stream || options.data is FormData) {
      handler.next(err);
      return;
    }

    final isRenewed = await _session.renew(pubkey, since: mark);
    if (!isRenewed || (options.cancelToken?.isCancelled ?? false)) {
      handler.next(err);
      return;
    }

    final body = err.response?.data;
    if (body is ResponseBody) {
      unawaited(body.stream.listen(null, onError: (_) {}).cancel());
    }
    options.extra[_repeatedKey] = true;
    options.headers.remove(HttpHeaders.cookieHeader);
    try {
      handler.resolve(await _dio.fetch<dynamic>(options));
    } on DioException catch (e) {
      handler.reject(e);
    }
  }
}
