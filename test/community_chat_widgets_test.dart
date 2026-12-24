import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/common/nostr_features/custom_emojis.dart';
import 'package:yakihonne/globals.dart';
import 'package:yakihonne/i18n/translations/translations.g.dart';
import 'package:yakihonne/logic/community_room_cubit/community_room_cubit.dart';
import 'package:yakihonne/logic/metadata_cubit/metadata_cubit.dart';
import 'package:yakihonne/logic/theme_cubit/theme_cubit.dart';
import 'package:yakihonne/models/community_models.dart';
import 'package:yakihonne/models/community_posts.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
import 'package:yakihonne/views/communities_view/widgets/chat/community_chat_list.dart';
import 'package:yakihonne/views/communities_view/widgets/chat/community_chat_rows.dart';
import 'package:yakihonne/views/communities_view/widgets/chat/community_composer_controller.dart';
import 'package:yakihonne/views/communities_view/widgets/chat/community_message_menu.dart';
import 'package:yakihonne/views/communities_view/widgets/chat/community_message_tile.dart';
import 'package:yakihonne/views/communities_view/widgets/community_chat_tab.dart';
import 'package:yakihonne/views/communities_view/widgets/community_composer.dart';

final _groupId = GroupId('g', 'wss://groups.example');
final _alice = 'a' * 64;
final _bob = 'b' * 64;
final _start = DateTime(2026, 12, 20, 10);

int _seconds(DateTime date) => date.millisecondsSinceEpoch ~/ 1000;

CommunityMessage _message(
  int id,
  String pubkey,
  DateTime date, {
  String? text,
  int kind = EventKind.CHAT_MESSAGE,
  List<List<String>> tags = const [],
  List<CommunityReaction> reactions = const [],
  String? parentId,
}) {
  final content = text ?? 'message $id';
  return CommunityMessage(
    event: Event(
      id: id.toRadixString(16).padLeft(64, '0'),
      pubkey: pubkey,
      createdAt: _seconds(date),
      kind: kind,
      content: content,
      tags: tags,
      sig: '',
    ),
    text: content,
    reactions: reactions,
    parentId: parentId,
  );
}

List<CommunityChatRow> _rows(
  List<CommunityMessage> oldestFirst, {
  List<CommunityPendingMessage> pending = const [],
  int? lastRead,
  String? me,
  DateTime? now,
}) =>
    buildCommunityChatRows(
      messages: oldestFirst.reversed.toList(),
      pending: pending,
      lastReadAtOpen: lastRead,
      me: me,
      now: now ?? _start,
    ).reversed.toList();

class _Metadata extends MetadataCubit {
  @override
  void requestMetadata(String pubkey) {}
}

class _Room extends Cubit<CommunityRoomState> implements CommunityRoomCubit {
  _Room(super.state);

  final List<String> calls = [];
  bool result = true;

  void set(CommunityRoomState state) => emit(state);

  @override
  Future<void> loadOlder() async => calls.add('older');

  @override
  Future<CommunityMessage?> loadMessage(String id) async =>
      state.messages.where((m) => m.event.id == id).firstOrNull;

  @override
  Future<void> send(
    String text, {
    CommunityMessage? parent,
    List<List<String>> extraTags = const [],
  }) async =>
      calls.add('send $text ${parent?.text}');

  @override
  Future<void> retry(CommunityPendingMessage message) async =>
      calls.add('retry ${message.localId}');

  @override
  void discard(CommunityPendingMessage message) =>
      calls.add('discard ${message.localId}');

