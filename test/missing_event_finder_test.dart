import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/core/nostr_core_repository.dart';
import 'package:nostr_core_enhanced/db/nostr_cache_manager.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:yakihonne/repositories/missing_event_finder.dart';

final _noteId = '1' * 64;
final _author = 'a' * 64;
final _stranger = 'b' * 64;

Event _event({
  String? id,
  String? pubkey,
  int kind = 1,
  int createdAt = 1,
  List<List<String>> tags = const [],
}) =>
    Event(
      id: id ?? _noteId,
      pubkey: pubkey ?? _author,
      createdAt: createdAt,
      kind: kind,
      tags: tags,
      content: '',
      sig: '',
    );

class _Sources {
  Event? saved;
  List<String> write = ['wss://write.one'];
  List<String> search = ['wss://search.one'];
  List<String> user = ['wss://user.one'];
  List<String> excluded = [];
  bool isReached = true;
  DateTime time = DateTime(2026);
  Completer<void>? gate;
  int savedReads = 0;
  int running = 0;
  int mostRunning = 0;
  final writeRequests = <String>[];
  final asked = <List<String>>[];
  final answers = <String, Event>{};

  late final finder = MissingEventFinder(
    loadSaved: (_) async {
      savedReads++;
      return saved;
    },
    ask: (reference, relays) async {
      asked.add(relays);
      running++;
      mostRunning = running > mostRunning ? running : mostRunning;
      await gate?.future;
      running--;
      final event = relays.map((r) => answers[r]).nonNulls.firstOrNull;
      return (isReached: isReached, event: event);
    },
    authorWriteRelays: (pubkey) async {
      writeRequests.add(pubkey);
      return write;
    },
    searchRelays: () => search,
    userRelays: () => user,
    excludedRelays: () async => excluded,
    now: () => time,
  );
}

EventReference _note({
  String? id,
  String? author,
  List<String> relays = const [],
}) =>
    EventReference(
      id: id ?? _noteId,
      isAddress: false,
      author: author ?? _author,
      relays: relays,
    );

class _Relay {
  _Relay._(this._server);

  static Future<_Relay> start([List<Event> events = const []]) async {
    final relay = _Relay._(
      await HttpServer.bind(InternetAddress.loopbackIPv4, 0),
    );
    relay._server.listen((request) async {
      final socket = await WebSocketTransformer.upgrade(request);
      relay.opened++;
      relay.open++;
      socket.listen(
        (data) {
          final message = jsonDecode(data as String) as List;
          if (message.first == 'REQ') {
            relay.requests++;
            for (final event in events) {
              socket.add(jsonEncode(['EVENT', message[1], event.toJson()]));
            }
            socket.add(jsonEncode(['EOSE', message[1]]));
          }
        },
        onDone: () => relay.open--,
      );
    });
    addTearDown(() => relay._server.close(force: true));
    return relay;
  }

  final HttpServer _server;
  int opened = 0;
  int open = 0;
  int requests = 0;

  String get url => 'ws://127.0.0.1:${_server.port}';
}

