import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/common/nostr_features/zap_goals.dart';
import 'package:yakihonne/globals.dart';
import 'package:yakihonne/i18n/translations/translations.g.dart';
import 'package:yakihonne/logic/community_events_cubit/community_events_cubit.dart';
import 'package:yakihonne/logic/community_room_cubit/community_goals.dart';
import 'package:yakihonne/logic/community_room_cubit/community_room_cubit.dart';
import 'package:yakihonne/logic/metadata_cubit/metadata_cubit.dart';
import 'package:yakihonne/logic/subscription_cubit/subscription_cubit.dart';
import 'package:yakihonne/logic/theme_cubit/theme_cubit.dart';
import 'package:yakihonne/models/community_models.dart';
import 'package:yakihonne/models/community_posts.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
import 'package:yakihonne/views/communities_view/widgets/chat/community_message_menu.dart';
import 'package:yakihonne/views/communities_view/widgets/community_chat_tab.dart';
import 'package:yakihonne/views/communities_view/widgets/community_composer.dart';
import 'package:yakihonne/views/communities_view/widgets/community_events_tab.dart';
import 'package:yakihonne/views/communities_view/widgets/posts/community_post_sheets.dart';
import 'package:yakihonne/views/communities_view/widgets/posts/new_community_event_sheet.dart';
import 'package:yakihonne/views/communities_view/widgets/posts/new_community_goal_sheet.dart';
import 'package:yakihonne/views/communities_view/widgets/posts/new_community_poll_sheet.dart';
import 'package:yakihonne/views/widgets/zap_goal_view.dart';

const _previews = String.fromEnvironment('previews');

final _groupId = GroupId('g', 'wss://groups.example');
final _bob = 'b' * 64;
int _lastId = 0;

Event _event(
  int kind, {
  String content = '',
  List<List<String>> tags = const [],
}) =>
    Event(
      id: (++_lastId).toRadixString(16).padLeft(64, '0'),
      pubkey: _bob,
      createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      kind: kind,
      content: content,
      tags: tags,
      sig: '',
    );

Event _poll({bool isMultiple = false, DateTime? endsAt}) => _event(
      EventKind.NIP88_POLL,
      content: 'Which relay?',
      tags: [
        ['option', 'x', 'Pyramid'],
        ['option', 'y', 'Strfry'],
        ['polltype', if (isMultiple) 'multiplechoice' else 'singlechoice'],
        if (endsAt != null)
          ['endsAt', '${endsAt.millisecondsSinceEpoch ~/ 1000}'],
      ],
    );

Event _meetup(int days, {String title = 'Builders call'}) => _event(
      EventKind.CALENDAR_TIME_EVENT,
      content: 'Demos and open questions.',
      tags: [
        ['d', title],
        ['title', title],
        [
          'start',
          '${DateTime.now().add(Duration(days: days)).millisecondsSinceEpoch ~/ 1000}',
        ],
        ['location', 'Online'],
      ],
    );

GroupInfo _info(List<int>? kinds) => GroupInfo.fromEvent(
      Event(
        id: 'e' * 64,
        pubkey: 'f' * 64,
        createdAt: 1,
        kind: EventKind.GROUP_METADATA,
        content: '',
        tags: [
          ['d', 'g'],
          ['name', 'Garden Club'],
          if (kinds != null) ['supported_kinds', for (final k in kinds) '$k'],
        ],
        sig: '',
      ),
      _groupId.relay,
    )!;

class _Metadata extends MetadataCubit {
  @override
  void requestMetadata(String pubkey) {}

  void set(Metadata metadata) => emit(
        state.copyWith(metadataCache: {metadata.pubkey: metadata}),
      );
}