  @override
  Future<bool> react(
    Event target,
    String emoji, {
    String? emojiCode,
    String? emojiUrl,
  }) async {
    calls.add('react $emoji');
    return result;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('rows', () {
    test('groups an author within five minutes', () {
      final rows = _rows([
        _message(1, _alice, _start),
        _message(2, _alice, _start.add(const Duration(minutes: 4))),
        _message(3, _alice, _start.add(const Duration(minutes: 10))),
        _message(4, _bob, _start.add(const Duration(minutes: 11))),
      ]).whereType<CommunityMessageRow>().toList();

      expect(rows.map((r) => r.isFirst), [true, false, true, true]);
      expect(rows.map((r) => r.isLast), [false, true, true, true]);
    });

    test('puts one divider before each day', () {
      final rows = _rows([
        _message(1, _alice, DateTime(2026, 12, 19, 23, 59)),
        _message(2, _alice, DateTime(2026, 12, 20, 0, 1)),
      ]);

      expect(rows.map((r) => r.runtimeType), [
        CommunityDayRow,
        CommunityMessageRow,
        CommunityDayRow,
        CommunityMessageRow,
      ]);
      expect((rows[3] as CommunityMessageRow).isFirst, isTrue);
    });

    test('marks the first unread message of somebody else once', () {
      final messages = [
        _message(1, _alice, _start),
        _message(2, _bob, _start.add(const Duration(minutes: 1))),
        _message(3, _alice, _start.add(const Duration(minutes: 2))),
        _message(4, _alice, _start.add(const Duration(minutes: 3))),
      ];
      final rows = _rows(messages, lastRead: _seconds(_start), me: _bob);

      expect(rows.whereType<CommunityNewMessagesRow>(), hasLength(1));
      final divider = rows.indexOf(const CommunityNewMessagesRow());
      expect(rows[divider + 1].id, messages[2].event.id);
      expect(_rows(messages, me: _bob), isNot(contains(isA<CommunityNewMessagesRow>())));
    });

    test('shows pending messages last and in today', () {
      final rows = _rows(
        [_message(1, _bob, _start)],
        me: _bob,
        now: _start.add(const Duration(days: 1)),
        pending: const [
          CommunityPendingMessage(
            localId: 0,
            text: 'first',
            status: CommunityPendingStatus.sending,
          ),
          CommunityPendingMessage(
            localId: 1,
            text: 'second',
            status: CommunityPendingStatus.failed,
          ),
        ],
      );

      expect(rows.map((r) => r.id), [
        'day-2026-12-20',
        '1'.padLeft(64, '0'),
        'day-2026-12-21',
        'pending-0',
        'pending-1',
      ]);
      expect((rows[4] as CommunityPendingRow).isFirst, isFalse);
    });

    test('a clock ahead of ours does not repeat a day', () {
      final rows = _rows(
        [
          _message(1, _alice, _start),
          _message(2, _alice, _start.add(const Duration(days: 1))),
        ],
        pending: const [
          CommunityPendingMessage(
            localId: 0,
            text: 'x',
            status: CommunityPendingStatus.sending,
          ),
        ],
      );
      expect(rows.map((r) => r.id).toSet(), hasLength(rows.length));
    });

    test('counts what is newer than the pivot, with its dividers', () {
      final messages = [
        _message(1, _alice, _start),
        _message(2, _alice, _start.add(const Duration(days: 1))),
      ];
      final rows = _rows(messages).reversed.toList();
      expect(newerCommunityRowsCount(rows, null), 0);
      expect(newerCommunityRowsCount(rows, messages[1]), 0);
      expect(newerCommunityRowsCount(rows, messages[0]), 2);
    });
  });

  group('composer text', () {
    final npub = Nip19.encodePubkey(_alice);

    test('sends mentions as npub and keeps similar names apart', () {
      final controller = CommunityComposerController();
      controller.value = const TextEditingValue(
        text: 'hi @an',
        selection: TextSelection.collapsed(offset: 6),
      );
      expect(controller.mentionQuery, 'an');
      controller.addMention(name: 'Ann', pubkey: _alice);
      expect(controller.text, 'hi @Ann ');
      expect(controller.mentionQuery, isNull);
      expect(controller.rawText, 'hi nostr:$npub ');

      controller.value = const TextEditingValue(text: '@Anna me@Ann @Ann, ok');
      expect(controller.rawText, '@Anna me@Ann nostr:$npub, ok');
    });

    test('two people with one name keep their own keys', () {
      final controller = CommunityComposerController();
      for (final pubkey in [_alice, _bob]) {
        final text = '${controller.text}@';
        controller.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        );
        controller.addMention(name: 'Sam', pubkey: pubkey);
      }
      expect(
        controller.rawText,
        'nostr:$npub nostr:${Nip19.encodePubkey(_bob)} ',
      );
    });

    test('tags only the custom emojis in the text and survives a draft', () {
      final controller = CommunityComposerController()
        ..addEmoji(const CustomEmoji('cat', 'https://example.org/cat.png'))
        ..addEmoji(const CustomEmoji('dog', 'https://example.org/dog.png'))
        ..text = 'look :cat:';
      const tags = [
        ['emoji', 'cat', 'https://example.org/cat.png'],
      ];
      expect(controller.emojiTags(), tags);
      final restored = CommunityComposerController(controller.draft);
      expect(restored.text, 'look :cat:');
      expect(restored.emojiTags(), tags);
    });
  });

