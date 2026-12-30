import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/logic/paid_notes_cubit/paid_notes_cubit.dart';
import 'package:yakihonne/models/paid_note.dart';
import 'package:yakihonne/repositories/http_functions_repository.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';
import 'package:yakihonne/utils/utils.dart';

import '../support/fake_api_server.dart';

const _path = '/api/v1/paid-notes/check';
final _author = 'a' * 64;
final _stranger = 'b' * 64;

String _id(int n) => n.toRadixString(16).padLeft(64, '0');
PaidClaim _claim(int n, [String? pubkey]) =>
    (id: _id(n), pubkey: pubkey ?? _author);

Event _note(int n, {bool hasLabel = true}) => Event(
      id: _id(n),
      pubkey: _author,
      createdAt: 1000 - n,
      kind: EventKind.TEXT_NOTE,
      tags: [
        if (hasLabel) ['l', 'FLASH NEWS'],
      ],
      content: 'note $n',
      sig: '',
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeApiServer server;
  late PaidNotesCubit cubit;
  late DateTime now;
  late Set<PaidClaim> paid;

  List<List<dynamic>> asked() => [
        for (final request in server.requests)
          (request.data as Map)['notes'] as List,
      ];

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    localDatabaseRepository = LocalDatabaseRepository();
    server = await FakeApiServer.start(
      Keychain.generate(),
      Keychain.generate(),
    );
    currentSigner = null;
    server.openPaths.add(_path);
    paid = {};
    server.respond = (request) => answerOf(200, {
          'paid': [
            for (final note in (request.data as Map)['notes'] as List)
              if (paid.contains((id: note['id'], pubkey: note['pubkey'])))
                note['id'],
          ],
        });
    now = DateTime(2026, 12, 30);
    cubit = PaidNotesCubit(now: () => now);
    addTearDown(() => cubit.close());
  });

  test('a confirmed note is paid, and a guest can ask', () async {
    paid = {_claim(1)};

    expect(await cubit.check([_claim(1)]), isTrue);

    expect(cubit.isPaid(_claim(1)), isTrue);
    expect(server.logins, 0);
    expect(asked().single, [
      {'id': _id(1), 'pubkey': _author},
    ]);
  });

  test('a faked label and an old note the API does not know are not paid',
      () async {
    paid = {_claim(1)};

    await cubit.check([_claim(1), _claim(2), _claim(3)]);

    expect(cubit.isPaid(_claim(2)), isFalse);
    expect(cubit.isPaid(_claim(3)), isFalse);
  });

  test('a note paid by someone else is not paid', () async {
    paid = {_claim(1)};

    await cubit.check([_claim(1)]);
    await cubit.check([_claim(1, _stranger)]);

    expect(cubit.isPaid(_claim(1, _stranger)), isFalse);
    expect(cubit.isPaid(_claim(1)), isTrue);
    expect(asked(), hasLength(2));
  });

  test('one id with two authors is never settled by one answer', () async {
    paid = {_claim(1)};

    await cubit.check([_claim(1, _stranger), _claim(1)]);

    expect(cubit.state, {_claim(1)});
    expect(asked().map((notes) => notes.length), [1, 1]);
  });

  test('more than 100 notes go out in calls of 100 at most', () async {
    final claims = [for (var i = 0; i < 250; i++) _claim(i)];
    paid = {claims.first, claims.last};

    expect(await cubit.check(claims), isTrue);

    expect(asked().map((notes) => notes.length), [100, 100, 50]);
    expect(cubit.state, paid);
  });

  test('a repeated note is asked once', () async {
    paid = {_claim(1)};

    await Future.wait([
      cubit.check([_claim(1), _claim(2), _claim(1)]),
      cubit.check([_claim(2), _claim(1)]),
    ]);
    await cubit.check([_claim(1), _claim(2)]);

    expect(asked().single, hasLength(2));
  });

  test('an unpaid note is asked again after an hour', () async {
    await cubit.check([_claim(1)]);
    paid = {_claim(1)};
    now = now.add(const Duration(minutes: 61));

    await cubit.check([_claim(1)]);

    expect(cubit.isPaid(_claim(1)), isTrue);
  });

  test('a confirmed note is remembered on the phone', () async {
    paid = {_claim(1)};
    await cubit.check([_claim(1), _claim(2)]);

    final next = PaidNotesCubit()..load();
    addTearDown(next.close);

    expect(next.state, {_claim(1)});
    expect(await next.check([_claim(1)]), isTrue);
    expect(asked(), hasLength(1));
  });

  test('saved notes that cannot be read are left out', () async {
    await localDatabaseRepository.setConfirmedPaidNotes([
      'broken',
      '${_id(1)}:$_author',
      '${_id(1)}:x',
    ]);

    cubit.load();

    expect(cubit.state, {_claim(1)});
  });

  test('ids that are not hex never reach the API', () async {
    expect(
      await cubit.check([(id: 'x', pubkey: _author), _claim(1, 'nope')]),
      isTrue,
    );

    expect(server.requests, isEmpty);
  });

  test('a 429 waits as long as the API says, then asks again', () async {
    final respond = server.respond;
    server.respond = (_) => answerOf(
          429,
          {'message': 'Too many requests'},
          headers: {'ratelimit-remaining': '0', 'ratelimit-reset': '40'},
        );
    paid = {_claim(1)};

    expect(await cubit.check([_claim(1)]), isFalse);
    expect(cubit.isPaid(_claim(1)), isFalse);

    server.respond = respond;
    now = now.add(const Duration(seconds: 39));
    expect(await cubit.check([_claim(1)], retryNow: true), isFalse);
    expect(server.requests, hasLength(1));

    now = now.add(const Duration(seconds: 2));
    expect(await cubit.check([_claim(1)]), isTrue);
    expect(cubit.isPaid(_claim(1)), isTrue);
    expect(server.requests, hasLength(2));
  });

  test('a long limit is kept in full', () async {
    server.respond = (_) => answerOf(
          429,
          {'message': 'Too many requests'},
          headers: {'retry-after': '1800'},
        );
    await cubit.check([_claim(1)]);

    now = now.add(const Duration(minutes: 29));
    await cubit.check([_claim(1)], retryNow: true);

    expect(server.requests, hasLength(1));
  });

  test('with the backend off nothing is paid and calls stop for a while',
      () async {
    server.failure = DioExceptionType.connectionError;
    final claims = [for (var i = 0; i < 150; i++) _claim(i)];

    expect(await cubit.check(claims), isFalse);
    expect(await cubit.check(claims), isFalse);
    expect(cubit.state, isEmpty);
    expect(server.requests, hasLength(1));

    now = now.add(const Duration(seconds: 61));
    expect(await cubit.check(claims), isFalse);
    now = now.add(const Duration(seconds: 61));
    expect(await cubit.check(claims), isFalse);
    expect(server.requests, hasLength(2));

    server.failure = null;
    paid = {_claim(140)};
    expect(await cubit.check(claims, retryNow: true), isTrue);
    expect(cubit.state, paid);
  });

  for (final (name, body) in [
    ('no list', <String, dynamic>{}),
    ('a wrong type', {'paid': 'all'}),
    ('a page', '<html></html>'),
  ]) {
    test('a broken answer with $name confirms nothing', () async {
      server.respond = (_) => (
            status: 200,
            body: body is String ? body : jsonEncode(body),
            headers: const <String, String>{},
          );

      expect(await cubit.check([_claim(1)]), isFalse);
      expect(cubit.state, isEmpty);
    });
  }

  test('the single check sends the author', () async {
    final path = '/api/v1/paid-notes/status/${_id(1)}';
    server
      ..openPaths.add(path)
      ..respond = (_) => answerOf(200, {'status': 'paid'});

    expect(await HttpFunctionsRepository.getPaidNoteStatus(_claim(1)), isTrue);

    expect(server.requests.single.uri.path, path);
    expect(server.requests.single.uri.queryParameters, {'author': _author});
  });

  test('only asked notes can be confirmed by an answer', () async {
    server.respond = (_) => answerOf(200, {
          'paid': [_id(9), 4, null, _id(1)],
        });

    await cubit.check([_claim(1)]);

    expect(cubit.state, {_claim(1)});
  });

  test('notes on screen are gathered into one call', () async {
    paid = {_claim(1)};

    cubit
      ..watch(_claim(1))
      ..watch(_claim(2));
    expect(server.requests, isEmpty);
    await expectLater(cubit.stream, emits({_claim(1)}));

    expect(asked().single, hasLength(2));
  });

  test('only labelled notes are kept, and only when confirmed', () async {
    paid = {_claim(1), _claim(3)};

    final result = await cubit.confirmed([
      _note(1),
      _note(2),
      _note(3, hasLabel: false),
    ]);

    expect(result.events.map((event) => event.id), [_id(1)]);
    expect(result.isAnswered, isTrue);
    expect(asked().single, hasLength(2));
  });

  group('a page of the paid feed', () {
    Future<List<Event>> Function(int?) pages(List<List<Event>> all) {
      var next = 0;
      return (_) async => next < all.length ? all[next++] : [];
    }

    test('looks further back when a page has only faked labels', () async {
      paid = {_claim(5)};
      final untils = <int?>[];
      final fetch = pages([
        [_note(1), _note(2)],
        [_note(4), _note(5)],
      ]);

      final page = await cubit.confirmedPage(
        until: 2000,
        fetch: (until) {
          untils.add(until);
          return fetch(until);
        },
      );

      expect(page.events.single.id, _id(5));
      expect(untils, [2000, 997]);
      expect(page.until, 994);
    });

    test('stops after a few pages and continues from there', () async {
      final page = await cubit.confirmedPage(
        until: null,
        fetch: pages([
          for (var i = 1; i < 9; i++) [_note(i)],
        ]),
      );

      expect(page.events, isEmpty);
      expect(page.until, 1000 - PaidNotesCubit.maxPages - 1);
    });

    test('does not skip notes the backend could not check', () async {
      server.failure = DioExceptionType.connectionError;

      final page = await cubit.confirmedPage(
        until: 2000,
        fetch: pages([
          [_note(1)],
          [_note(2)],
        ]),
      );

      expect(page.events, isEmpty);
      expect(page.until, 2000);
      expect(server.requests, hasLength(1));
    });
  });
}