class _Events extends Cubit<CommunityEventsState>
    implements CommunityEventsCubit {
  _Events(super.state);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Room extends Cubit<CommunityRoomState> implements CommunityRoomCubit {
  _Room(super.state, {CommunityGoals? goals})
      : goals = goals ??
            CommunityGoals(
              groupId: _groupId,
              source: (_, __) => const Stream.empty(),
            );

  @override
  final CommunityGoals goals;
  final List<String> calls = [];
  GroupSendStatus status = GroupSendStatus.accepted;

  GroupSendResult _result(String call) {
    calls.add(call);
    return GroupSendResult(
      status,
      Nip29Builder.groupEvent(_groupId, kind: EventKind.CHAT_MESSAGE),
      event: _event(EventKind.CHAT_MESSAGE),
    );
  }

  @override
  Future<GroupSendResult?> vote(Event poll, Iterable<String> options) async =>
      _result('vote ${options.join(',')}');

  @override
  Future<GroupSendResult?> answer(Event event, CommunityRsvp answer) async =>
      _result('answer ${answer.status}');

  @override
  Future<GroupSendResult?> createPoll({
    required String question,
    required List<String> options,
    bool isMultiple = false,
    DateTime? endsAt,
  }) async =>
      _result('poll $question ${options.join(',')} $isMultiple '
          '${endsAt != null}');

  @override
  Future<GroupSendResult?> createEvent({
    required String title,
    required DateTime start,
    String location = '',
    String details = '',
  }) async =>
      _result('event $title $location');

  @override
  Future<CommunityMessage> loadPost(Event event) async {
    calls.add('load');
    return messageOf(event);
  }

  @override
  CommunityMessage messageOf(Event event) => CommunityMessage(event: event);

  @override
  Future<void> loadOlder() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late String me;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    localDatabaseRepository = LocalDatabaseRepository();
    themeCubit = ThemeCubit();
    nostrRepository = NostrDataRepository();
    metadataCubit = _Metadata();
    subscriptionCubit = SubscriptionCubit();
    final keys = Keychain.generate();
    currentSigner = Bip340EventSigner(keys.private, keys.public);
    me = keys.public;
  });

  tearDown(() => currentSigner = null);

  CommunityRoomState stateOf(
    List<CommunityMessage> messages, {
    CommunityMembership membership = CommunityMembership.member,
    List<int>? kinds,
    List<Event> pinned = const [],
  }) =>
      CommunityRoomState(
        groupId: _groupId,
        status: CommunityRoomStatus.ready,
        info: _info(kinds),
        membership: membership,
        messages: messages,
        pins: [for (final e in pinned) CommunityRoomState.pinOf(e)],
        pinnedEvents: {
          for (final e in pinned) CommunityRoomState.pinOf(e): e,
        },
        isLoadingMessages: false,
        hasOlder: false,
      );

  Future<void> pump(
    WidgetTester tester,
    _Room room, {
    Widget? child,
    ThemeData? theme,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      TranslationProvider(
        child: BlocProvider<MetadataCubit>.value(
          value: metadataCubit,
          child: MaterialApp(
            theme: theme ?? themeCubit.state.theme,
            home: BlocProvider<CommunityRoomCubit>.value(
              value: room,
              child: Scaffold(body: child ?? const CommunityChatTab()),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
  }

  group('the + menu', () {
    testWidgets('offers media, poll, event and zap goal to members',
        (tester) async {
      await pump(tester, _Room(stateOf([])));
      await tester.tap(find.byTooltip(t.cmPstAdd));
      await tester.pumpAndSettle();
      for (final label in [t.cmPstMedia, t.cmPoll, t.cmEvent, t.cmZapGoal]) {
        expect(find.text(label), findsOneWidget);
      }
      await tester.tap(find.text(t.cmPoll));
      await tester.pumpAndSettle();
      expect(find.byType(NewCommunityPollSheet), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('hides kinds the community does not accept', (tester) async {
      await pump(tester, _Room(stateOf([], kinds: [9, 1068])));
      await tester.tap(find.byTooltip(t.cmPstAdd));
      await tester.pumpAndSettle();
      expect(find.text(t.cmPoll), findsOneWidget);
      expect(find.text(t.cmEvent), findsNothing);
      expect(find.text(t.cmZapGoal), findsNothing);
    });

    testWidgets('is not there when nothing can be created', (tester) async {
      await pump(tester, _Room(stateOf([], kinds: [9])));
      expect(find.byType(CommunityComposer), findsOneWidget);
      expect(find.byTooltip(t.cmPstAdd), findsNothing);
    });

    testWidgets('is not there for visitors', (tester) async {
      final room = _Room(
        stateOf([], membership: CommunityMembership.visitor),
      );
      await pump(tester, room);
      expect(find.byTooltip(t.cmPstAdd), findsNothing);
      final context = tester.element(find.byType(CommunityChatTab));
      expect(
        communityPostActions(context, room.state, onOpen: (_) {}),
        isEmpty,
      );
    });
  });

  group('polls', () {
    testWidgets('one tap votes, my own answer is not sent again',
        (tester) async {
      final room = _Room(
        stateOf([
          CommunityMessage(
            event: _poll(endsAt: DateTime.now().add(const Duration(hours: 5))),
            votes: {
              me: const {'x'},
              _bob: const {'x'},
              'c' * 64: const {'y'},
            },
          ),
        ]),
      );
      await pump(tester, room);
      expect(find.text('67%'), findsOneWidget);
      expect(find.text('33%'), findsOneWidget);
      expect(find.textContaining(t.votesNumber(number: '3')), findsOneWidget);
      await tester.tap(find.text('Pyramid'));
      await tester.pumpAndSettle();
      expect(room.calls, isEmpty);
      await tester.tap(find.text('Strfry'));
      await tester.pumpAndSettle();
      expect(room.calls, ['vote y']);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('several answers are sent together', (tester) async {
      final room = _Room(
        stateOf([CommunityMessage(event: _poll(isMultiple: true))]),
      );
      await pump(tester, room);
      expect(find.text(t.cmPstVote), findsNothing);
      await tester.tap(find.text('Pyramid'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Strfry'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(t.cmPstVote));
      await tester.pumpAndSettle();
      expect(room.calls, ['vote x,y']);
    });

    testWidgets('visitors and ended polls only show results', (tester) async {
      for (final room in [
        _Room(
          stateOf(
            [CommunityMessage(event: _poll())],
            membership: CommunityMembership.visitor,
          ),
        ),
        _Room(
          stateOf([CommunityMessage(event: _poll(endsAt: DateTime(2026)))]),
        ),
      ]) {
        await pump(tester, room);
        await tester.tap(find.text('Pyramid'), warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(room.calls, isEmpty);
      }
      expect(find.textContaining(t.cmPstEnded), findsOneWidget);
    });

    testWidgets('holding a poll opens the message menu', (tester) async {
      final room = _Room(stateOf([CommunityMessage(event: _poll())]));
      await pump(tester, room);
      await tester.longPress(find.text('Pyramid'));
      await tester.pumpAndSettle();
      expect(find.byType(CommunityMessageMenu), findsOneWidget);
      expect(room.calls, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the form needs a question and two different options',
        (tester) async {
      final room = _Room(stateOf([]));
      await pump(
        tester,
        room,
        child: Builder(
          builder: (context) => TextButton(
            onPressed: () => unawaited(
              showNewCommunityPost(context, NewCommunityPollSheet(room: room)),
            ),
            child: const Text('open'),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'Which?');
      await tester.enterText(fields.at(1), 'A');
      await tester.enterText(fields.at(2), 'A');
      await tester.pump();
      await tester.tap(find.text(t.cmPstPostPoll));
      await tester.pumpAndSettle();
      expect(room.calls, isEmpty);

      await tester.enterText(fields.at(2), 'B');
      await tester.pump();
      await tester.tap(find.text(t.cmPstPostPoll));
      await tester.pumpAndSettle();
      expect(room.calls, ['poll Which? A,B false true']);
      expect(find.byType(NewCommunityPollSheet), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('events', () {
    testWidgets('answering an upcoming event', (tester) async {
      final room = _Room(
        stateOf([
          CommunityMessage(
            event: _meetup(3),
            answers: {
              me: CommunityRsvp.going,
              _bob: CommunityRsvp.going,
              'c' * 64: CommunityRsvp.declined,
            },
          ),
        ]),
      );
      await pump(tester, room);
      expect(find.text(t.cmPstGoingCount(number: '2')), findsOneWidget);
      await tester.tap(find.text(t.cmPstGoing));
      await tester.pumpAndSettle();
      expect(room.calls, isEmpty);
      await tester.tap(find.text(t.cmPstCantGo));
      await tester.pumpAndSettle();
      expect(room.calls, ['answer declined']);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the tab lists upcoming first and past without answers',
        (tester) async {
      await pump(
        tester,
        _Room(stateOf([])),
        child: BlocProvider<CommunityEventsCubit>(
          create: (_) => _Events(
            CommunityEventsState(
              isLoading: false,
              events: [
                CommunityMessage(event: _meetup(-3, title: 'Old call')),
                CommunityMessage(event: _meetup(3)),
              ],
            ),
          ),
          child: const CommunityEventsList(topInset: 0),
        ),
      );
      double top(String text) => tester.getTopLeft(find.text(text)).dy;
      expect(top(t.cmPstUpcoming), lessThan(top('Builders call')));
      expect(top('Builders call'), lessThan(top(t.cmPstPast)));
      expect(top(t.cmPstPast), lessThan(top('Old call')));
      expect(find.text(t.cmPstMaybe), findsOneWidget);
      expect(find.text(t.cmPstNewEvent), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the form posts with a suggested time', (tester) async {
      final room = _Room(stateOf([]));
      await pump(tester, room, child: NewCommunityEventSheet(room: room));
      await tester.enterText(find.byType(TextField).at(0), 'Meetup');
      await tester.enterText(find.byType(TextField).at(1), 'Online');
      await tester.pump();
      room.status = GroupSendStatus.accepted;
      await tester.tap(find.text(t.cmPstPostEvent));
      await tester.pump();
      expect(room.calls, ['event Meetup Online']);
    });

    testWidgets('the time is chosen in a sheet', (tester) async {
      final room = _Room(stateOf([]));
      await pump(tester, room, child: NewCommunityEventSheet(room: room));
      await tester.tap(find.byIcon(LucideIcons.clock));
      await tester.pumpAndSettle();
      expect(find.byType(CupertinoDatePicker), findsOneWidget);
      tester
          .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker))
          .onDateTimeChanged(DateTime(2030, 1, 1, 18, 30));
      await tester.tap(find.text(t.tourDone));
      await tester.pumpAndSettle();
      expect(find.text('6:30 PM'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('zap goals', () {
    testWidgets('the amount is grouped while typing and read as sats',
        (tester) async {
      final room = _Room(stateOf([]));
      await pump(tester, room, child: NewCommunityGoalSheet(room: room));
      final field = find.byType(TextField).first;
      final controller = tester.widget<TextField>(field).controller!;
      await tester.enterText(field, '0250000');
      expect(controller.text, '250,000');
      expect(find.text(t.zapGoalUpgrade), findsNothing);

      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: '2950,000',
          selection: TextSelection.collapsed(offset: 2),
        ),
      );
      await tester.pump();
      expect(controller.text, '2,950,000');
      expect(controller.selection.baseOffset, 3);
      expect(find.text(t.zapGoalUpgrade), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    late Event goal;
    late CommunityGoals goals;

    setUp(() async {
      final owner = Keychain.generate();
      goal = (await Event.genEvent(
        signer: Bip340EventSigner(owner.private, owner.public),
        kind: EventKind.ZAP_GOAL,
        content: 'Relay hosting for 2027',
        tags: [
          ['amount', '100000'],
          ['relays', 'wss://public.example'],
        ],
      ))!;
      (metadataCubit as _Metadata).set(
        Metadata.empty(pubkey: owner.public)
            .copyWith(lud16: 'owner@wallet.example'),
      );
      goals = CommunityGoals(
        groupId: _groupId,
        source: (_, __) => Stream.value(ZapGoalProgress(21000, {_bob: 21000})),
      );
    });

    testWidgets('shows progress and the contribute button', (tester) async {
      final room = _Room(
        stateOf([CommunityMessage(event: goal)]),
        goals: goals,
      );
      await pump(tester, room);
      expect(find.text('21%'), findsOneWidget);
      expect(
        find.text(t.zapGoalTally(received: '21', target: '100')),
        findsOneWidget,
      );
      expect(find.byType(ZapGoalSupporters), findsOneWidget);
      expect(find.text(t.contributeZapGoal), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a pinned goal that is not in the chat opens in a sheet',
        (tester) async {
      final closed = _event(
        EventKind.ZAP_GOAL,
        content: 'Closed goal',
        tags: [
          ['amount', '1000'],
          ['closed_at', '1700000000'],
        ],
      );
      final room = _Room(
        stateOf([], pinned: [closed, goal]),
        goals: goals,
      );
      await pump(tester, room);
      expect(find.text('Closed goal', findRichText: true), findsNothing);
      await tester.tap(find.byIcon(LucideIcons.zap).first);
      await tester.pumpAndSettle();
      expect(find.byType(CommunityPostSheet), findsOneWidget);
      expect(find.text('21%'), findsOneWidget);
      expect(room.calls, ['load']);
    });
  });

  testWidgets('cards and forms fit in every theme, in glass and in Arabic',
      (tester) async {
    addTearDown(() => LocaleSettings.setLocaleSync(AppLocale.en));
    await tester.runAsync(() => LocaleSettings.setLocale(AppLocale.ar));
    final messages = [
      CommunityMessage(event: _poll(isMultiple: true), votes: {
        _bob: const {'x'},
      }),
      CommunityMessage(
        event: _meetup(3),
        answers: {_bob: CommunityRsvp.going},
      ),
      CommunityMessage(
        event: _event(
          EventKind.ZAP_GOAL,
          content: 'Goal without a signature',
          tags: [
            ['amount', '250000000'],
          ],
        ),
      ),
    ];
    for (final isGlass in [false, true]) {
      for (final mode in AppThemeMode.values) {
        themeCubit
          ..setTheme(mode: mode, primaryColor: themeCubit.state.primaryColor)
          ..setFluidMode(isGlass);
        LocaleSettings.setLocaleSync(
          mode == AppThemeMode.neige ? AppLocale.ar : AppLocale.en,
        );
        final room = _Room(stateOf(messages));
        await pump(tester, room);
        expect(tester.takeException(), isNull, reason: '$mode $isGlass');
        for (final sheet in [
          NewCommunityPollSheet(room: room),
          NewCommunityEventSheet(room: room),
          NewCommunityGoalSheet(room: room),
        ]) {
          await pump(tester, room, child: sheet);
          expect(tester.takeException(), isNull, reason: '$sheet $mode');
        }
      }
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('previews', skip: _previews.isEmpty, (tester) async {
    await tester.runAsync(() async {
      Future<void> load(String family, String path) async {
        final bytes = await File(path).readAsBytes();
        await (FontLoader(family)
              ..addFont(Future.value(ByteData.sublistView(bytes))))
            .load();
      }

      await load('DMSans', 'assets/fonts/DMSans-Medium.ttf');
      await load(
        'packages/lucide_icons_flutter/Lucide',
        Platform.environment['LUCIDE']!,
      );
    });
    for (final mode in [AppThemeMode.graphite, AppThemeMode.ivory]) {
      for (final isGlass in [false, true]) {
        themeCubit
          ..setTheme(mode: mode, primaryColor: themeCubit.state.primaryColor)
          ..setFluidMode(isGlass);
        final room = _Room(stateOf([]));
        final sheets = <String, (Widget, List<String>)>{
          'poll-empty': (NewCommunityPollSheet(room: room), []),
          'poll-filled': (
            NewCommunityPollSheet(room: room),
            ['Where should we meet next month?', 'The park', 'Bitcoin Embassy'],
          ),
          'event-filled': (
            NewCommunityEventSheet(room: room),
            ['Monthly meetup', 'Bitcoin Embassy', 'Bring a friend.'],
          ),
          'goal-empty': (NewCommunityGoalSheet(room: room), []),
          'goal-filled': (
            NewCommunityGoalSheet(room: room),
            ['250000', 'Relay hosting for 2027'],
          ),
        };
        for (final sheet in sheets.entries) {
          final (view, texts) = sheet.value;
          await pump(
            tester,
            room,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: KeyedSubtree(key: UniqueKey(), child: view),
            ),
          );
          for (final (index, text) in texts.indexed) {
            await tester.enterText(find.byType(TextField).at(index), text);
          }
          await tester.pump(const Duration(milliseconds: 300));
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byType(RepaintBoundary).first,
          );
          await tester.runAsync(() async {
            final image = await boundary.toImage();
            final data = await image.toByteData(format: ui.ImageByteFormat.png);
            await File('$_previews/${mode.name}-$isGlass-${sheet.key}.png')
                .writeAsBytes(data!.buffer.asUint8List());
          });
        }
      }
    }
  });
}