Future<void> _until(bool Function() condition) async {
  for (var i = 0; i < 100 && !condition(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
  expect(condition(), isTrue);
}

void main() {
  group('order of sources', () {
    test('a saved note is used without asking a relay', () async {
      final sources = _Sources()..saved = _event();

      expect((await sources.finder.find(_note()))?.id, _noteId);
      expect(sources.asked, isEmpty);
    });

    test('hints, write relays, search relays, then user relays', () async {
      final sources = _Sources();

      await sources.finder.find(_note(relays: ['wss://hint.one/']));

      expect(sources.asked, [
        ['wss://hint.one'],
        ['wss://write.one'],
        ['wss://search.one'],
        ['wss://user.one'],
      ]);
    });

    test('later sources are not used once the note is found', () async {
      final sources = _Sources()..answers['wss://hint.one'] = _event();

      final found = await sources.finder.find(
        _note(relays: ['wss://hint.one']),
      );

      expect(found?.id, _noteId);
      expect(sources.asked, hasLength(1));
      expect(sources.writeRequests, isEmpty);
    });

    test('hints and author come from the e and q tags of the quoting note',
        () async {
      final sources = _Sources();
      EventReference.fromTags([
        ['e', _noteId, 'wss://e.hint', 'mention'],
        ['q', _noteId, 'wss://q.hint', _author],
        ['p', _stranger, 'wss://p.hint'],
      ]).forEach(sources.finder.remember);

      await sources.finder.find(
        sources.finder.reference(_noteId, isAddress: false),
      );

      expect(sources.asked.first, ['wss://e.hint', 'wss://q.hint']);
      expect(sources.writeRequests, [_author]);
    });

    test('community relays are never asked', () async {
      final sources = _Sources()..excluded = ['wss://group.one/'];

      await sources.finder.find(
        _note(relays: ['wss://Group.one', 'wss://hint.one']),
      );

      expect(sources.asked.first, ['wss://hint.one']);
    });
  });

  test('at most 12 different relays are asked', () async {
    final sources = _Sources()
      ..write = [for (var i = 0; i < 9; i++) 'wss://write$i.one'];

    await sources.finder.find(
      _note(
        relays: [
          for (var i = 0; i < 5; i++) 'wss://hint$i.one',
          'wss://hint0.one/',
        ],
      ),
    );

    final asked = sources.asked.expand((e) => e).toList();
    expect(asked, hasLength(12));
    expect(asked.toSet(), hasLength(12));
    expect(asked, isNot(contains('wss://search.one')));
  });

  group('pause', () {
    test('a missing note is searched for again only after 10 minutes',
        () async {
      final sources = _Sources();
      await sources.finder.find(_note());
      final asked = sources.asked.length;

      sources.time = sources.time.add(const Duration(minutes: 9, seconds: 59));
      expect(sources.finder.isPaused(_note()), isTrue);
      await sources.finder.find(_note());
      expect(sources.asked, hasLength(asked));

      sources.time = sources.time.add(const Duration(seconds: 1));
      await sources.finder.find(_note());
      expect(sources.asked, hasLength(asked * 2));
    });

    test('nothing is paused when no relay could be reached', () async {
      final sources = _Sources()..isReached = false;

      await sources.finder.find(_note());

      expect(sources.finder.isPaused(_note()), isFalse);
    });
  });

  group('concurrent searches', () {
    test('the same note is searched for once', () async {
      final sources = _Sources()
        ..gate = Completer<void>()
        ..answers['wss://write.one'] = _event();

      final first = sources.finder.find(_note());
      final second = sources.finder.find(_note());
      expect(sources.finder.isSearching(_note()), isTrue);
      sources.gate!.complete();

      expect((await first)?.id, _noteId);
      expect((await second)?.id, _noteId);
      expect(sources.asked, hasLength(1));
      expect(sources.finder.isSearching(_note()), isFalse);
    });

    test('only a few run at once and the rest still finish', () async {
      final sources = _Sources();

      await Future.wait([
        for (var i = 10; i < 30; i++)
          sources.finder.find(_note(id: '$i'.padLeft(64, '0'))),
      ]);

      expect(sources.mostRunning, sources.finder.maxConcurrent);
      expect(sources.savedReads, 20);
    });
  });

  test('an answer that is not the requested event is ignored', () async {
    final note = _Sources()..answers['wss://write.one'] = _event(id: '2' * 64);
    expect(await note.finder.find(_note()), isNull);

    final reference = EventReference.fromAddress('30023:$_author:my:post')!;
    expect(reference.id, 'my:post');

    Event article({String? pubkey, int kind = 30023, String d = 'my:post'}) =>
        _event(
          pubkey: pubkey,
          kind: kind,
          tags: [
            ['d', d],
          ],
        );

    expect(reference.matches(article()), isTrue);
    expect(reference.matches(article(pubkey: _stranger)), isFalse);
    expect(reference.matches(article(kind: 30004)), isFalse);
    expect(reference.matches(article(d: 'post')), isFalse);
  });

  group('connections', () {
    late NostrCore main;
    late List<NostrCore> created;
    late TemporaryRelays relays;

    setUp(() {
      final db = NostrDB();
      main = NostrCore(db: db, loadRemoteCache: false);
      created = [];
      relays = TemporaryRelays(
        mainCore: () => main,
        createCore: () {
          final core = NostrCore(db: db, loadRemoteCache: false);
          created.add(core);
          return core;
        },
      );
      addTearDown(main.dispose);
    });

    test('an opened relay is closed and a relay in use stays open', () async {
      final inUse = await _Relay.start();
      final opened = await _Relay.start([_event()]);
      await main.connect(inUse.url);

      final answer = await relays.ask(_note(), [inUse.url, opened.url]);

      expect(answer.isReached, isTrue);
      expect(answer.event?.id, _noteId);
      await _until(() => opened.open == 0);
      expect(opened.opened, 1);
      expect(inUse.opened, 1);
      expect(inUse.open, 1);
      expect(main.activeRelays(), [inUse.url]);
      expect(created.single.relays(), isEmpty);
    });

    test('two searches share a connection until both are done', () async {
      final relay = await _Relay.start();

      await Future.wait([
        relays.ask(_note(), [relay.url]),
        relays.ask(_note(id: '3' * 64), [relay.url]),
      ]);

      expect(relay.requests, 2);
      expect(relay.opened, 1);
      await _until(() => relay.open == 0);
    });

    test('an unreachable relay is not reported as reached', () async {
      final answer = await relays.ask(_note(), ['ws://127.0.0.1:1']);

      expect(answer.isReached, isFalse);
      expect(answer.event, isNull);
      expect(created.single.relays(), isEmpty);
    });
  });
}
