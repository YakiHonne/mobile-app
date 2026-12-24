import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/logic/community_move_cubit/community_move_cubit.dart';
import 'package:yakihonne/logic/community_room_cubit/community_room_cubit.dart';
import 'package:yakihonne/logic/metadata_cubit/metadata_cubit.dart';
import 'package:yakihonne/logic/subscriber_community_cubit/subscriber_community_cubit.dart';
import 'package:yakihonne/logic/theme_cubit/theme_cubit.dart';
import 'package:yakihonne/models/community_models.dart';
import 'package:yakihonne/models/creator_plans.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
import 'package:yakihonne/repositories/subscriber_communities_repository.dart';
import 'package:yakihonne/utils/utils.dart';
import 'package:yakihonne/views/communities_view/community_page.dart';
import 'package:yakihonne/views/communities_view/widgets/community_chat_tab.dart';
import 'package:yakihonne/views/communities_view/widgets/community_common.dart';
import 'package:yakihonne/views/communities_view/widgets/community_join_bar.dart';
import 'package:yakihonne/views/communities_view/widgets/subscribers/subscriber_locked_view.dart';
import 'package:yakihonne/views/communities_view/widgets/subscribers/subscribers_access_option.dart';
import 'package:yakihonne/views/communities_view/widgets/subscribers/subscription_ended_bar.dart';
import 'package:yakihonne/views/creator_subscribe_view/creator_included_communities.dart';

import 'support/fake_subscriber_api.dart';

const _previews = String.fromEnvironment('previews');

final _creator = 'd' * 64;
final _groupId = GroupId('g', 'wss://relay.test');

class _Metadata extends MetadataCubit {
  _Metadata() {
    emit(
      state.copyWith(
        metadataCache: {
          _creator: Metadata.empty(pubkey: _creator)
              .copyWith(name: 'Lina', lud16: 'lina@example.com'),
        },
      ),
    );
  }

  @override
  void requestMetadata(String pubkey) {}
}

