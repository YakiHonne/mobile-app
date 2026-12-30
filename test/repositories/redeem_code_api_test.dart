import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:yakihonne/globals.dart';
import 'package:yakihonne/models/redeem_result.dart';
import 'package:yakihonne/repositories/http_functions_repository.dart';

import '../support/fake_api_server.dart';

const _path = '/api/v1/points/codes/redeem';
const _address = 'me@example.com';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final user = Keychain.generate();
  final other = Keychain.generate();
  final checker = Keychain.generate();

  late FakeApiServer server;

  setUp(() async {
    server = await FakeApiServer.start(user, checker);
    server.respond = (_) => answerOf(200, {'success': true, 'amount': 1000});
  });

  Future<RedeemResult> redeem([
    String code = 'YR-AB12CD34',
    String address = _address,
  ]) =>
      HttpFunctionsRepository.redeemCode(
        code: code,
        lightningAddress: address,
      );

  int redeems() => server.paths.where((p) => p == _path).length;

  group('the call', () {
    test('sends the code and the address as the logged in user', () async {
      dotenv.testLoad(
        fileInput: 'YAKIHONNE_CHECKER_PUBKEY=${checker.public}\n'
            'YAKIHONNE_REDEEM=made-up',
      );
      await HttpFunctionsRepository.loginToAppSystem();
      final result = await redeem();

      expect(result.status, RedeemStatus.redeemed);
      expect(result.amount, 1000);
      final request = server.requests.last;
      expect(
        request.uri.toString(),
        'https://api.yakihonne.com/api/v1/points/codes/redeem',
      );
      expect(request.method, 'POST');
      expect(request.data, {
        'code': 'YR-AB12CD34',
        'lightning_address': _address,
      });
      expect(request.headers.keys, isNot(contains('x-api-key')));
      expect(request.headers.values, isNot(contains('made-up')));
      expect(server.paths, [loginPath, _path]);
    });

    test('drops the spaces around a typed code', () async {
      await redeem(' YR-AB12CD34\n', ' $_address ');
      expect(server.requests.last.data, {
        'code': 'YR-AB12CD34',
        'lightning_address': _address,
      });
    });

    test('nothing is sent without a code or an address', () async {
      expect((await redeem(' ')).status, RedeemStatus.missingCode);
      expect(
        (await redeem('YR-AB12CD34', '')).status,
        RedeemStatus.missingLightningAddress,
      );
      expect(server.requests, isEmpty);
    });

    test('waits long enough for a payment', () async {
      await redeem();
      expect(
        server.requests.last.receiveTimeout,
        greaterThanOrEqualTo(const Duration(seconds: 60)),
      );
    });
  });

  group('the login', () {
    test('missing: logs in once, then redeems', () async {
      expect((await redeem()).status, RedeemStatus.redeemed);
      expect(server.paths, [_path, loginPath, _path]);
    });

    test('expired: logs in once, then redeems', () async {
      await HttpFunctionsRepository.loginToAppSystem();
      server.expire();
      expect((await redeem()).status, RedeemStatus.redeemed);
      expect(server.paths, [loginPath, _path, loginPath, _path]);
    });

    test('refused: says so and does not loop', () async {
      server.loginStatus = 403;
      expect((await redeem()).status, RedeemStatus.loginFailed);
      expect(server.paths, [_path, loginPath]);
    });

    test('not kept by the server: stops after one repeat', () async {
      server.acceptsLogin = false;
      expect((await redeem()).status, RedeemStatus.loginFailed);
      expect(server.paths, [_path, loginPath, _path]);
    });

    test('logged out: nothing is sent', () async {
      currentSigner = null;
      expect((await redeem()).status, RedeemStatus.loginNeeded);
      expect(server.requests, isEmpty);
    });

    test('read-only account: nothing is sent', () async {
      currentSigner = Bip340EventSigner(null, user.public);
      expect((await redeem()).status, RedeemStatus.loginNeeded);
      expect(server.requests, isEmpty);
    });
  });

  group('the answer', () {
    final cases = <String, (int, Object?, RedeemStatus)>{
      'wrong code': (
        404,
        {'message': 'Code not found'},
        RedeemStatus.notFound,
      ),
      'used code': (
        400,
        {'message': 'Code already redeemed'},
        RedeemStatus.alreadyRedeemed,
      ),
      'code in progress': (
        400,
        {
          'message': "Your code is being redeemed. If it doesn't complete "
              'successfully, please try again shortly.',
        },
        RedeemStatus.beingRedeemed,
      ),
      'payment refused': (
        400,
        {'message': 'Could not redeem the code, please try again later.'},
        RedeemStatus.refused,
      ),
      'address missing': (
        400,
        {'message': 'lightning_address is required'},
        RedeemStatus.missingLightningAddress,
      ),
      'address wrong': (
        400,
        {'message': 'Invalid lightning_address'},
        RedeemStatus.invalidLightningAddress,
      ),
      'payouts paused': (
        503,
        {'message': 'Payouts are paused for now, please try again later.'},
        RedeemStatus.paused,
      ),
      'unknown refusal': (
        400,
        {'message': 'Something new'},
        RedeemStatus.refused,
      ),
      'route missing': (404, 'Cannot POST', RedeemStatus.refused),
      'too many requests': (
        429,
        {'message': 'Too many requests, please try again later.'},
        RedeemStatus.busy,
      ),
      'statusCode in an error': (
        400,
        {'statusCode': 'codeAlreadyRedeemed', 'message': 'changed text'},
        RedeemStatus.alreadyRedeemed,
      ),
      'statusCode in an accepted answer': (
        200,
        {'statusCode': 'codeNotFound', 'error': 'changed text'},
        RedeemStatus.notFound,
      ),
      'an answer that says no': (
        200,
        {'success': false},
        RedeemStatus.refused,
      ),
      'success in an error': (
        400,
        {'success': true, 'statusCode': 'codeRedeemed'},
        RedeemStatus.refused,
      ),
      'too many wrong codes': (
        429,
        {
          'statusCode': 'tooManyWrongCodes',
          'message': 'Too many wrong codes, please try again later.',
        },
        RedeemStatus.tooManyWrongCodes,
      ),
      'too many wrong codes without a statusCode': (
        429,
        {'message': 'Too many wrong codes, please try again later.'},
        RedeemStatus.tooManyWrongCodes,
      ),
      'a missing code, with the text of a wrong one': (
        404,
        {'statusCode': 'missingCode', 'message': 'Code not found'},
        RedeemStatus.missingCode,
      ),
      'payouts paused, with a statusCode': (
        503,
        {'statusCode': 'payoutsPaused', 'message': 'changed text'},
        RedeemStatus.paused,
      ),
      'a server error, with a statusCode': (
        500,
        {'statusCode': 'serverError', 'message': 'Server error'},
        RedeemStatus.unconfirmed,
      ),
      'empty object': (200, <String, Object>{}, RedeemStatus.unconfirmed),
      'success as text': (
        200,
        {'success': 'true'},
        RedeemStatus.unconfirmed,
      ),
      'a list': (200, <Object>[], RedeemStatus.unconfirmed),
      'nothing': (200, null, RedeemStatus.unconfirmed),
    };

    for (final MapEntry(key: name, value: (status, body, expected))
        in cases.entries) {
      test(name, () async {
        await HttpFunctionsRepository.loginToAppSystem();
        server.respond = (_) => answerOf(status, body);
        final result = await redeem();
        expect(result.status, expected);
        expect(result.amount, isNull);
        expect(redeems(), 1);
      });
    }

    const statusCodes = {
      'missingCode': RedeemStatus.missingCode,
      'missingLightningAddress': RedeemStatus.missingLightningAddress,
      'invalidLightningAddress': RedeemStatus.invalidLightningAddress,
      'codeNotFound': RedeemStatus.notFound,
      'codeBeingRedeemed': RedeemStatus.beingRedeemed,
      'codeAlreadyRedeemed': RedeemStatus.alreadyRedeemed,
      'paymentFailed': RedeemStatus.refused,
      'payoutsPaused': RedeemStatus.paused,
      'tooManyWrongCodes': RedeemStatus.tooManyWrongCodes,
    };
    for (final MapEntry(key: code, value: expected) in statusCodes.entries) {
      test('statusCode $code', () async {
        server.respond = (_) =>
            answerOf(400, {'statusCode': code, 'message': 'changed text'});
        expect((await redeem()).status, expected);
      });
    }

    test('statusCode codeRedeemed alone', () async {
      server.respond =
          (_) => answerOf(200, {'statusCode': 'codeRedeemed', 'amount': 7});
      final result = await redeem();
      expect(result.status, RedeemStatus.redeemed);
      expect(result.amount, 7);
    });

    test('text that is not json', () async {
      await HttpFunctionsRepository.loginToAppSystem();
      server.respond = (_) =>
          (status: 200, body: '<html>', headers: const <String, String>{});
      expect((await redeem()).status, RedeemStatus.unconfirmed);
      expect(redeems(), 1);
    });

    test('an amount that is not a number', () async {
      server.respond = (_) => answerOf(200, {'success': true, 'amount': 'x'});
      final result = await redeem();
      expect(result.status, RedeemStatus.redeemed);
      expect(result.amount, isNull);
    });
  });

  group('never repeated, may be paid:', () {
    for (final status in [408, 500, 502, 503, 504]) {
      test('a $status', () async {
        await HttpFunctionsRepository.loginToAppSystem();
        server.respond = (_) => answerOf(status, {'message': 'Server error'});
        expect((await redeem()).status, RedeemStatus.unconfirmed);
        expect(redeems(), 1);
      });
    }

    for (final type in [
      DioExceptionType.receiveTimeout,
      DioExceptionType.sendTimeout,
      DioExceptionType.unknown,
    ]) {
      test('a ${type.name}', () async {
        server.failure = type;
        expect((await redeem()).status, RedeemStatus.unconfirmed);
        expect(server.paths, [_path]);
      });
    }

    test('a timeout after the login was renewed', () async {
      await HttpFunctionsRepository.loginToAppSystem();
      server.expire();
      server.respond = (request) => throw DioException(
            requestOptions: request,
            type: DioExceptionType.receiveTimeout,
          );
      expect((await redeem()).status, RedeemStatus.unconfirmed);
      expect(redeems(), 2);
    });
  });

  for (final type in [
    DioExceptionType.connectionError,
    DioExceptionType.connectionTimeout,
  ]) {
    test('a ${type.name} never reached the server', () async {
      server.failure = type;
      expect((await redeem()).status, RedeemStatus.offline);
      expect(server.paths, [_path]);
    });
  }

  group('two quick taps', () {
    test('send the code once and get the same answer', () async {
      await HttpFunctionsRepository.loginToAppSystem();
      final results = await Future.wait([redeem(), redeem('YR-AB12CD34 ')]);
      expect(redeems(), 1);
      expect(
        results.map((r) => r.status),
        everyElement(RedeemStatus.redeemed),
      );
    });

    test('on two codes send both', () async {
      await HttpFunctionsRepository.loginToAppSystem();
      await Future.wait([redeem(), redeem('YR-ZZ99ZZ99')]);
      expect(redeems(), 2);
    });

    test('from another account are not mixed up', () async {
      await HttpFunctionsRepository.loginToAppSystem();
      final first = redeem();
      currentSigner = Bip340EventSigner(other.private, other.public);
      await Future.wait([first, redeem()]);
      expect(redeems(), greaterThanOrEqualTo(2));
    });

    test('an account switch before the answer stops the repeat', () async {
      await HttpFunctionsRepository.loginToAppSystem();
      server.respond = (_) {
        currentSigner = Bip340EventSigner(other.private, other.public);
        return answerOf(401, {'message': 'The user is logged out'});
      };
      expect((await redeem()).status, RedeemStatus.loginFailed);
      expect(server.paths, [loginPath, _path]);
    });

    test('a later try is sent again', () async {
      server.respond = (_) => answerOf(404, {'message': 'Code not found'});
      await redeem();
      server.respond = (_) => answerOf(200, {'success': true, 'amount': 5});
      expect((await redeem()).amount, 5);
    });
  });
}
