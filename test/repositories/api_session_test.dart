import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:yakihonne/globals.dart';
import 'package:yakihonne/logic/checkout_cubit/checkout_cubit.dart';
import 'package:yakihonne/logic/subscription_cubit/subscription_cubit.dart';
import 'package:yakihonne/models/app_models/pricing_plan_model.dart';
import 'package:yakihonne/repositories/api_session.dart';
import 'package:yakihonne/repositories/http_functions_repository.dart';
import 'package:yakihonne/utils/constants.dart';

const _pathChannel = MethodChannel('plugins.flutter.io/path_provider');
const _login = '/api/v1/login';
const _note = (id: 'n', pubkey: 'a');

const PricingPlan _plan = (
  id: 'fixture',
  plan: 'basic',
  priceId: '',
  productId: '',
  iapProductId: '',
  yakiproIapProductId: '',
  paymentProvider: 'stripe',
  name: 'Basic',
  price: r'$9',
  satsRaw: 100,
  sats: '100',
  period: '/month',
  desc: '',
  highlighted: false,
  features: <({String text, bool dim})>[],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final user = Keychain.generate();
  final other = Keychain.generate();
  final checker = Keychain.generate();

  EventSigner signerOf(Keychain keys) =>
      Bip340EventSigner(keys.private, keys.public);

  late Directory tempDir;
  late _Server server;

  setUp(() async {
    HttpFunctionsRepository.dispose();
    tempDir = Directory.systemTemp.createTempSync('api_session_test');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathChannel, (_) async => tempDir.path);
    dotenv.testLoad(fileInput: 'YAKIHONNE_CHECKER_PUBKEY=${checker.public}');
    currentSigner = signerOf(user);
    server = _Server();
    (await HttpFunctionsRepository.getDio()).httpClientAdapter = server;
  });

  tearDown(() {
    HttpFunctionsRepository.dispose();
    currentSigner = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathChannel, null);
    tempDir.deleteSync(recursive: true);
  });

  Future<int?> statusOf(Future<dynamic> Function() call) async {
    try {
      await call();
      return 200;
    } on DioException catch (e) {
      return e.response?.statusCode;
    }
  }

  group('an expired login', () {
    test('logs in once and repeats the call with the new cookie only',
        () async {
      await HttpFunctionsRepository.loginToAppSystem();
      server.expire();

      expect(await HttpFunctionsRepository.get('${apiUrl}usage'), isNotNull);
      expect(server.paths, [
        _login,
        '/api/v1/usage',
        _login,
        '/api/v1/usage',
      ]);
      expect(server.requests.last.cookie, 'connect.sid=s2');
    });

    test('sends the same body again', () async {
      expect(
        await HttpFunctionsRepository.creatorGetSubscriptionLink(
          creatorPubkey: 'creator',
          subscriberPubkey: user.public,
          priceId: 'p1',
        ),
        'https://pay.example/link',
      );
      final calls = server.requests
          .where((r) => r.path == '/api/v1/subscribe')
          .toList();
      expect(calls, hasLength(2));
      expect(calls.last.body, calls.first.body);
      expect(calls.last.method, 'POST');
    });

    test('each login has a message of its own', () async {
      await HttpFunctionsRepository.get('${apiUrl}usage');
      server.expire();
      await HttpFunctionsRepository.get('${apiUrl}usage');

      final messages = server.logins.map((r) => (r.body! as Map)['password']);
      expect(messages.toSet(), hasLength(2));
      for (final message in messages) {
        final opened = await signerOf(checker)
            .decrypt44(message as String, user.public);
        final content = jsonDecode(opened!) as Map<String, dynamic>;
        expect(content['pubkey'], user.public);
        expect(
          DateTime.now().millisecondsSinceEpoch ~/ 1000 -
              (content['sent_at'] as int),
          inInclusiveRange(0, 5),
        );
      }
    });

    test('a 403 "logged out" counts too, another 403 does not', () async {
      server.answers['/api/v1/usage'] = [
        (403, {'message': 'The user is logged out'}),
        (200, {'ok': true}),
      ];
      expect(await HttpFunctionsRepository.get('${apiUrl}usage'), isNotNull);
      expect(server.logins, hasLength(1));

      server.answers['/api/v1/wallet'] = [
        (403, {'reason': 'upgrade_required'}),
      ];
      final wallet = await HttpFunctionsRepository.createLightningWallet('m');
      expect(wallet.nwc, isNull);
      expect(server.logins, hasLength(1));
    });

    test('a second 401 stops there, and the next call does not log in',
        () async {
      server.answers['/api/v1/usage'] = [
        (401, {'message': 'no'}),
      ];
      expect(await HttpFunctionsRepository.get('${apiUrl}usage'), isNull);
      expect(server.paths, ['/api/v1/usage', _login, '/api/v1/usage']);

      expect(await HttpFunctionsRepository.get('${apiUrl}usage'), isNull);
      expect(server.logins, hasLength(1));
      expect(server.paths, hasLength(4));
    });

    test('the wallet is made after the login', () async {
      final wallet =
          await HttpFunctionsRepository.createLightningWallet('maya');
      expect(wallet.nwc, 'nostr+walletconnect://made');
      expect(server.logins, hasLength(1));
    });

    test('both payment streams open after the login', () async {
      final events =
          await HttpFunctionsRepository.subscriptionLightningPaymentStream(
        user.public,
      ).toList();
      expect(events.single['status'], 'paid');
      expect(server.logins, hasLength(1));

      server.expire();
      expect(
        await HttpFunctionsRepository.waitForPaidNotePayment('note'),
        isTrue,
      );
      expect(server.logins, hasLength(2));
    });
  });

  group('several calls together', () {
    test('share one login', () async {
      server.loginGate = Completer();
      final calls = [
        for (var i = 0; i < 5; i++)
          HttpFunctionsRepository.get('${apiUrl}usage'),
      ];
      final button = HttpFunctionsRepository.loginToAppSystem();
      await server.waitFor(_login);
      server.loginGate!.complete();

      expect(await Future.wait(calls), everyElement(isNotNull));
      expect(await button, isNotNull);
      expect(server.logins, hasLength(1));
      expect(server.paths, hasLength(11));
    });

    test('a refusal that arrives after the login only repeats', () async {
      final late = Completer<void>();
      server.holds['/api/v1/online'] = late;
      final slow = HttpFunctionsRepository.get('${apiUrl}online');
      await server.waitFor('/api/v1/online');
      await HttpFunctionsRepository.get('${apiUrl}usage');
      late.complete();

      expect(await slow, isNotNull);
      expect(server.logins, hasLength(1));
    });

    test('the first calls of the app share one connection', () async {
      HttpFunctionsRepository.dispose();
      final dios = await Future.wait([
        HttpFunctionsRepository.getDio(),
        HttpFunctionsRepository.getDio(),
      ]);
      expect(identical(dios.first, dios.last), isTrue);
    });
  });

  group('no login for', () {
    test('a guest or a view-only account', () async {
      for (final signer in [null, Bip340EventSigner(null, user.public)]) {
        currentSigner = signer;
        expect(await HttpFunctionsRepository.get('${apiUrl}usage'), isNull);
        expect(await HttpFunctionsRepository.loginToAppSystem(), isNull);
        expect(await HttpFunctionsRepository.getWorkshop('w'), isNotNull);
      }
      expect(server.logins, isEmpty);
    });

    test('another host', () async {
      for (final url in [
        'https://yakihonne.com/api/v1/dvm-query',
        'https://api.yakihonne.com.evil.example/api/v1/usage',
        'http://api.yakihonne.com/api/v1/usage',
        'https://api.yakihonne.com:8443/api/v1/usage',
      ]) {
        server.elsewhere = 401;
        expect(await HttpFunctionsRepository.get(url), isNull);
      }
      expect(server.requests, hasLength(4));
    });

    test('the login itself or the logout', () async {
      server.loginStatus = 401;
      expect(await HttpFunctionsRepository.loginToAppSystem(), isNull);
      expect(server.paths, [_login]);

      server.answers['/api/v1/logout'] = [
        (401, {'message': 'The user is logged out'}),
      ];
      await HttpFunctionsRepository.logoutAppSystem();
      expect(server.paths, [_login, '/api/v1/logout']);
    });

    test('a new account that is still signing up', () async {
      currentSigner = signerOf(other);
      final dio = Dio()..httpClientAdapter = server;
      server.answers['/api/v1/wallet'] = [
        (401, {'message': 'The user is logged out'}),
      ];
      final wallet = await HttpFunctionsRepository.createLightningWallet(
        'maya',
        signupSigner: signerOf(user),
        dioOverride: dio,
      );
      expect(wallet.nwc, isNull);
      expect(server.paths, [_login, '/api/v1/wallet']);
      expect((server.logins.single.body! as Map)['pubkey'], user.public);
    });
  });

  group('never repeats a payment or a redeem after', () {
    for (final status in [408, 429, 500, 502, 503]) {
      test('a $status', () async {
        for (final path in ['points/codes/redeem', 'points/publish-paid-note']) {
          server.answers['/api/v1/$path'] = [
            (status, {'message': 'busy'}),
          ];
        }
        expect(
          await statusOf(
            () => HttpFunctionsRepository.redeemPointsCode(
              code: 'c',
              lightningAddress: 'a@b.c',
            ),
          ),
          status,
        );
        expect(
          await statusOf(
            () => HttpFunctionsRepository.publishPaidNoteWithPoints('n'),
          ),
          status,
        );
        expect(server.requests, hasLength(2));
      });
    }

    for (final type in [
      DioExceptionType.connectionTimeout,
      DioExceptionType.receiveTimeout,
      DioExceptionType.connectionError,
    ]) {
      test('a ${type.name}', () async {
        server.failures['/api/v1/points/codes/redeem'] = [type];
        expect(
          await statusOf(
            () => HttpFunctionsRepository.redeemPointsCode(
              code: 'c',
              lightningAddress: 'a@b.c',
            ),
          ),
          isNull,
        );
        expect(server.requests, hasLength(1));
      });
    }

    test('a timeout of the repeated call', () async {
      server.answers['/api/v1/points/codes/redeem'] = [
        (401, {'message': 'The user is logged out'}),
      ];
      server.onLogin = () => server.failures['/api/v1/points/codes/redeem'] = [
            DioExceptionType.receiveTimeout,
          ];
      expect(
        await statusOf(
          () => HttpFunctionsRepository.redeemPointsCode(
            code: 'c',
            lightningAddress: 'a@b.c',
          ),
        ),
        isNull,
      );
      expect(server.paths, [
        '/api/v1/points/codes/redeem',
        _login,
        '/api/v1/points/codes/redeem',
      ]);
    });
  });

  group('a login that fails', () {
    test('too many requests: waits before the next one', () async {
      server.loginStatus = 429;
      for (var i = 0; i < 3; i++) {
        expect(await HttpFunctionsRepository.get('${apiUrl}usage'), isNull);
      }
      expect(server.logins, hasLength(1));
      expect(server.requests, hasLength(4));
    });

    test('refused: the calls stay refused and nothing loops', () async {
      server.loginStatus = 403;
      for (var i = 0; i < 3; i++) {
        expect(await HttpFunctionsRepository.get('${apiUrl}usage'), isNull);
      }
      expect(server.logins, hasLength(1));
    });

    test('offline: the next call may log in again', () async {
      server.failures[_login] = [DioExceptionType.connectionError];
      expect(await HttpFunctionsRepository.get('${apiUrl}usage'), isNull);
      server.failures.clear();
      expect(await HttpFunctionsRepository.get('${apiUrl}usage'), isNotNull);
      expect(server.logins, hasLength(2));
    });

    test('a signer that says no is not asked again right away', () async {
      final signer = _RefusingSigner(user.public);
      currentSigner = signer;
      for (var i = 0; i < 3; i++) {
        expect(await HttpFunctionsRepository.get('${apiUrl}usage'), isNull);
      }
      expect(signer.asked, 1);
      expect(server.logins, isEmpty);
    });
  });

  group('an account switch', () {
    test('during the login does not repeat the call, and drops the session',
        () async {
      server.loginGate = Completer();
      final call = HttpFunctionsRepository.get('${apiUrl}usage');
      await server.waitFor(_login);
      currentSigner = signerOf(other);
      server.loginGate!.complete();

      expect(await call, isNull);
      expect(server.paths, ['/api/v1/usage', _login]);

      server.answers['/api/v1/usage'] = [
        (200, {'ok': true}),
      ];
      await HttpFunctionsRepository.get('${apiUrl}usage');
      expect(server.requests.last.cookie, isNull);
    });

    test('before the answer does not log the new account in for it', () async {
      final late = Completer<void>();
      server.holds['/api/v1/usage'] = late;
      final call = HttpFunctionsRepository.get('${apiUrl}usage');
      await server.waitFor('/api/v1/usage');
      currentSigner = signerOf(other);
      late.complete();

      expect(await call, isNull);
      expect(server.logins, isEmpty);
    });

    test('the login of the new account is the one that stays', () async {
      server.loginGate = Completer();
      final first = HttpFunctionsRepository.loginToAppSystem();
      await server.waitFor(_login);
      currentSigner = signerOf(other);
      final second = HttpFunctionsRepository.loginToAppSystem();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(server.logins, hasLength(1));
      server.loginGate!.complete();

      expect(await first, isNull);
      expect(await second, isNotNull);
      expect((server.logins.last.body! as Map)['pubkey'], other.public);
      await HttpFunctionsRepository.get('${apiUrl}usage');
      expect(server.requests.last.cookie, 'connect.sid=s2');
    });
  });

  group('a logout', () {
    test('is not undone by a late call', () async {
      await HttpFunctionsRepository.loginToAppSystem();
      await HttpFunctionsRepository.logoutAppSystem();
      server.expire();
      expect(await HttpFunctionsRepository.get('${apiUrl}usage'), isNull);
      expect(server.logins, hasLength(1));

      expect(await HttpFunctionsRepository.loginToAppSystem(), isNotNull);
      server.expire();
      expect(await HttpFunctionsRepository.get('${apiUrl}usage'), isNotNull);
      expect(server.logins, hasLength(3));
    });

    test('that fails still removes the session for the next account', () async {
      await HttpFunctionsRepository.loginToAppSystem();
      server.failures['/api/v1/logout'] = [DioExceptionType.connectionError];
      expect(await HttpFunctionsRepository.logoutAppSystem(), isFalse);
      currentSigner = Bip340EventSigner(null, other.public);
      expect(await HttpFunctionsRepository.get('${apiUrl}usage'), isNull);
      expect(server.requests.last.cookie, isNull);
    });

    test('that hangs ends after 3 seconds, before the next login', () async {
      await HttpFunctionsRepository.loginToAppSystem();
      server.holds['/api/v1/logout'] = Completer();
      final logout = HttpFunctionsRepository.logoutAppSystem();
      await server.waitFor('/api/v1/logout');
      expect(server.requests.last.cookie, 'connect.sid=s1');
      currentSigner = signerOf(other);
      final login = HttpFunctionsRepository.loginToAppSystem();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(server.logins, hasLength(1));

      expect(await logout, isFalse);
      expect(await login, isNotNull);
      expect(server.logins.last.cookie, isNull);
      await HttpFunctionsRepository.get('${apiUrl}usage');
      expect(server.requests.last.cookie, 'connect.sid=s2');
    });

    test('drops a login that was still running', () async {
      server.loginGate = Completer();
      final call = HttpFunctionsRepository.get('${apiUrl}usage');
      await server.waitFor(_login);
      final logout = HttpFunctionsRepository.logoutAppSystem();
      server.loginGate!.complete();

      expect(await call, isNull);
      await logout;
      await HttpFunctionsRepository.get('${apiUrl}usage');
      expect(server.requests.last.cookie, isNull);
      expect(server.logins, hasLength(1));
    });
  });

  test('a closed payment sheet does not open the stream after the login',
      () async {
    server.loginGate = Completer();
    final token = CancelToken();
    final paid = HttpFunctionsRepository.waitForPaidNotePayment(
      'note',
      cancelToken: token,
    );
    await server.waitFor(_login);
    token.cancel();
    server.loginGate!.complete();

    expect(await paid, isFalse);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(server.paths, ['/api/v1/paid-notes/payment-stream/note', _login]);
  });

  group('calls that logged in on their own before', () {
    test('a workshop seen as a guest logs in once and loads again', () async {
      final workshop = await HttpFunctionsRepository.getWorkshop('w');
      expect(workshop!['authenticated'], isTrue);
      expect(server.logins, hasLength(1));
    });

    for (final status in [429, 503]) {
      test('a $status does not log in for a workshop or a paid note', () async {
        for (final path in ['workshops/w', 'paid-notes/status/n']) {
          server.answers['/api/v1/$path'] = [
            (status, {'message': 'busy'}),
          ];
        }
        expect(await HttpFunctionsRepository.getWorkshop('w'), isNull);
        expect(await HttpFunctionsRepository.getPaidNoteStatus(_note), isFalse);
        expect(server.requests, hasLength(2));
      });
    }

    test('a paid note is found after an expired login', () async {
      expect(await HttpFunctionsRepository.getPaidNoteStatus(_note), isTrue);
      expect(server.logins, hasLength(1));
    });
  });

  group('the Lightning payment check', () {
    setUp(() {
      dotenv.env['YAKIPRO_LIGHTNING_ADDR'] = 'pay@example.test';
      subscriptionCubit = SubscriptionCubit();
    });
    tearDown(() => subscriptionCubit.close());

    Map<String, Object> stats(String pubkey) => {
          'pubkey': pubkey,
          'last_updated': 0,
          'current_points': {'points': 0, 'last_updated': 0},
          'active': true,
          'last_subscription': 100,
          'last_payment_method': 'lightning',
        };

    Future<void> openInvoice() async {
      final cubit = CheckoutCubit(
        plan: _plan,
        method: CheckoutMethod.lightning,
        lnurlpLoader: (_) async => {'callback': 'https://example.test/pay'},
        lightningInvoiceLoader: ({
          required callback,
          required amountSats,
          required comment,
        }) async =>
            'lnbc1fixture',
      );
      addTearDown(cubit.close);
      await cubit.start();
      expect(cubit.state.invoice, 'lnbc1fixture');
    }

    test('does not log in twice when the repeated call fails', () async {
      server.answers['/api/v1/online'] = [
        (401, {'message': 'The user is logged out'}),
        (503, {'message': 'busy'}),
      ];
      await openInvoice();
      expect(server.paths, ['/api/v1/online', _login, '/api/v1/online']);
    });

    test('does not log in twice when the login gets no answer', () async {
      server.failures[_login] = [DioExceptionType.receiveTimeout];
      await openInvoice();
      expect(server.paths, ['/api/v1/online', _login]);
    });

    for (final status in [429, 503]) {
      test('a $status does not log in', () async {
        server.answers['/api/v1/online'] = [
          (status, {'message': 'busy'}),
        ];
        await openInvoice();
        expect(server.paths, ['/api/v1/online']);
      });
    }

    test('logs in when the session is of another account', () async {
      server.answers['/api/v1/online'] = [
        (200, stats(other.public)),
        (200, stats(user.public)),
      ];
      await openInvoice();
      expect(server.paths, ['/api/v1/online', _login, '/api/v1/online']);
    });
  });

  test('the wait after a 429 follows the server, then a login is tried',
      () async {
    var now = DateTime(2027);
    var logins = 0;
    final session = ApiSession(
      account: () => 'me',
      buildMessage: () async => {},
      sendMessage: (_) async {
        logins++;
        final options = RequestOptions(path: '${apiUrl}login');
        throw DioException.badResponse(
          statusCode: 429,
          requestOptions: options,
          response: Response(
            requestOptions: options,
            statusCode: 429,
            headers: Headers.fromMap({
              'ratelimit-reset': ['13'],
            }),
          ),
        );
      },
      forgetCookies: () async {},
      now: () => now,
    );

    expect(await session.renew('me', since: 0), isFalse);
    now = now.add(const Duration(seconds: 12));
    expect(await session.renew('me', since: 0), isFalse);
    expect(logins, 1);
    now = now.add(const Duration(seconds: 2));
    expect(await session.renew('me', since: 0), isFalse);
    expect(logins, 2);
  });
}

