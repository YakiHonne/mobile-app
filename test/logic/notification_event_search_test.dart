import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/core/nostr_core_repository.dart';
import 'package:nostr_core_enhanced/db/nostr_cache_manager.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:yakihonne/logic/single_event_cubit/single_event_cubit.dart';
import 'package:yakihonne/repositories/missing_event_finder.dart';
import 'package:yakihonne/utils/utils.dart';

final _id = '1' * 64;
final _author = 'a' * 64;

Event _event({String? id, int kind = 1, List<List<String>> tags = const []}) =>
    Event(
      id: id ?? _id,
      pubkey: _author,
      createdAt: 1,
      kind: kind,
      tags: tags,
      content: '',
      sig: '',
    );

class _Db extends NostrDB {
  Event? stored;

  @override
  Future<Event?> loadEventById(String id, bool r) async => stored;

  @override
  Future<void> saveEvents(List<Event> events) async {}
}

void main() {
  late _Db db;
  late List<RelayAnswer> answers;
  late List<EventReference> asked;

  setUp(() {
    db = _Db();
    nc = NostrCore(db: db, loadRemoteCache: false);
    answers = [];
    asked = [];
    singleEventCubit = SingleEventCubit(
      finder: MissingEventFinder(
        loadSaved: (_) async => null,
        ask: (reference, _) async {
          asked.add(reference);
          return answers.isEmpty
              ? (isReached: true, event: null)
              : answers.removeAt(0);
        },
        authorWriteRelays: (_) async => const [],
        searchRelays: () => const ['wss://search.one'],
        userRelays: () => const [],
        excludedRelays: () async => const [],
      ),
    );
  });

  tearDown(() async {
    await singleEventCubit.close();
    await nc.dispose();
  });

  final note = EventReference(id: _id, isAddress: false);

  Future<(Event?, Duration)> search(
    WidgetTester tester,
    EventReference reference,
  ) async {
    Event? found;
    var isDone = false;
    singleEventCubit.findNotificationEvent(reference).then((event) {
      found = event;
      isDone = true;
    });
    var waited = Duration.zero;
    await tester.pump();
    while (!isDone && waited < const Duration(minutes: 1)) {
      await tester.pump(const Duration(milliseconds: 500));
      waited += const Duration(milliseconds: 500);
    }
    expect(isDone, isTrue);
    await tester.pump(const Duration(seconds: 2));
    return (found, waited);
  }

  testWidgets('a saved event opens without asking relays', (tester) async {
    db.stored = _event();
    final (event, waited) = await search(tester, note);
    expect(event?.id, _id);
    expect(waited, Duration.zero);
    expect(asked, isEmpty);
  });

  testWidgets('no relay is connected yet, the finder still looks',
      (tester) async {
    expect(nc.activeRelays(), isEmpty);
    answers = [(isReached: true, event: _event())];
    final (event, _) = await search(tester, note);
    expect(event?.id, _id);
    expect(asked, hasLength(1));
  });

  testWidgets('searches again when the network comes up late', (tester) async {
    answers = [
      (isReached: false, event: null),
      (isReached: false, event: null),
      (isReached: true, event: _event()),
    ];
    final (event, _) = await search(tester, note);
    expect(event?.id, _id);
    expect(asked, hasLength(3));
  });

  testWidgets('searches again when the first relays did not have it',
      (tester) async {
    answers = [
      (isReached: true, event: null),
      (isReached: true, event: _event()),
    ];
    final (event, _) = await search(tester, note);
    expect(event?.id, _id);
    expect(asked, hasLength(2));
  });

  testWidgets('gives up after three searches', (tester) async {
    final (event, waited) = await search(tester, note);
    expect(event, isNull);
    expect(asked, hasLength(3));
    expect(waited, lessThan(const Duration(seconds: 20)));
  });

  testWidgets('stops after 20 seconds when relays never answer',
      (tester) async {
    singleEventCubit = SingleEventCubit(
      finder: MissingEventFinder(
        loadSaved: (_) async => null,
        ask: (_, __) => Completer<RelayAnswer>().future,
        authorWriteRelays: (_) async => const [],
        searchRelays: () => const ['wss://search.one'],
        userRelays: () => const [],
        excludedRelays: () async => const [],
      ),
    );
    final (event, waited) = await search(tester, note);
    expect(event, isNull);
    expect(waited, lessThanOrEqualTo(const Duration(seconds: 21)));
  });

  testWidgets('an earlier miss does not block a tap', (tester) async {
    await search(tester, note);
    asked.clear();
    answers = [(isReached: true, event: _event())];
    final (event, _) = await search(tester, note);
    expect(event?.id, _id);
    expect(asked, hasLength(1));
  });

  testWidgets('an article is searched with its author and kind',
      (tester) async {
    final article = EventReference.fromTags([
      ['a', '${EventKind.LONG_FORM}:$_author:part:two', 'wss://hint.one'],
    ]).single;
    db.stored = _event(
      id: '3' * 64,
      kind: EventKind.LONG_FORM,
      tags: [
        ['d', 'part:two'],
      ],
    );
    answers = [
      (
        isReached: true,
        event: _event(
          id: '2' * 64,
          kind: EventKind.LONG_FORM,
          tags: [
            ['d', 'part:two'],
          ],
        ),
      ),
    ];
    final (event, _) = await search(tester, article);
    expect(event?.kind, EventKind.LONG_FORM);
    expect(event?.id, '2' * 64);
    expect(asked.single.id, 'part:two');
    expect(asked.single.author, _author);
    expect(asked.single.relays, contains('wss://hint.one'));
  });
}