class _Room extends Cubit<CommunityRoomState> implements CommunityRoomCubit {
  _Room(super.state);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Move extends Cubit<CommunityMoveState> implements CommunityMoveCubit {
  _Move() : super(const CommunityMoveState());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Subscriber extends Cubit<SubscriberCommunityState>
    implements SubscriberCommunityCubit {
  _Subscriber(super.state);

  int joins = 0;

  @override
  Future<SubscriberJoinResult> join() async {
    joins++;
    return SubscriberJoinResult.stopped;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    localDatabaseRepository = LocalDatabaseRepository();
    themeCubit = ThemeCubit();
    nostrRepository = NostrDataRepository();
    metadataCubit = _Metadata();
    currentSigner = null;
  });

  SubscriberCommunityState stateOf(
    SubscriberStage stage, {
    SubscriberConnection connection = SubscriberConnection.connected,
    bool isCheckingPayment = false,
    SubscriberJoinStep step = SubscriberJoinStep.subscription,
  }) =>
      SubscriberCommunityState(
        stage: stage,
        connection: connection,
        isCheckingPayment: isCheckingPayment,
        joinStep: step,
        plans: CreatorPlans(
          plansEvent(_creator, extra: [
            ['method', 'fiat', 'Fiat', 'fiat'],
            ['price', 'fiat', 'p2', 'Yearly', '99', 'year'],
            ['currency', 'fiat', 'USD'],
          ]),
        ),
      );

  Future<_Subscriber> pump(
    WidgetTester tester,
    SubscriberCommunityState state,
    Widget child,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 780);
    addTearDown(tester.view.reset);
    final cubit = _Subscriber(state);
    addTearDown(cubit.close);
    await tester.pumpWidget(
      TranslationProvider(
        child: MultiBlocProvider(
          providers: [
            BlocProvider<MetadataCubit>.value(value: metadataCubit),
            BlocProvider<ThemeCubit>.value(value: themeCubit),
            BlocProvider<SubscriberCommunityCubit>.value(value: cubit),
          ],
          child: MaterialApp(
            theme: themeCubit.state.theme,
            home: RepaintBoundary(child: Scaffold(body: child)),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 500));
    return cubit;
  }

  final locked = SubscriberLockedView(groupId: _groupId, name: 'Studio');

  testWidgets('prices, with a way to connect', (tester) async {
    await pump(
      tester,
      stateOf(
        SubscriberStage.notSubscribed,
        connection: SubscriberConnection.notConnected,
      ),
      locked,
    );
    expect(find.text(t.cmSubLockedTitle(name: 'Lina')), findsOneWidget);
    expect(find.text('Monthly'), findsOneWidget);
    expect(find.text('Yearly'), findsNothing);
    expect(find.text(t.cmSubConnectHint), findsOneWidget);
    expect(find.text(t.cmSubCheckingPayment), findsNothing);

    await tester.tap(find.text('Fiat').first, warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Yearly'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('prices stay while a payment is checked', (tester) async {
    await pump(
      tester,
      stateOf(SubscriberStage.notSubscribed, isCheckingPayment: true),
      locked,
    );
    expect(find.text(t.cmSubCheckingPayment), findsOneWidget);
    expect(find.text('Monthly'), findsOneWidget);
    expect(find.text(t.cmSubConnectHint), findsNothing);
  });

  testWidgets('no prices', (tester) async {
    await pump(tester, stateOf(SubscriberStage.noPrices), locked);
    expect(find.text(t.cmSubNoPrices), findsOneWidget);
  });

  testWidgets('subscribed can join', (tester) async {
    final cubit =
        await pump(tester, stateOf(SubscriberStage.subscribed), locked);
    await tester.tap(find.text(t.cmSubJoin(name: 'Studio')));
    await tester.pump();
    expect(cubit.joins, 1);
  });

  testWidgets('joining shows three steps', (tester) async {
    await pump(
      tester,
      stateOf(SubscriberStage.joining, step: SubscriberJoinStep.invite),
      locked,
    );
    expect(find.text(t.cmSubStepSubscription), findsOneWidget);
    expect(find.text(t.cmSubStepInvite), findsOneWidget);
    expect(find.text(t.cmSubStepJoin), findsOneWidget);
  });

  testWidgets('on the list', (tester) async {
    await pump(tester, stateOf(SubscriberStage.waiting), locked);
    expect(find.text(t.cmSubWaitingTitle), findsOneWidget);
    expect(find.text(t.cmSubWaitingDesc(name: 'Lina')), findsOneWidget);
  });

  testWidgets('the ended bar has a date only when it is known', (tester) async {
    final cubit = await pump(
      tester,
      stateOf(SubscriberStage.ended).withEndedAt(DateTime(2026, 12, 20)),
      const Column(children: [SubscriptionEndedBar()]),
    );
    expect(find.textContaining('Dec 20, 2026'), findsOneWidget);
    expect(find.text(t.cmSubRenew), findsOneWidget);

    cubit.emit(cubit.state.withEndedAt(null));
    await tester.pump();
    await tester.pump();
    expect(find.text(t.cmSubEnded(name: 'Lina')), findsOneWidget);

    cubit.emit(stateOf(SubscriberStage.member));
    await tester.pump();
    await tester.pump();
    expect(find.text(t.cmSubRenew), findsNothing);
  });

  testWidgets('what is included', (tester) async {
    await pump(
      tester,
      stateOf(SubscriberStage.notSubscribed),
      CreatorIncludedCommunities(
        communities: [_groupId, GroupId('hidden', 'wss://relay.test')],
        loadInfo: (groupId) async => groupId == _groupId
            ? GroupInfo.fromEvent(
                Event(
                  id: '1' * 64,
                  pubkey: 'a' * 64,
                  createdAt: 1,
                  kind: 39000,
                  tags: [
                    ['d', 'g'],
                    ['name', "Lina's Studio"],
                  ],
                  content: '',
                  sig: '',
                ),
                _groupId.relay,
              )
            : null,
      ),
    );
    await tester.pump();
    expect(find.text(t.cmSubIncludedPosts), findsOneWidget);
    expect(find.text("Lina's Studio"), findsOneWidget);
    expect(find.text('hidden'), findsOneWidget);

    await pump(
      tester,
      stateOf(SubscriberStage.notSubscribed),
      const CreatorIncludedCommunities(communities: []),
    );
    expect(find.text(t.cmSubIncluded), findsNothing);
  });

  testWidgets('the create option explains what is missing', (tester) async {
    var selected = 0;
    var retried = 0;
    Widget option(OwnPlansStatus? status) => SubscribersAccessOption(
          isSelected: false,
          ownPlans: status,
          onSelected: () => selected++,
          onRetry: () => retried++,
        );

    await pump(
      tester,
      stateOf(SubscriberStage.member),
      option(OwnPlansStatus.none),
    );
    expect(find.text(t.cmSubNeedsPlans), findsOneWidget);
    await tester.tap(find.text(t.cmSubType));
    expect((selected, retried), (0, 1));

    await pump(
      tester,
      stateOf(SubscriberStage.member),
      option(OwnPlansStatus.loaded),
    );
    expect(find.text(t.cmSubNeedsPlans), findsNothing);
    await tester.tap(find.text(t.cmSubType));
    expect((selected, retried), (1, 1));
  });

  Widget page(CommunityRoomStatus status, {bool isMember = false}) =>
      BlocProvider<CommunityRoomCubit>(
        create: (_) => _Room(
          CommunityRoomState(
            groupId: _groupId,
            savedName: 'Studio',
            status: status,
            isLoadingMessages: false,
            membership: isMember
                ? CommunityMembership.member
                : CommunityMembership.visitor,
          ),
        ),
        child: BlocProvider<CommunityMoveCubit>(
          create: (_) => _Move(),
          child: const CommunityPageContent(),
        ),
      );

  testWidgets('the page picks the right view', (tester) async {
    for (final isFluid in [false, true]) {
      themeCubit.setFluidMode(isFluid);
      final cubit = await pump(
        tester,
        const SubscriberCommunityState(),
        page(CommunityRoomStatus.locked),
      );
      expect(find.byType(SubscriberLockedView), findsOneWidget);
      expect(find.byType(CommunityJoinBar), findsNothing);
      expect(find.text(t.cmOnlyMembers), findsNothing);

      cubit.emit(
        const SubscriberCommunityState(
          stage: SubscriberStage.notForSubscribers,
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.byType(SubscriberLockedView), findsNothing);
      expect(find.byType(CommunityJoinBar), findsOneWidget);
      expect(find.text(t.cmOnlyMembers), findsOneWidget);

      cubit.emit(stateOf(SubscriberStage.subscribed));
      await tester.pump();
      await tester.pump();
      expect(find.text(t.cmSubJoin(name: 'Studio')), findsOneWidget);
      expect(find.text(t.cmSubOnly), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a member sees the chat below the ended bar', (tester) async {
    for (final isFluid in [false, true]) {
      themeCubit.setFluidMode(isFluid);
      await pump(
        tester,
        stateOf(SubscriberStage.ended),
        Sizer(
          builder: (_, __, ___) =>
              page(CommunityRoomStatus.ready, isMember: true),
        ),
      );
      expect(find.text(t.cmSubRenew), findsOneWidget);
      expect(find.byType(CommunityChatTab), findsOneWidget);
      expect(
        tester.getTopLeft(find.byType(CommunityTabs)).dy,
        greaterThanOrEqualTo(
          tester.getBottomLeft(find.byType(SubscriptionEndedBar)).dy,
        ),
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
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
    final views = {
      'prices': (
        stateOf(
          SubscriberStage.notSubscribed,
          connection: SubscriberConnection.notConnected,
          isCheckingPayment: true,
        ),
        locked,
      ),
      'subscribed': (stateOf(SubscriberStage.subscribed), locked),
      'joining': (
        stateOf(SubscriberStage.joining, step: SubscriberJoinStep.invite),
        locked,
      ),
      'ended': (
        stateOf(SubscriberStage.ended).withEndedAt(DateTime(2026, 12, 20)),
        Column(
          children: [
            const SubscriptionEndedBar(),
            Padding(
              padding: const EdgeInsets.all(kDefaultPadding),
              child: CreatorIncludedCommunities(
                communities: [_groupId],
                loadInfo: (_) async => null,
              ),
            ),
            SubscribersAccessOption(
              isSelected: false,
              ownPlans: OwnPlansStatus.none,
              onSelected: () {},
              onRetry: () {},
            ),
          ],
        ),
      ),
    };
    for (final mode in [AppThemeMode.graphite, AppThemeMode.ivory]) {
      for (final isFluid in [false, true]) {
        themeCubit.setFluidMode(isFluid);
        themeCubit.setTheme(
          mode: mode,
          primaryColor: themeCubit.state.primaryColor,
        );
        for (final view in views.entries) {
          final (state, child) = view.value;
          await pump(tester, state, child);
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byType(RepaintBoundary).first,
          );
          await tester.runAsync(() async {
            final image = await boundary.toImage();
            final data = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            await File('$_previews/${mode.name}-$isFluid-${view.key}.png')
                .writeAsBytes(data!.buffer.asUint8List());
          });
        }
      }
    }
  });
}
