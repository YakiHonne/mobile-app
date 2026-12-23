import 'dart:io';
import 'dart:ui' as ui;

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
import 'package:yakihonne/globals.dart';
import 'package:yakihonne/i18n/translations/translations.g.dart';
import 'package:yakihonne/logic/community_room_cubit/community_room_cubit.dart';
import 'package:yakihonne/logic/manage_community_cubit/manage_community_cubit.dart';
import 'package:yakihonne/logic/metadata_cubit/metadata_cubit.dart';
import 'package:yakihonne/logic/theme_cubit/theme_cubit.dart';
import 'package:yakihonne/models/community_models.dart';
import 'package:yakihonne/repositories/communities_repository.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
import 'package:yakihonne/views/communities_view/manage_community_page.dart';

const _previews = String.fromEnvironment('previews');

final _groupId = GroupId('g', 'wss://relay.test');
final _alice = 'a' * 64;
final _bob = 'b' * 64;

class _Metadata extends MetadataCubit {
  @override
  void requestMetadata(String pubkey) {}

  @override
  Metadata? getMemoryMetadata(String pubkey) =>
      Metadata.empty(pubkey: pubkey).copyWith(name: 'Person ${pubkey[0]}');
}

class _Room extends Cubit<CommunityRoomState> implements CommunityRoomCubit {
  _Room(super.state);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Repository extends CommunitiesRepository {
  @override
  Future<List<CommunityInvite>?> loadInvites(GroupId groupId) async => const [
        CommunityInvite(code: 'g5wghdd9fual', createdAt: 1766480000),
        CommunityInvite(code: 'pp31kdm20sla', createdAt: 1766380000),
      ];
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
    communitiesRepository = _Repository();
    final keys = Keychain.generate();
    currentSigner = Bip340EventSigner(keys.private, keys.public);
    me = keys.public;
  });

  tearDown(() => currentSigner = null);

  GroupInfo info(List<List<String>> tags) => GroupInfo.fromEvent(
        Event(
          id: '1' * 64,
          pubkey: _alice,
          createdAt: 1,
          kind: EventKind.GROUP_METADATA,
          tags: [
            ['d', 'g'],
            ['name', 'Garden Club'],
            ['about', 'Seeds, soil and slow afternoons.'],
            ...tags,
          ],
          content: '',
          sig: '',
        ),
        _groupId.relay,
      )!;

  CommunityRoomState stateOf({
    String role = 'admin',
    List<List<String>> tags = const [
      ['closed'],
      ['restricted'],
    ],
  }) {
    final pinned = Event(
      id: '2' * 64,
      pubkey: _alice,
      createdAt: 1,
      kind: EventKind.CHAT_MESSAGE,
      tags: const [],
      content: 'Morning! The release is out',
      sig: '',
    );
    return CommunityRoomState(
      groupId: _groupId,
      status: CommunityRoomStatus.ready,
      membership: CommunityMembership.member,
      info: info(tags),
      admins: GroupAdmins(
        groupId: _groupId,
        admins: [
          GroupAdmin(me, [role]),
          GroupAdmin(_alice, const ['admin']),
        ],
      ),
      members: GroupMembers(groupId: _groupId, pubkeys: [me, _alice, _bob]),
      pins: [CommunityRoomState.pinOf(pinned), GroupPin('e', '3' * 64)],
      pinnedEvents: {CommunityRoomState.pinOf(pinned): pinned},
    );
  }

  Future<ManageCommunityCubit> pump(
    WidgetTester tester,
    CommunityRoomState state,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 780);
    addTearDown(tester.view.reset);
    final room = _Room(state);
    final cubit = ManageCommunityCubit(room: room);
    addTearDown(cubit.close);
    await tester.pumpWidget(
      TranslationProvider(
        child: MultiBlocProvider(
          providers: [
            BlocProvider<MetadataCubit>.value(value: metadataCubit),
            BlocProvider<ThemeCubit>.value(value: themeCubit),
          ],
          child: MaterialApp(
            theme: themeCubit.state.theme,
            home: MultiBlocProvider(
              providers: [
                BlocProvider<CommunityRoomCubit>.value(value: room),
                BlocProvider.value(value: cubit),
              ],
              child: const RepaintBoundary(child: ManageCommunityPage()),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return cubit;
  }

  Future<void> openTab(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(label).first);
    await tester.pumpAndSettle();
  }

  testWidgets('an admin gets every page and saves only after a change',
      (tester) async {
    final cubit = await pump(tester, stateOf());
    for (final label in [
      t.cmAccess,
      t.cmMembers,
      t.cmInvites,
      t.cmPins,
      t.cmDeleteCommunity,
    ]) {
      expect(find.text(label), findsWidgets);
    }
    TextButton save() => tester.widget<TextButton>(
          find.widgetWithText(TextButton, t.save),
        );
    expect(save().onPressed, isNull);
    await tester.enterText(find.byType(TextField).first, 'Seed Club');
    await tester.pumpAndSettle();
    expect(cubit.state.name, 'Seed Club');
    expect(save().onPressed, isNotNull);

    await openTab(tester, t.cmAccess);
    await tester.tap(find.text(t.cmPublic));
    await tester.pumpAndSettle();
    expect(cubit.state.isInviteOnly, isFalse);
    expect(save().onPressed, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a moderator sees no pins, no delete and fewer actions',
      (tester) async {
    await pump(tester, stateOf(role: 'moderator'));
    expect(find.text(t.cmPins), findsNothing);
    expect(find.text(t.cmDeleteCommunity), findsNothing);

    await openTab(tester, t.cmMembers);
    expect(find.byIcon(LucideIcons.ellipsis), findsOneWidget);
    await tester.tap(find.byIcon(LucideIcons.ellipsis));
    await tester.pumpAndSettle();
    expect(find.text(t.cmRemoveMember), findsOneWidget);
    expect(find.text(t.cmMakeAdmin), findsNothing);
  });

  testWidgets('invites are listed, and explained in a public community',
      (tester) async {
    await pump(tester, stateOf());
    await openTab(tester, t.cmInvites);
    expect(find.text('g5wghdd9fual'), findsOneWidget);
    expect(find.text(t.cmNewLink), findsOneWidget);

    await pump(tester, stateOf(tags: const []));
    await openTab(tester, t.cmInvites);
    expect(find.text(t.cmInvitesPublic), findsOneWidget);
    expect(find.text(t.cmNewLink), findsNothing);
  });

  testWidgets('a pin that is gone can still be removed', (tester) async {
    await pump(tester, stateOf());
    await openTab(tester, t.cmPins);
    expect(find.text(t.cmMessageGone), findsOneWidget);
    expect(find.text(t.unpin), findsNWidgets(2));
  });

  testWidgets('long labels scroll to the selected tab', (tester) async {
    await tester.runAsync(() => LocaleSettings.setLocale(AppLocale.ru));
    addTearDown(() => LocaleSettings.setLocale(AppLocale.en));
    for (final isFluid in [false, true]) {
      themeCubit.setFluidMode(isFluid);
      await pump(tester, stateOf());
      await openTab(tester, t.cmInvites);
      await openTab(tester, t.cmPins);
      expect(find.text(t.unpin), findsNWidgets(2));
      expect(tester.takeException(), isNull);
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
    for (final mode in [AppThemeMode.graphite, AppThemeMode.ivory]) {
      themeCubit.setTheme(
        mode: mode,
        primaryColor: themeCubit.state.primaryColor,
      );
      for (final isFluid in [false, true]) {
        themeCubit.setFluidMode(isFluid);
        await pump(tester, stateOf());
        for (final (i, label) in [
          null,
          t.cmAccess,
          t.cmMembers,
          t.cmInvites,
          t.cmPins,
        ].indexed) {
          if (label != null) {
            await openTab(tester, label);
          }
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byType(RepaintBoundary).first,
          );
          await tester.runAsync(() async {
            final image = await boundary.toImage();
            final data = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            await File('$_previews/${mode.name}-$isFluid-$i.png')
                .writeAsBytes(data!.buffer.asUint8List());
          });
        }
      }
    }
  });
}