  test('card values', () {
    final goal = _message(
      1,
      _alice,
      _start,
      kind: EventKind.ZAP_GOAL,
      tags: [
        ['amount', '250000000'],
      ],
    );
    expect(communityGoalSats(goal.event), BigInt.from(250000));
    final day = _message(
      2,
      _alice,
      _start,
      kind: EventKind.CALENDAR_DATE_EVENT,
      tags: [
        ['start', '2026-12-24'],
      ],
    );
    expect(communityEventStart(day.event), DateTime(2026, 12, 24));
  });

  group('widgets', () {
    late String me;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      localDatabaseRepository = LocalDatabaseRepository();
      themeCubit = ThemeCubit();
      nostrRepository = NostrDataRepository();
      metadataCubit = _Metadata();
      final keys = Keychain.generate();
      currentSigner = Bip340EventSigner(keys.private, keys.public);
      me = keys.public;
    });

    tearDown(() => currentSigner = null);

    CommunityRoomState stateOf(
      List<CommunityMessage> oldestFirst, {
      List<CommunityPendingMessage> pending = const [],
      CommunityMembership membership = CommunityMembership.member,
    }) =>
        CommunityRoomState(
          groupId: _groupId,
          status: CommunityRoomStatus.ready,
          membership: membership,
          messages: oldestFirst.reversed.toList(),
          pending: pending,
          isLoadingMessages: false,
          hasOlder: false,
        );

