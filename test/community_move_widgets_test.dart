import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/services/group_move_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/logic/community_move_cubit/community_move_cubit.dart';
import 'package:yakihonne/logic/community_room_cubit/community_room_cubit.dart';
import 'package:yakihonne/logic/metadata_cubit/metadata_cubit.dart';
import 'package:yakihonne/logic/subscriber_community_cubit/subscriber_community_cubit.dart';
import 'package:yakihonne/logic/theme_cubit/theme_cubit.dart';
import 'package:yakihonne/models/community_models.dart';
import 'package:yakihonne/repositories/communities_repository.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
import 'package:yakihonne/utils/utils.dart';
import 'package:yakihonne/views/communities_view/community_page.dart';
import 'package:yakihonne/views/communities_view/widgets/community_common.dart';
import 'package:yakihonne/views/communities_view/widgets/community_move_card.dart';

const _previews = String.fromEnvironment('previews');

final _admin = 'd' * 64;
final _from = GroupId('g', 'wss://old.relay.test');
final _to = GroupId('g', 'wss://groups.new-relay.test');

class _Metadata extends MetadataCubit {
  _Metadata() {
    emit(
      state.copyWith(
        metadataCache: {
          _admin: Metadata.empty(pubkey: _admin).copyWith(name: 'Lina'),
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
  GroupId get groupId => state.groupId;

  @override
  Future<void> open() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Subscriber extends Cubit<SubscriberCommunityState>
    implements SubscriberCommunityCubit {
  _Subscriber()
      : super(
          const SubscriberCommunityState(
            stage: SubscriberStage.notForSubscribers,
          ),
        );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Move extends Cubit<CommunityMoveState> implements CommunityMoveCubit {
  _Move(super.state);

  int ignored = 0;
  int switched = 0;

  @override
  Future<void> ignore() async {
    ignored++;
    emit(const CommunityMoveState());
  }

  @override
  Future<CommunitySwitchStatus?> switchTo(GroupMove move) async {
    switched++;
    return null;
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
    communitiesRepository = CommunitiesRepository(followed: () => []);
    currentSigner = null;
  });

  GroupMove moveOf({bool isByAdmin = true}) => GroupMove(
        from: _from,
        to: _to,
        name: 'Garden Club',
        admins: isByAdmin ? [_admin] : const [],
        followed: isByAdmin ? const [] : [_admin, 'e' * 64],
      );

  Future<_Move> pump(
    WidgetTester tester,
    CommunityRoomStatus status, {
    GroupMove? move,
    Widget child = const CommunityPageContent(),
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 780);
    addTearDown(tester.view.reset);
    final cubit = _Move(CommunityMoveState(move: move ?? moveOf()));
    addTearDown(cubit.close);
    await tester.pumpWidget(
      TranslationProvider(
        child: MultiBlocProvider(
          key: UniqueKey(),
          providers: [
            BlocProvider<MetadataCubit>.value(value: metadataCubit),
            BlocProvider<ThemeCubit>.value(value: themeCubit),
            BlocProvider<SubscriberCommunityCubit>(
              create: (_) => _Subscriber(),
            ),
            BlocProvider<CommunityRoomCubit>(
              create: (_) => _Room(
                CommunityRoomState(
                  groupId: _from,
                  savedName: 'Garden Club',
                  status: status,
                  isLoadingMessages: false,
                  membership: CommunityMembership.member,
                ),
              ),
            ),
            BlocProvider<CommunityMoveCubit>.value(value: cubit),
          ],
          child: Sizer(
            builder: (_, __, ___) => MaterialApp(
              theme: themeCubit.state.theme,
              home: RepaintBoundary(child: Scaffold(body: child)),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 500));
    return cubit;
  }

  testWidgets('the notice shows wherever the community may be gone',
      (tester) async {
    for (final isFluid in [false, true]) {
      themeCubit.setFluidMode(isFluid);
      for (final status in [
        CommunityRoomStatus.unreachable,
        CommunityRoomStatus.notFound,
        CommunityRoomStatus.locked,
        CommunityRoomStatus.ready,
      ]) {
        final cubit = await pump(tester, status);
        expect(find.text(t.cmMoveTitle), findsOneWidget, reason: '$status');
        expect(
          find.text(t.cmMoveByAdmin(name: 'Lina', relay: _to.host)),
          findsOneWidget,
        );
        if (status == CommunityRoomStatus.ready) {
          expect(
            tester.getRect(find.byType(CommunityMoveCard)).bottom,
            lessThanOrEqualTo(
              tester.getRect(find.byType(CommunityTabs)).top + 20,
            ),
          );
        }

        await tester.tap(find.text(t.cmMoveIgnore));
        await tester.pump();
        await tester.pump();
        expect(cubit.ignored, 1);
        expect(find.text(t.cmMoveTitle), findsNothing);
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('the header fits taller letters and larger text', (tester) async {
    for (final isFluid in [false, true]) {
      themeCubit.setFluidMode(isFluid);
      for (final scale in [1.0, 1.15, 1.5]) {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pump(tester, CommunityRoomStatus.notFound);
        expect(tester.takeException(), isNull, reason: '$isFluid $scale');
        expect(find.text('Garden Club'), findsOneWidget);
      }
    }
  });

  testWidgets('names people I follow when no admin moved', (tester) async {
    await pump(
      tester,
      CommunityRoomStatus.unreachable,
      move: moveOf(isByAdmin: false),
    );
    expect(
      find.text(t.cmMoveByFollowed(name: 'Lina', relay: _to.host)),
      findsOneWidget,
    );
  });

  testWidgets('switching asks first', (tester) async {
    final cubit = await pump(tester, CommunityRoomStatus.unreachable);
    await tester.tap(find.text(t.cmMoveSwitch));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(t.cmMoveWarning), findsOneWidget);
    await tester.tap(find.text(t.cmNotNow));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(cubit.switched, 0);

    await tester.tap(find.text(t.cmMoveSwitch));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text(t.cmMoveSwitch).last);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(cubit.switched, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fits in every language', (tester) async {
    for (final locale in AppLocale.values) {
      await tester.runAsync(() => LocaleSettings.setLocale(locale));
      await pump(tester, CommunityRoomStatus.unreachable);
      expect(tester.takeException(), isNull, reason: locale.languageCode);
    }
    await tester.runAsync(() => LocaleSettings.setLocale(AppLocale.en));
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
      'offline': (CommunityRoomStatus.unreachable, const CommunityPageContent()),
      'ready': (CommunityRoomStatus.ready, const CommunityPageContent()),
      'sheet': (
        CommunityRoomStatus.ready,
        Align(
          alignment: Alignment.bottomCenter,
          child: CommunityMoveSheet(move: moveOf()),
        ),
      ),
    };
    for (final mode in [AppThemeMode.graphite, AppThemeMode.ivory]) {
      for (final isFluid in [false, true]) {
        themeCubit.setTheme(
          mode: mode,
          primaryColor: themeCubit.state.primaryColor,
        );
        themeCubit.setFluidMode(isFluid);
        for (final view in views.entries) {
          await pump(tester, view.value.$1, child: view.value.$2);
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find
                .descendant(
                  of: find.byType(MaterialApp),
                  matching: find.byWidgetPredicate(
                    (w) => w is RepaintBoundary && w.child is Scaffold,
                  ),
                )
                .first,
          );
          await tester.runAsync(() async {
            final image = await boundary.toImage();
            final data = await image.toByteData(format: ui.ImageByteFormat.png);
            await File('$_previews/${mode.name}-$isFluid-${view.key}.png')
                .writeAsBytes(data!.buffer.asUint8List());
          });
        }
      }
    }
  });
}
