import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:nostr_core_enhanced/core/nostr_core_repository.dart';
import 'package:nostr_core_enhanced/db/nostr_cache_manager.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:yakihonne/common/nostr_features/event_queries.dart';
import 'package:yakihonne/logic/metadata_cubit/metadata_cubit.dart';
import 'package:yakihonne/logic/notes_events_cubit/notes_events_cubit.dart';
import 'package:yakihonne/logic/single_event_cubit/single_event_cubit.dart';
import 'package:yakihonne/logic/subscription_badge_cubit/subscription_badge_cubit.dart';
import 'package:yakihonne/logic/theme_cubit/theme_cubit.dart';
import 'package:yakihonne/models/detailed_note_model.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
import 'package:yakihonne/utils/utils.dart';
import 'package:yakihonne/views/widgets/note_stats.dart';

final _author = Keychain.generate();
final _reposter = Keychain.generate();

Event _sign(
  Keychain keys, {
  required int kind,
  required String content,
  List<List<String>> tags = const [],
}) {
  final event = Event.partial(
    pubkey: keys.public,
    createdAt: 1700000000,
    kind: kind,
    tags: tags,
    content: content,
  );
  event.sig = keys.sign(event.id);
  return event;
}

Event _note([String content = 'real note']) =>
    _sign(_author, kind: EventKind.TEXT_NOTE, content: content);

Event _repost(String content, {List<List<String>> tags = const []}) =>
    _sign(_reposter, kind: EventKind.REPOST, content: content, tags: tags);

String _changed(Event note, Map<String, dynamic> changes) =>
    jsonEncode({...note.toJson(), ...changes});

class _Db extends NostrDB {
  final saved = <Event>[];

  @override
  Future<void> saveEvent(Event event) async => saved.add(event);
}

class _ThemeCubit extends Cubit<ThemeState> implements ThemeCubit {
  _ThemeCubit()
      : super(ThemeState(
          textScaleFactor: 1,
          mode: AppThemeMode.graphite,
          isFluid: false,
          fluidCards: false,
          glassQuality: GlassQuality.minimal,
          theme: ThemeData.dark(),
          primaryColor: Colors.orange,
        ));

  @override
  bool get isDark => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MetadataCubit extends Cubit<MetadataState> implements MetadataCubit {
  _MetadataCubit() : super(const MetadataState());

  @override
  void requestMetadata(String pubkey) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SingleEventCubit extends Cubit<SingleEventState>
    implements SingleEventCubit {
  _SingleEventCubit()
      : super(const SingleEventState(
          refresh: false,
          sealedNotes: {},
          pollStats: {},
          events: {},
        ));

  final asked = <String>[];

  void deliver(Event event) => emit(state.copyWith(events: {event.id: event}));

  @override
  void addReferenceHints(List<List<String>> tags) {}

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #getEvent) {
      asked.add(invocation.positionalArguments.first as String);
      return Future<Event?>.value();
    }
    if (invocation.memberName == #getProviderEvent) {
      return null;
    }
    return super.noSuchMethod(invocation);
  }
}

class _BadgeCubit extends Cubit<SubscriptionBadgeState>
    implements SubscriptionBadgeCubit {
  _BadgeCubit() : super(const SubscriptionBadgeState());

  @override
  Future<void> fetchPlan(String pubkey) async {}
}

