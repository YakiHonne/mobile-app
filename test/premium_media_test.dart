import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/models/relay_info.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:yakihonne/globals.dart';
import 'package:yakihonne/i18n/translations/translations.g.dart';
import 'package:yakihonne/logic/notes_events_cubit/notes_events_cubit.dart';
import 'package:yakihonne/models/picture_model.dart';
import 'package:yakihonne/models/video_model.dart';
import 'package:yakihonne/repositories/premium_media.dart';
import 'package:yakihonne/views/widgets/premium_mark.dart';

const _premium = 'wss://premium.test';
const _normal = 'wss://normal.test';
const _down = 'wss://down.test';

final _creator = 'a' * 64;
final _other = 'b' * 64;

void main() {
  late List<List<String>> sentTo;
  late List<List<String>> askedRelays;
  late List<int?> askedUntil;
  late List<bool> sendAnswers;
  late int lookups;

  var id = 0;
  Event event(
    int createdAt, {
    int kind = EventKind.PICTURE,
    String? pubkey,
    List<List<String>> tags = PremiumMedia.tags,
  }) =>
      Event(
        id: (++id).toRadixString(16).padLeft(64, '0'),
        pubkey: pubkey ?? _creator,
        createdAt: createdAt,
        kind: kind,
        tags: [
          ['imeta', 'url https://file.test/$id.jpg', 'm image/jpeg'],
          ...tags,
        ],
        content: '',
        sig: '',
      );

  PremiumMedia build({
    List<String> relays = const [_premium, _normal, _down],
    bool hasPlans = true,
    List<List<Event>> pages = const [],
  }) {
    final left = [...pages];
    return PremiumMedia(
      infoOf: (relay) async {
        lookups++;
        return relay == _down
            ? null
            : RelayInfo.fromJson(
                {
                  'name': relay,
                  'supported_nips': [1, 11, if (relay == _premium) 63],
                },
                relay.replaceFirst('wss', 'https'),
                relay,
              );
      },
      writeRelaysOf: (_) async => relays,
      hasPlans: () async => hasPlans,
      fetch: ({
        required creators,
        required relays,
        required limit,
        until,
      }) async {
        askedRelays.add(relays);
        askedUntil.add(until);
        return left.isEmpty ? [] : left.removeAt(0);
      },
      send: (event, relays) async {
        sentTo.add(relays);
        return sendAnswers.removeAt(0);
      },
      retryDelay: Duration.zero,
    );
  }

  setUp(() {
    sentTo = [];
    askedRelays = [];
    askedUntil = [];
    sendAnswers = [true];
    lookups = 0;
    final keys = Keychain.generate();
    currentSigner = Bip340EventSigner(keys.private, keys.public);
  });

  tearDown(() => currentSigner = null);

  group('publishing', () {
    test('goes only to write relays that say they are premium', () async {
      expect(await build().publishRelays(), [_premium]);
    });

    test('is not offered without plans, a premium relay or an account',
        () async {
      expect(await build(hasPlans: false).publishRelays(), isEmpty);
      expect(await build(relays: [_normal, _down]).publishRelays(), isEmpty);
      currentSigner = null;
      expect(await build().publishRelays(), isEmpty);
    });

    test('never sends without a relay or without both tags', () async {
      final media = build();
      expect(await media.publish(event(1), const []), isFalse);
      expect(
        await media.publish(
          event(1, tags: const [
            ['nip63'],
          ]),
          const [_premium],
        ),
        isFalse,
      );
      expect(sentTo, isEmpty);
    });

    test('tries once more, on the same relays', () async {
      sendAnswers = [false, true];
      expect(await build().publish(event(1), const [_premium]), isTrue);
      expect(sentTo, [
        [_premium],
        [_premium],
      ]);

      sentTo.clear();
      sendAnswers = [false, false];
      expect(await build().publish(event(1), const [_premium]), isFalse);
      expect(sentTo, hasLength(2));
    });
  });

  group('reading', () {
    test('keeps premium media of the asked creators, newest first', () async {
      final media = build(pages: [
        [
          event(10),
          event(30, kind: EventKind.VIDEO_VERTICAL),
          event(20, tags: const []),
          event(25, pubkey: _other),
          event(5, kind: EventKind.TEXT_NOTE),
        ],
      ]);
      final page = await media.load([_creator]);
      expect(page.events.map((e) => e.createdAt), [30, 10]);
      expect(page.cursor, 4);
      expect(page.isLast, isFalse);
      expect(askedRelays.single, [_premium, _down]);
    });

    test('looks past pages without premium posts', () async {
      final media = build(pages: [
        [event(30, tags: const [])],
        [event(20)],
      ]);
      final page = await media.load([_creator]);
      expect(page.events.single.createdAt, 20);
      expect(askedUntil, [null, 29]);
    });

    test('ends when the relays have nothing more', () async {
      final page = await build().load([_creator], until: 7);
      expect(page.isLast, isTrue);
      expect(page.cursor, 7);
      expect((await build().load(const [])).isLast, isTrue);
    });

    test('remembers what a relay supports, but asks a silent one again',
        () async {
      final media = build();
      await media.load([_creator]);
      expect(lookups, 3);
      await media.load([_creator]);
      expect(lookups, 4);
    });
  });

  test('a repost never carries the content of a premium post', () {
    expect(NotesEventsCubit.repostContentOf(PremiumMedia.tags, '{}'), '');
    expect(
      NotesEventsCubit.repostContentOf(const [
        ['t', 'art'],
      ], '{}'),
      '{}',
    );
  });

  test('models know when a post is premium', () {
    expect(PictureModel.fromEvent(event(1)).isPremium, isTrue);
    expect(PictureModel.fromEvent(event(1, tags: const [])).isPremium, isFalse);
    final video =
        VideoModel.fromEvent(event(1, kind: EventKind.VIDEO_HORIZONTAL));
    expect(video.isPremium, isTrue);
    expect(VideoModel.fromJson(video.toJson()).isPremium, isTrue);
  });

  testWidgets('only premium tiles carry the mark', (tester) async {
    Future<void> pump({required bool isPremium}) => tester.pumpWidget(
          TranslationProvider(
            child: MaterialApp(
              home: Center(
                child: SizedBox.square(
                  dimension: 100,
                  child: PremiumMarkedTile(
                    isPremium: isPremium,
                    child: const Text('tile'),
                  ),
                ),
              ),
            ),
          ),
        );

    await pump(isPremium: true);
    expect(find.byType(PremiumMark), findsOneWidget);
    await pump(isPremium: false);
    expect(find.byType(PremiumMark), findsNothing);
    expect(find.text('tile'), findsOneWidget);
  });
}
