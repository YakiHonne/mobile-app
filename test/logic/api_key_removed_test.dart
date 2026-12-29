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
import 'package:yakihonne/utils/constants.dart';

const _pathChannel = MethodChannel('plugins.flutter.io/path_provider');
const _sessionCookie = 'session=test-session';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final user = Keychain.generate();
  final checker = Keychain.generate();
  final streamUrl =
      'https://api.yakihonne.com/api/lightning/payment-stream/${user.public}';

  late Directory tempDir;
  late _FakeAdapter adapter;

  Future<void> start({String extraEnv = ''}) async {
    dotenv.testLoad(
      fileInput: 'YAKIHONNE_CHECKER_PUBKEY=${checker.public}\n$extraEnv',
    );
    adapter = _FakeAdapter();
    (await HttpFunctionsRepository.getDio()).httpClientAdapter = adapter;
  }

  Stream<Map<String, dynamic>> listen() =>
      HttpFunctionsRepository.subscriptionLightningPaymentStream(user.public);

  void expectNoKey(RequestOptions request) {
    expect(
      request.headers.keys.map((k) => k.toLowerCase()),
      isNot(contains('yakihonne-api-key')),
    );
    expect(request.uri.queryParameters, isNot(contains('api_key')));
    expect(request.headers.values.join(), isNot(contains('old-key')));
    expect(request.uri.toString(), isNot(contains('old-key')));
  }

  setUp(() {
    HttpFunctionsRepository.dispose();
    tempDir = Directory.systemTemp.createTempSync('api_key_removed_test');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathChannel, (_) async => tempDir.path);
    currentSigner = Bip340EventSigner(user.private, user.public);
  });

  tearDown(() {
    HttpFunctionsRepository.dispose();
    currentSigner = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathChannel, null);
    tempDir.deleteSync(recursive: true);
  });

  for (final (name, env) in [
    ('the key is missing', ''),
    ('an old key is still in the env', 'API_KEY=old-key'),
  ]) {
    test('login, calls and payment stream work without a key when $name',
        () async {
      await start(extraEnv: env);
      adapter.respond = (request) => switch (request.uri.path) {
            '/api/v1/login' => _json(200, {
                'is_new': false,
              }, cookie: '$_sessionCookie; Path=/; HttpOnly'),
            '/api/v1/dvm-query' => _json(200, []),
            '/api/v1/subscription-status' => _json(200, {}),
            _ => _events(['data: {"status":"paid","next_subscription":1}\n\n']),
          };

      expect(await HttpFunctionsRepository.loginToAppSystem(), isNotNull);
      await HttpFunctionsRepository.getDvmSmartWidgets('weather');
      await HttpFunctionsRepository.get('${apiUrl}subscription-status');
      final events = await listen().toList();

      expect(events, [
        {'status': 'paid', 'next_subscription': 1},
      ]);
      expect(adapter.requests, hasLength(4));
      adapter.requests.forEach(expectNoKey);
      expect(adapter.requests[2].headers['cookie'], _sessionCookie);
      expect(adapter.requests[3].headers['cookie'], _sessionCookie);
      expect(adapter.requests[3].uri.toString(), streamUrl);
    });
  }

  test('the payment stream may stay silent longer than other calls', () async {
    await start();
    adapter.respond = (_) => _events(const []);

    await listen().toList();

    expect(
      adapter.requests.single.receiveTimeout,
      const Duration(minutes: 1),
    );
    expect(
      (await HttpFunctionsRepository.getDio()).options.receiveTimeout,
      const Duration(seconds: 15),
    );
  });

  test('reads events around keep-alives, cut lines and bad data', () async {
    await start();
    adapter.respond = (_) => _events([
          'data: {"status":"waiting"}\n\n:\n\n',
          'data: {broken\n\ndata:\n\ndata: [1]\n\n',
          'data: {"stat',
          'us":"paid"}\r\n\r\n',
        ]);

    expect(await listen().toList(), [
      {'status': 'waiting'},
      {'status': 'paid'},
    ]);
  });

  for (final status in [401, 403, 404, 429, 500, 503]) {
    test('a $status answer ends the stream once, without a payment', () async {
      await start();
      adapter.respond = (_) => _json(status, {'message': 'refused'});

      expect(await listen().toList(), isEmpty);
      expect(
        adapter.requests.map((r) => r.uri.path),
        [
          '/api/lightning/payment-stream/${user.public}',
          if (status == 401) '/api/v1/login',
        ],
      );
    });
  }

  test('no network ends the stream without a payment', () async {
    await start();
    adapter.respond = (_) => throw const SocketException('offline');

    expect(await listen().toList(), isEmpty);
  });

  test('a connection lost while waiting ends without a payment', () async {
    await start();
    final body = StreamController<Uint8List>();
    adapter.respond = (_) => ResponseBody(body.stream, 200);

    final events = listen().toList();
    body
      ..add(utf8.encode('data: {"status":"waiting"}\n\n'))
      ..addError(const SocketException('lost'));
    unawaited(body.close());

    expect(await events, [
      {'status': 'waiting'},
    ]);
  });

  test('closing the sheet closes the connection right away', () async {
    await start();
    final cancelled = Completer<void>();
    final body = StreamController<Uint8List>(onCancel: cancelled.complete);
    adapter.respond = (_) => ResponseBody(body.stream, 200);
    final waiting = Completer<void>();

    final sub = listen().listen((_) => waiting.complete());
    body.add(utf8.encode('data: {"status":"waiting"}\n\n'));
    await waiting.future;
    unawaited(sub.cancel());

    await cancelled.future.timeout(const Duration(seconds: 2));
  });

  test('a failed login sends no key and gives no session', () async {
    await start(extraEnv: 'API_KEY=old-key');
    adapter.respond = (_) => _json(401, {'message': 'expired'});

    expect(await HttpFunctionsRepository.loginToAppSystem(), isNull);
    expect(adapter.requests, hasLength(1));
    adapter.requests.forEach(expectNoKey);
    expect(apiUrl, startsWith(apiBaseUrl));
  });
}

ResponseBody _json(int status, Object body, {String? cookie}) =>
    ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
        if (cookie != null) 'set-cookie': [cookie],
      },
    );

ResponseBody _events(List<String> chunks) => ResponseBody(
      Stream.fromIterable(chunks.map(utf8.encode)),
      200,
      headers: {
        Headers.contentTypeHeader: ['text/event-stream'],
      },
    );

class _FakeAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  late ResponseBody Function(RequestOptions request) respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}
