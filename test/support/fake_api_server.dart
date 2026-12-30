import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:yakihonne/globals.dart';
import 'package:yakihonne/repositories/http_functions_repository.dart';

const _pathChannel = MethodChannel('plugins.flutter.io/path_provider');
const loginPath = '/api/v1/login';

typedef FakeAnswer = ({int status, String body, Map<String, String> headers});

FakeAnswer answerOf(
  int status,
  Object? body, {
  Map<String, String> headers = const {},
}) =>
    (status: status, body: jsonEncode(body), headers: headers);

class FakeApiServer implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  FutureOr<FakeAnswer> Function(RequestOptions request)? respond;
  DioExceptionType? failure;
  int loginStatus = 200;
  bool acceptsLogin = true;
  final openPaths = <String>{};

  int _sessions = 0;
  String? _valid;

  List<String> get urls => [for (final r in requests) r.uri.toString()];
  List<String> get paths => [for (final r in requests) r.uri.path];
  int get logins => paths.where((p) => p == loginPath).length;

  void expire() => _valid = null;

  static Future<FakeApiServer> start(Keychain user, Keychain checker) async {
    HttpFunctionsRepository.dispose();
    final folder = Directory.systemTemp.createTempSync('fake_api_server');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_pathChannel, (_) async => folder.path);
    dotenv.testLoad(fileInput: 'YAKIHONNE_CHECKER_PUBKEY=${checker.public}');
    currentSigner = Bip340EventSigner(user.private, user.public);
    addTearDown(() {
      HttpFunctionsRepository.dispose();
      currentSigner = null;
      messenger.setMockMethodCallHandler(_pathChannel, null);
      folder.deleteSync(recursive: true);
    });
    final server = FakeApiServer();
    (await HttpFunctionsRepository.getDio()).httpClientAdapter = server;
    return server;
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (options.uri.path == loginPath) {
      if (loginStatus != 200) {
        return _body(answerOf(loginStatus, {'message': 'no'}));
      }
      final cookie = 'connect.sid=s${++_sessions}';
      _valid = acceptsLogin ? cookie : null;
      return _body(
        answerOf(
          200,
          {'is_new': false},
          headers: {'set-cookie': '$cookie; Path=/; HttpOnly'},
        ),
      );
    }
    if (failure != null) {
      throw DioException(requestOptions: options, type: failure!);
    }
    if (!openPaths.contains(options.uri.path) &&
        (_valid == null || options.headers['cookie'] != _valid)) {
      return _body(answerOf(401, {'message': 'The user is logged out'}));
    }
    return _body(await respond!(options));
  }

  static ResponseBody _body(FakeAnswer answer) => ResponseBody.fromString(
        answer.body,
        answer.status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
          for (final MapEntry(:key, :value) in answer.headers.entries)
            key: [value],
        },
      );

  @override
  void close({bool force = false}) {}
}
