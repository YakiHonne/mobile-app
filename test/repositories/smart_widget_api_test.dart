import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:yakihonne/globals.dart';
import 'package:yakihonne/models/widget_api_error.dart';
import 'package:yakihonne/repositories/http_functions_repository.dart';

import '../support/fake_api_server.dart';

const _aiUrl = 'https://api.yakihonne.com/api/v1/smart-widgets/ai';
const _searchUrl = 'https://api.yakihonne.com/api/v1/dvm-query';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final user = Keychain.generate();
  final checker = Keychain.generate();
  final widgetEvent = {
    'id': 'a' * 64,
    'pubkey': user.public,
    'created_at': 1766480000,
    'kind': 30033,
    'tags': [
      ['d', 'weather'],
      ['l', 'tool'],
    ],
    'content': 'Weather',
    'sig': 'b' * 128,
  };

  late FakeApiServer server;

  setUp(() async => server = await FakeApiServer.start(user, checker));

  Future<WidgetApiError?> ask([String question = 'hi']) async =>
      (await HttpFunctionsRepository.getAiChatResponse(question)).error;

  Future<WidgetApiError?> search() async =>
      (await HttpFunctionsRepository.getDvmSmartWidgets('weather')).error;

  group('the assistant', () {
    test('asks the api as the user and reads the message', () async {
      server.respond = (_) => answerOf(200, {'message': 'Hello'});
      await HttpFunctionsRepository.loginToAppSystem();

      final answer = await HttpFunctionsRepository.getAiChatResponse('hi');

      expect(answer.message, 'Hello');
      expect(answer.error, isNull);
      final request = server.requests.last;
      expect(request.uri.toString(), _aiUrl);
      expect(request.method, 'POST');
      expect(request.data, {'input': 'hi'});
      expect(
        request.headers.keys.map((k) => k.toLowerCase()),
        isNot(contains('authorization')),
      );
    });

    test('accepts 4,000 characters and refuses more without a call', () async {
      server.respond = (_) => answerOf(200, {'message': 'ok'});
      expect(await ask('a' * 4000), isNull);
      final calls = server.requests.length;

      expect(await ask('a' * 4001), WidgetApiError.tooLong);
      expect(server.requests, hasLength(calls));
    });

    for (final (name, body) in <(String, Object?)>[
      ('nothing', null),
      ('a list', ['Hello']),
      ('text', 'Hello'),
      ('no message', {'status': true}),
      ('an empty message', {'message': '  '}),
      ('a message that is not text', {'message': 12}),
    ]) {
      test('a broken answer with $name is a server error', () async {
        server.respond = (_) => answerOf(200, body);
        expect(await ask(), WidgetApiError.server);
      });
    }

    test('an answer that is not json is a server error', () async {
      server.respond = (_) =>
          (status: 200, body: '<html>', headers: const <String, String>{});
      expect(await ask(), WidgetApiError.server);
    });
  });

  group('the search', () {
    test('asks the api as the user and reads the widgets', () async {
      server.respond = (_) => answerOf(200, [widgetEvent]);
      await HttpFunctionsRepository.loginToAppSystem();

      final answer =
          await HttpFunctionsRepository.getDvmSmartWidgets('weather');

      expect(answer.error, isNull);
      expect(answer.widgets.single.identifier, 'weather');
      final request = server.requests.last;
      expect(request.uri.toString(), _searchUrl);
      expect(request.method, 'POST');
      expect(request.data, {'message': 'weather'});
    });

    test('nothing found is not an error', () async {
      server.respond = (_) => answerOf(200, <Object>[]);
      final answer =
          await HttpFunctionsRepository.getDvmSmartWidgets('weather');
      expect(answer.widgets, isEmpty);
      expect(answer.error, isNull);
    });

    test('one unreadable widget does not hide the others', () async {
      server.respond = (_) => answerOf(200, [
            {'id': 3},
            'text',
            widgetEvent,
          ]);
      final answer =
          await HttpFunctionsRepository.getDvmSmartWidgets('weather');
      expect(answer.widgets, hasLength(1));
      expect(answer.error, isNull);
    });

    for (final (name, body) in <(String, Object?)>[
      ('nothing', null),
      ('a map', {'message': 'ok'}),
      ('only unreadable widgets', ['text', 3]),
    ]) {
      test('a broken answer with $name is a server error', () async {
        server.respond = (_) => answerOf(200, body);
        expect(await search(), WidgetApiError.server);
      });
    }

    test('an answer that is not json is a server error', () async {
      server.respond = (_) =>
          (status: 200, body: '<html>', headers: const <String, String>{});
      expect(await search(), WidgetApiError.server);
    });
  });

  for (final (name, call, url, good) in [
    ('the assistant', ask, _aiUrl, <String, Object>{'message': 'Hello'}),
    ('the search', search, _searchUrl, <Object>[]),
  ]) {
    group(name, () {
      test('logs in again once when the session has expired', () async {
        server.respond = (_) => answerOf(200, good);
        expect(await call(), isNull);
        expect(server.logins, 1);
        expect(server.urls.where((u) => u == url), hasLength(2));
        for (final request in server.requests) {
          if (request.uri.toString() == url) {
            expect(request.receiveTimeout, const Duration(seconds: 60));
          }
        }
      });

      test('stops when the new login does not help', () async {
        server.acceptsLogin = false;
        expect(await call(), WidgetApiError.loggedOut);
        expect(server.logins, 1);
        expect(server.urls.where((u) => u == url), hasLength(2));
      });

      test('stops when the login is refused', () async {
        server.loginStatus = 500;
        expect(await call(), WidgetApiError.loggedOut);
        expect(server.urls.where((u) => u == url), hasLength(1));
      });

      test('makes no call for a guest or a view-only account', () async {
        for (final signer in [null, Bip340EventSigner(null, user.public)]) {
          currentSigner = signer;
          expect(await call(), WidgetApiError.loggedOut);
        }
        expect(server.requests, isEmpty);
      });

      for (final (status, headers, error) in [
        (429, <String, String>{}, WidgetApiError.quota),
        (
          429,
          {'ratelimit-remaining': '61', 'ratelimit-reset': '20'},
          WidgetApiError.quota
        ),
        (
          429,
          {'ratelimit-remaining': '0', 'ratelimit-reset': '5000'},
          WidgetApiError.quota
        ),
        (
          429,
          {'ratelimit-remaining': '0', 'ratelimit-reset': '20'},
          WidgetApiError.busy
        ),
        (413, <String, String>{}, WidgetApiError.tooLong),
        (403, <String, String>{}, WidgetApiError.server),
        (404, <String, String>{}, WidgetApiError.server),
        (500, <String, String>{}, WidgetApiError.server),
        (503, <String, String>{}, WidgetApiError.server),
      ]) {
        test('a $status $headers is ${error.name}, asked once', () async {
          server.respond =
              (_) => answerOf(status, {'message': 'x'}, headers: headers);
          await HttpFunctionsRepository.loginToAppSystem();

          expect(await call(), error);
          expect(server.urls.where((u) => u == url), hasLength(1));
        });
      }

      for (final (type, error) in [
        (DioExceptionType.connectionError, WidgetApiError.offline),
        (DioExceptionType.connectionTimeout, WidgetApiError.offline),
        (DioExceptionType.receiveTimeout, WidgetApiError.server),
      ]) {
        test('a ${type.name} is ${error.name}, asked once', () async {
          server.failure = type;
          expect(await call(), error);
          expect(server.requests, hasLength(1));
        });
      }

      test('an unexpected failure is a server error', () async {
        server.respond = (_) => throw StateError('broken');
        await HttpFunctionsRepository.loginToAppSystem();
        expect(await call(), WidgetApiError.server);
      });
    });
  }

  test('the old servers and keys are gone from the code', () {
    final code = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .map((f) => utf8.decode(f.readAsBytesSync(), allowMalformed: true))
        .join();
    for (final old in [
      'REACT_APP_CHECKER',
      'yakiai.yakihonne.com',
      'yakihonne.com/api/v1/dvm-query',
    ]) {
      expect(code, isNot(contains(old)));
    }
  });
}