void main() {
  group('repostedEvent', () {
    test('returns a signed note that the repost points to', () {
      final note = _note();
      final repost = _repost(note.toJsonString(), tags: [
        ['e', note.id],
      ]);
      expect(repostedEvent(repost)?.id, note.id);
      expect(RepostModel.fromEvent(repost).getRepostedEvent()?.id, note.id);
    });

    test('accepts special characters and no e tag', () {
      final note = _note('emoji 👩‍👩‍👧 "quotes" \\ \n مرحبا');
      expect(repostedEvent(_repost(note.toJsonString()))?.id, note.id);
    });

    test('refuses a changed note, and the model uses the same check', () {
      final note = _note();
      for (final changes in <Map<String, dynamic>>[
        {'content': 'forged'},
        {'pubkey': _reposter.public},
        {'created_at': 1},
        {'kind': EventKind.LONG_FORM},
        {
          'tags': [
            ['p', _reposter.public],
          ],
        },
        {'sig': ''},
        {'sig': null},
        {'sig': 'a' * 128},
        {'id': 'b' * 64},
      ]) {
        final repost = _repost(_changed(note, changes), tags: [
          ['e', note.id],
        ]);
        expect(repostedEvent(repost), isNull, reason: '$changes');
        expect(RepostModel.fromEvent(repost).getRepostedEvent(), isNull);
      }
    });

    test('refuses a forged note with its own matching ID', () {
      final forged = Event.partial(
        pubkey: _author.public,
        createdAt: 1700000000,
        content: 'forged',
      );
      forged.sig = _reposter.sign(forged.id);
      final repost = _repost(forged.toJsonString(), tags: [
        ['e', forged.id],
      ]);
      expect(repostedEvent(repost), isNull);
    });

    test('refuses a signed note other than the one in the tag', () {
      final repost = _repost(_note('other').toJsonString(), tags: [
        ['e', _note().id],
      ]);
      expect(repostedEvent(repost), isNull);
    });

    test('accepts an article that matches the address', () {
      final article = _sign(
        _author,
        kind: EventKind.LONG_FORM,
        content: 'article',
        tags: [
          ['d', 'slug'],
        ],
      );
      Event repost(String slug) => _sign(
            _reposter,
            kind: EventKind.GENERIC_REPOST,
            content: article.toJsonString(),
            tags: [
              ['a', '${EventKind.LONG_FORM}:${_author.public}:$slug'],
            ],
          );
      expect(repostedEvent(repost('slug'))?.id, article.id);
      expect(repostedEvent(repost('another')), isNull);
    });

    test('returns null without throwing for unreadable content', () {
      for (final content in ['', 'text', '[]', 'null', '{}', '{"id":1}']) {
        expect(repostedEvent(_repost(content)), isNull, reason: content);
      }
    });
  });

  group('the repost card', () {
    late _Db db;
    late _SingleEventCubit single;

    setUp(() {
      db = _Db();
      nostrRepository = NostrDataRepository();
      nc = NostrCore(db: db, loadRemoteCache: false);
      singleEventCubit = single = _SingleEventCubit();
      themeCubit = _ThemeCubit();
      metadataCubit = _MetadataCubit();
      notesEventsCubit = NotesEventsCubit();
      subscriptionBadgeCubit = _BadgeCubit();
    });

    Future<void> finish(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(minutes: 1));
    }

    Future<void> pump(WidgetTester tester, Event repost) async {
      await tester.pumpWidget(
        TranslationProvider(
          child: MultiBlocProvider(
            providers: [
              BlocProvider<SingleEventCubit>.value(value: single),
              BlocProvider<ThemeCubit>.value(value: themeCubit),
              BlocProvider<MetadataCubit>.value(value: metadataCubit),
              BlocProvider<SubscriptionBadgeCubit>.value(
                value: subscriptionBadgeCubit,
              ),
              BlocProvider<NotesEventsCubit>.value(value: notesEventsCubit),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: RepostNoteContainer(event: repost),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('never shows or saves a forged note, and looks up the real one',
        (tester) async {
      final note = _note();
      await pump(
        tester,
        _repost(_changed(note, {'content': 'forged'}), tags: [
          ['e', note.id],
        ]),
      );
      expect(find.textContaining('forged', findRichText: true), findsNothing);
      expect(find.byType(DetailedNoteContainer), findsNothing);
      expect(find.text(t.postNotFound.capitalizeFirst()), findsOneWidget);
      expect(db.saved, isEmpty);
      expect(single.asked, [note.id]);

      single.deliver(note.copyWith(content: 'forged'));
      await tester.pump();
      await tester.pump();
      expect(find.byType(DetailedNoteContainer), findsNothing);
      expect(find.text(t.postNotFound.capitalizeFirst()), findsOneWidget);

      single.deliver(note);
      await tester.pump();
      await tester.pump();
      final card = tester.widget<DetailedNoteContainer>(
        find.byType(DetailedNoteContainer),
      );
      expect(card.note.content, 'real note');
      await finish(tester);
    });

    testWidgets('shows nothing for a forged note without a tag',
        (tester) async {
      await pump(tester, _repost(_changed(_note(), {'content': 'forged'})));
      expect(find.byType(DetailedNoteContainer), findsNothing);
      expect(db.saved, isEmpty);
      expect(single.asked, isEmpty);
    });

    testWidgets('shows and saves a signed note without a lookup',
        (tester) async {
      final note = _note();
      await pump(
        tester,
        _repost(note.toJsonString(), tags: [
          ['e', note.id],
        ]),
      );
      final card = tester.widget<DetailedNoteContainer>(
        find.byType(DetailedNoteContainer),
      );
      expect(card.note.id, note.id);
      expect(db.saved.single.id, note.id);
      expect(single.asked, isEmpty);
      await finish(tester);
    });
  });
}
