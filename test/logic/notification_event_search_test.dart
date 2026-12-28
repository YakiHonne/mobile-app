import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/core/nostr_core_repository.dart';
import 'package:nostr_core_enhanced/db/nostr_cache_manager.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:yakihonne/common/tracker/umami_tracker.dart';
import 'package:yakihonne/logic/single_event_cubit/single_event_cubit.dart';
import 'package:yakihonne/repositories/missing_event_finder.dart';
import 'package:yakihonne/utils/utils.dart';
import 'package:yakihonne/views/article_view/article_view.dart';
import 'package:yakihonne/views/note_view/note_view.dart';
import 'package:yakihonne/views/widgets/media_components/picture_view.dart';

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

class _Analytics extends Fake implements UmamiAnalytics {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

void main() {
  late _Db db;
  late List<RelayAnswer> answers;
  late List<EventReference> asked;

  setUp(() {
    umamiAnalytics = _Analytics();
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

  group('the page behind a notification', () {
    final parentId = '4' * 64;
    final address = '${EventKind.LONG_FORM}:$_author:slug';
    final articleTags = [
      ['d', 'slug'],
      ['title', 'Article'],
    ];

    Future<Widget?> open(
      WidgetTester tester,
      int kind,
      List<List<String>> tags, {
      Event? parent,
    }) async {
      if (parent != null) {
        answers = [(isReached: true, event: parent)];
      }
      Widget? page;
      var isDone = false;
      singleEventCubit
          .notificationPage(_event(kind: kind, tags: tags))
          .then((value) {
        page = value;
        isDone = true;
      });
      for (var i = 0; i < 60 && !isDone; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(isDone, isTrue);
      await tester.pump(const Duration(seconds: 2));
      return page;
    }

    String? noteId(Widget? page) => page is NoteView ? page.note.id : null;

    testWidgets('a comment opens the article it is about', (tester) async {
      final page = await open(
        tester,
        EventKind.COMMENT,
        [
          ['A', address],
          ['K', '${EventKind.LONG_FORM}'],
          ['a', address],
          ['e', '9' * 64],
          ['k', '${EventKind.LONG_FORM}'],
        ],
        parent: _event(
          id: parentId,
          kind: EventKind.LONG_FORM,
          tags: articleTags,
        ),
      );
      expect(page, isA<ArticleView>());
      expect(asked.single.isAddress, isTrue);
    });

    testWidgets('a reply to a comment opens that comment, not the root',
        (tester) async {
      final page = await open(
        tester,
        EventKind.COMMENT,
        [
          ['A', address],
          ['K', '${EventKind.LONG_FORM}'],
          ['e', parentId, 'wss://hint.one', _author],
          ['k', '${EventKind.COMMENT}'],
        ],
        parent: _event(id: parentId, kind: EventKind.COMMENT),
      );
      expect(noteId(page), parentId);
      expect(asked.single.author, _author);
      expect(asked.single.relays, contains('wss://hint.one'));
    });

    testWidgets('a comment on a picture opens the picture', (tester) async {
      final page = await open(
        tester,
        EventKind.COMMENT,
        [
          ['e', parentId],
        ],
        parent: _event(id: parentId, kind: EventKind.PICTURE),
      );
      expect(page, isA<PictureView>());
    });

    testWidgets('a comment opens itself when its parent is missing',
        (tester) async {
      final page = await open(tester, EventKind.COMMENT, [
        ['e', parentId],
      ]);
      expect(noteId(page), _id);
    });

    testWidgets('a comment on a website opens itself without a search',
        (tester) async {
      final page = await open(tester, EventKind.COMMENT, [
        ['I', 'https://example.com'],
        ['i', 'https://example.com'],
        ['k', 'web'],
      ]);
      expect(noteId(page), _id);
      expect(asked, isEmpty);
    });

    testWidgets('a nutzap opens the note that received it', (tester) async {
      final page = await open(
        tester,
        EventKind.CASHU_NUTZAP,
        [
          ['u', 'https://mint.one'],
          ['p', _author],
          ['e', parentId, 'wss://hint.one'],
        ],
        parent: _event(id: parentId),
      );
      expect(noteId(page), parentId);
    });

    testWidgets('a nutzap to a profile has no page', (tester) async {
      final page = await open(tester, EventKind.CASHU_NUTZAP, [
        ['p', _author],
      ]);
      expect(page, isNull);
      expect(asked, isEmpty);
    });

    testWidgets('a reaction still opens the last post it names',
        (tester) async {
      final page = await open(
        tester,
        EventKind.REACTION,
        [
          ['e', '9' * 64],
          ['e', parentId],
        ],
        parent: _event(id: parentId),
      );
      expect(noteId(page), parentId);
    });

    testWidgets('a reaction to a missing post has no page', (tester) async {
      final page = await open(tester, EventKind.REACTION, [
        ['e', parentId],
      ]);
      expect(page, isNull);
    });

    testWidgets('a note opens itself without a search', (tester) async {
      final page = await open(tester, EventKind.TEXT_NOTE, [
        ['e', parentId],
      ]);
      expect(noteId(page), _id);
      expect(asked, isEmpty);
    });
  });
}