    Future<void> pump(WidgetTester tester, _Room room, {Widget? child}) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 700);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        TranslationProvider(
          child: BlocProvider<MetadataCubit>.value(
            value: metadataCubit,
            child: MaterialApp(
              theme: themeCubit.state.theme,
              home: BlocProvider<CommunityRoomCubit>.value(
                value: room,
                child: Scaffold(body: child ?? const CommunityChatTab()),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }

    testWidgets('a visitor sees messages but no composer', (tester) async {
      final room = _Room(
        stateOf(
          [
            _message(
              1,
              _alice,
              _start,
              reactions: [
                CommunityReaction(emoji: '🔥', pubkeys: {_bob}),
              ],
            ),
          ],
          membership: CommunityMembership.visitor,
        ),
      );
      await pump(tester, room);
      expect(find.text('message 1', findRichText: true), findsWidgets);
      expect(find.byType(CommunityComposer), findsNothing);
      await tester.tap(find.text('🔥'));
      await tester.pump();
      expect(room.calls.where((c) => c.startsWith('react')), isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a pending message can be retried and discarded',
        (tester) async {
      const failed = CommunityPendingMessage(
        localId: 3,
        text: 'lost',
        status: CommunityPendingStatus.failed,
      );
      final room = _Room(stateOf([], pending: const [failed]));
      await pump(tester, room);
      expect(find.text(t.cmNotSent), findsOneWidget);
      await tester.tap(find.text(t.cmNotSent));
      await tester.pumpAndSettle();
      await tester.tap(find.text(t.retry));
      await tester.pumpAndSettle();
      expect(room.calls, contains('retry 3'));

      room.set(
        stateOf(
          [],
          pending: [failed.withStatus(CommunityPendingStatus.sending)],
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text(t.cmNotSent), findsNothing);
      expect(
        tester
            .widget<AnimatedOpacity>(
              find
                  .descendant(
                    of: find.byType(CommunityPendingTile),
                    matching: find.byType(AnimatedOpacity),
                  )
                  .first,
            )
            .opacity,
        lessThan(1),
      );
    });

    testWidgets('sends at once and clears the field', (tester) async {
      final room = _Room(stateOf([_message(1, _alice, _start)]));
      await pump(tester, room);
      await tester.enterText(find.byType(TextField), 'hello');
      await tester.pump();
      await tester.tap(find.byIcon(LucideIcons.send));
      await tester.pump();
      expect(room.calls, contains('send hello null'));
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
    });

    testWidgets('the composer keeps the text when sending fails',
        (tester) async {
      await pump(
        tester,
        _Room(stateOf([])),
        child: CommunityComposer(hint: 'hint', onSend: (_, __) async => false),
      );
      await tester.enterText(find.byType(TextField), 'hello');
      await tester.pump();
      await tester.tap(find.byIcon(LucideIcons.send));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'hello',
      );
    });

    testWidgets('holding a message on a small screen fits and replies',
        (tester) async {
      final long = List.filled(400, 'word').join(' ');
      final room = _Room(
        stateOf([_message(1, _alice, _start, text: long)]),
      );
      await pump(tester, room);
      tester.view.physicalSize = const Size(320, 480);
      await tester.pumpAndSettle();
      await tester.longPressAt(
        tester.getRect(find.byType(CommunityChatList)).center,
      );
      await tester.pumpAndSettle();
      expect(find.byType(CommunityMessageMenu), findsOneWidget);
      final copy = tester.getRect(find.text(t.copyText));
      expect(copy.bottom, lessThan(480));
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Reply'));
      await tester.pumpAndSettle();
      expect(find.byIcon(LucideIcons.x), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'yes');
      await tester.pump();
      await tester.tap(find.byIcon(LucideIcons.send));
      await tester.pumpAndSettle();
      expect(room.calls, contains('send yes $long'));
      expect(find.byIcon(LucideIcons.x), findsNothing);
    });

    testWidgets('Enter sends and Shift+Enter does not', (tester) async {
      final room = _Room(stateOf([]));
      await pump(tester, room);
      await tester.enterText(find.byType(TextField), 'hello');
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pump();
      expect(room.calls.where((c) => c.startsWith('send')), isEmpty);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(room.calls.where((c) => c.startsWith('send')), hasLength(1));
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
    });

    testWidgets('a right click in a side pane opens the menu on the message',
        (tester) async {
      for (final author in [me, _alice]) {
        final room = _Room(stateOf([_message(1, author, _start, text: 'hey')]));
        await pump(
          tester,
          room,
          child: Align(
            alignment: Alignment.centerRight,
            child: SizedBox(
              width: 500,
              child: Builder(
                builder: (context) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    size: const Size(500, 800),
                  ),
                  child: CommunityChatTab(key: ValueKey(author)),
                ),
              ),
            ),
          ),
        );
        tester.view.physicalSize = const Size(1100, 800);
        await tester.pumpAndSettle();
        final message = find.text('hey', findRichText: true).first;
        final before = tester.getRect(message);
        await tester.tap(message, buttons: kSecondaryButton);
        await tester.pumpAndSettle();
        final after = tester.getRect(
          find
              .descendant(
                of: find.byType(CommunityMessageMenu),
                matching: find.text('hey', findRichText: true),
              )
              .first,
        );
        expect(after.left, moreOrLessEquals(before.left, epsilon: 1));
        expect(tester.getRect(find.text(t.copyText)).left, greaterThan(600));
        await tester.tapAt(const Offset(20, 20));
        await tester.pumpAndSettle();
      }
    });

    testWidgets('a wide window keeps the chat in a readable column',
        (tester) async {
      final room = _Room(
        stateOf([
          _message(1, _alice, _start, text: 'left'),
          _message(2, me, _start, text: 'right'),
        ]),
      );
      await pump(tester, room);
      tester.view.physicalSize = const Size(1600, 900);
      await tester.pumpAndSettle();
      final left = tester.getRect(find.text('left', findRichText: true).first);
      final right =
          tester.getRect(find.text('right', findRichText: true).first);
      final field = tester.getRect(find.byType(TextField));
      expect(left.left, greaterThan(430));
      expect(right.right, lessThan(1170));
      expect(field.width, lessThan(720));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a tap beside the message or its menu closes it',
        (tester) async {
      for (final author in [me, _alice]) {
        final room = _Room(stateOf([_message(1, author, _start, text: 'hey')]));
        await pump(tester, room, child: CommunityChatTab(key: ValueKey(author)));
        await tester.longPress(find.text('hey', findRichText: true).first);
        await tester.pumpAndSettle();
        expect(find.byType(CommunityMessageMenu), findsOneWidget);

        final copy = tester.getRect(find.text(t.copyText));
        final beside = author == me ? const Offset(120, 0) : const Offset(330, 0);
        await tester.tapAt(Offset(beside.dx, copy.center.dy));
        await tester.pumpAndSettle();
        expect(find.byType(CommunityMessageMenu), findsNothing);
      }
    });

    testWidgets('new messages do not move what is being read',
        (tester) async {
      final messages = [
        for (var i = 1; i <= 60; i++)
          _message(i, i.isEven ? _alice : me, _start.add(Duration(minutes: i))),
      ];
      final room = _Room(stateOf(messages));
      await pump(tester, room);
      expect(find.textContaining('message 60', findRichText: true), findsWidgets);

      await tester.drag(find.byType(CommunityChatList), const Offset(0, 900));
      await tester.pumpAndSettle();
      final tile = find.byType(CommunityMessageTile).at(2);
      final id = tester.widget<CommunityMessageTile>(tile).message.event.id;
      Finder same() => find.byWidgetPredicate(
            (w) => w is CommunityMessageTile && w.message.event.id == id,
          );
      final before = tester.getTopLeft(same()).dy;

      final more = [
        ...messages,
        for (var i = 61; i <= 63; i++)
          _message(i, _bob, _start.add(Duration(minutes: i))),
      ];
      room.set(stateOf(more));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(same()).dy, before);

      await tester.tap(find.byIcon(LucideIcons.chevronDown));
      await tester.pumpAndSettle();
      expect(find.textContaining('message 63', findRichText: true), findsWidgets);
      await tester.pumpAndSettle();
      final position = tester
          .state<ScrollableState>(
            find
                .descendant(
                  of: find.byType(CommunityChatList),
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .position;
      expect(position.minScrollExtent, 0);
      expect(position.pixels, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('opens a loaded message that is far away', (tester) async {
      final messages = [
        for (var i = 1; i <= 80; i++)
          _message(i, _alice, _start.add(Duration(minutes: i * 6))),
      ];
      final room = _Room(stateOf(messages));
      await pump(tester, room);
      final state = tester.state<CommunityChatListState>(
        find.byType(CommunityChatList),
      );
      final opening = state.openMessage(messages[4].event.id);
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await opening;
      expect(find.text('message 5', findRichText: true), findsWidgets);
      await tester.pumpAndSettle(const Duration(seconds: 2));
      expect(tester.takeException(), isNull);
    });
  });
}