class _RefusingSigner extends Fake implements EventSigner {
  _RefusingSigner(this.pubkey);

  final String pubkey;
  int asked = 0;

  @override
  bool canSign() => true;

  @override
  String getPublicKey() => pubkey;

  @override
  Future<String?> encrypt44(String msg, String destPubKey, {String? id}) async {
    asked++;
    throw StateError('refused');
  }
}

typedef _Request = ({String method, String path, Object? body, String? cookie});

class _Server implements HttpClientAdapter {
  final requests = <_Request>[];
  final answers = <String, List<(int, Object)>>{};
  final failures = <String, List<DioExceptionType>>{};
  final holds = <String, Completer<void>>{};
  Completer<void>? loginGate;
  void Function()? onLogin;
  int loginStatus = 200;
  int elsewhere = 200;

  int _sessions = 0;
  String? _valid;

  List<String> get paths => [for (final r in requests) r.path];
  List<_Request> get logins => [
        for (final r in requests)
          if (r.path == _login) r,
      ];

  void expire() => _valid = null;

  Future<void> waitFor(String path) async {
    while (!paths.contains(path)) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.uri.path;
    final cookie = options.headers['cookie'] as String?;
    requests.add((
      method: options.method,
      path: path,
      body: options.data,
      cookie: cookie,
    ));
    if (options.uri.origin != 'https://api.yakihonne.com') {
      return _json(elsewhere, {});
    }
    final failure = failures[path]?.first;
    if (failure != null) {
      throw DioException(requestOptions: options, type: failure);
    }
    if (path == _login) {
      await loginGate?.future;
      onLogin?.call();
      if (loginStatus != 200) {
        return _json(loginStatus, {'message': 'no'});
      }
      _valid = 'connect.sid=s${++_sessions}';
      return _json(200, {'is_new': false}, cookie: '$_valid; Path=/; HttpOnly');
    }
    final isLoggedIn = cookie != null && cookie == _valid;
    await holds.remove(path)?.future;
    final list = answers[path];
    if (list != null) {
      final (status, body) = list.length > 1 ? list.removeAt(0) : list.first;
      return _json(status, body);
    }
    if (path.startsWith('/api/v1/workshops/')) {
      return _json(200, {'authenticated': isLoggedIn});
    }
    if (!isLoggedIn) {
      return _json(401, {'message': 'The user is logged out'});
    }
    if (path.contains('payment-stream')) {
      return ResponseBody.fromString('data: {"status":"paid"}\n\n', 200);
    }
    return _json(
      200,
      switch (path) {
        '/api/v1/subscribe' => 'https://pay.example/link',
        '/api/v1/wallet' => {'connectionSecret': 'nostr+walletconnect://made'},
        '/api/v1/paid-notes/status/n' => {'status': 'paid'},
        _ => {'ok': true},
      },
    );
  }

  static ResponseBody _json(int status, Object body, {String? cookie}) =>
      ResponseBody.fromString(
        jsonEncode(body),
        status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
          if (cookie != null) 'set-cookie': [cookie],
        },
      );

  @override
  void close({bool force = false}) {}
}
