import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/services/group_move_service.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/logic/community_move_cubit/community_move_cubit.dart';
import 'package:yakihonne/logic/community_room_cubit/community_room_cubit.dart';
import 'package:yakihonne/logic/create_community_cubit/create_community_cubit.dart';
import 'package:yakihonne/logic/manage_community_cubit/manage_community_cubit.dart';
import 'package:yakihonne/logic/metadata_cubit/metadata_cubit.dart';
import 'package:yakihonne/logic/subscriber_community_cubit/subscriber_community_cubit.dart';
import 'package:yakihonne/logic/theme_cubit/theme_cubit.dart';
import 'package:yakihonne/main.dart';
import 'package:yakihonne/models/community_models.dart';
import 'package:yakihonne/repositories/communities_repository.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
import 'package:yakihonne/utils/utils.dart';
import 'package:yakihonne/views/communities_view/community_info_page.dart';
import 'package:yakihonne/views/communities_view/community_page.dart';
import 'package:yakihonne/views/communities_view/create_community_page.dart';
import 'package:yakihonne/views/communities_view/manage_community_page.dart';
import 'package:yakihonne/views/communities_view/new_community_thread_page.dart';

const _previews = String.fromEnvironment('previews');
const _lucide = String.fromEnvironment('lucide');

final _groupId = GroupId('g', 'wss://relay.test');
final _alice = 'a' * 64;
final _bob = 'b' * 64;

const _sizes = {
  'small-phone': Size(320, 568),
  'phone': Size(390, 844),
  'pane': Size(520, 800),
  'tablet': Size(1024, 1366),
};

class _Metadata extends MetadataCubit {
  @override
  void requestMetadata(String pubkey) {}

  @override
  Metadata? getMemoryMetadata(String pubkey) => Metadata.empty(pubkey: pubkey)
      .copyWith(name: 'Alexandria Montgomery ${pubkey[0]}');
}

class _Room extends Cubit<CommunityRoomState> implements CommunityRoomCubit {
  _Room(super.state);

  @override
  GroupId get groupId => state.groupId;

  @override
  Future<CommunityMessage?> loadMessage(String id) async =>
      state.messages.where((m) => m.event.id == id).firstOrNull;

  @override
  Future<void> loadOlder() async {}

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

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Create extends Cubit<CreateCommunityState>
    implements CreateCommunityCubit {
  _Create(super.state);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Repository extends CommunitiesRepository {
  _Repository() : super(followed: () => []);

  @override
  Future<List<CommunityInvite>?> loadInvites(GroupId groupId) async => const [
        CommunityInvite(code: 'g5wghdd9fual', createdAt: 1766480000),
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

  Event event(
    int id,
    String pubkey,
    int kind,
    String content, [
    List<List<String>> tags = const [],
  ]) =>
      Event(
        id: '$id'.padLeft(64, '0'),
        pubkey: pubkey,
        createdAt: 1766480000 + id,
        kind: kind,
        tags: tags,
        content: content,
        sig: '',
      );

  CommunityMessage message(
    int id,
    String pubkey,
    String text, {
    String? parentId,
    List<CommunityReaction> reactions = const [],
  }) =>
      CommunityMessage(
        event: event(id, pubkey, EventKind.CHAT_MESSAGE, text),
        text: text,
        parentId: parentId,
        reactions: reactions,
      );

  CommunityRoomState room({
    CommunityRoomStatus status = CommunityRoomStatus.ready,
    CommunityMembership membership = CommunityMembership.member,
    bool isClosed = false,
  }) {
    final pinned =
        event(9, _alice, EventKind.CHAT_MESSAGE, 'Morning! The release is out');
    return CommunityRoomState(
      groupId: _groupId,
      status: status,
      membership: membership,
      isLoadingMessages: false,
      hasOlder: false,
      info: GroupInfo.fromEvent(
        event(8, _alice, EventKind.GROUP_METADATA, '', [
          ['d', 'g'],
          ['name', 'Garden Club of the Northern Valleys'],
          ['about', 'Seeds, soil and slow afternoons. ' * 4],
          if (isClosed) ...[
            ['closed'],
            ['restricted'],
          ],
        ]),
        _groupId.relay,
      ),
      admins: GroupAdmins(
        groupId: _groupId,
        admins: [
          if (membership == CommunityMembership.member)
            GroupAdmin(me, const ['admin']),
          GroupAdmin(_alice, const ['admin']),
        ],
      ),
      members: GroupMembers(groupId: _groupId, pubkeys: [me, _alice, _bob]),
      pins: [CommunityRoomState.pinOf(pinned)],
      pinnedEvents: {CommunityRoomState.pinOf(pinned): pinned},
      messages: [
        message(5, me, 'I can bring ${'tools and seedlings ' * 12}'),
        message(4, me, 'Yes!', parentId: '1'.padLeft(64, '0')),
        message(
          3,
          _bob,
          'https://example.com/${'a-very-long-link' * 8}',
          reactions: [
            CommunityReaction(emoji: '🔥', pubkeys: {me}),
            CommunityReaction(emoji: '❤️', pubkeys: {_alice, _bob}),
          ],
        ),
        message(2, _alice, 'Who is coming on Saturday?'),
        message(1, _alice, 'Hello everyone'),
      ],
    );
  }

  final move = GroupMove(
    from: _groupId,
    to: GroupId('g', 'wss://groups.a-much-longer-relay-name.test'),
    name: 'Garden Club',
    admins: [_alice],
  );

  Future<void> pump(
    WidgetTester tester, {
    required Widget page,
    required CommunityRoomState state,
    required Size size,
    CommunityMoveState moved = const CommunityMoveState(),
    CreateCommunityState create = const CreateCommunityState(),
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    final roomCubit = _Room(state);
    await tester.pumpWidget(
      TranslationProvider(
        child: MultiBlocProvider(
          key: UniqueKey(),
          providers: [
            BlocProvider<MetadataCubit>.value(value: metadataCubit),
            BlocProvider<ThemeCubit>.value(value: themeCubit),
            BlocProvider<CommunityRoomCubit>.value(value: roomCubit),
            BlocProvider<SubscriberCommunityCubit>(
              create: (_) => _Subscriber(),
            ),
            BlocProvider<CommunityMoveCubit>(create: (_) => _Move(moved)),
            BlocProvider<CreateCommunityCubit>(create: (_) => _Create(create)),
            BlocProvider(create: (_) => ManageCommunityCubit(room: roomCubit)),
          ],
          child: Sizer(
            builder: (_, __, ___) => MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: themeCubit.state.theme,
              locale: LocaleSettings.currentLocale.flutterLocale,
              supportedLocales: AppLocaleUtils.supportedLocales,
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: const TextScaler.linear(1.25),
                ),
                child: ResponsiveBreakpoints.builder(
                  breakpoints: AppConstants.responsiveBreakpoints,
                  child: child!,
                ),
              ),
              home: RepaintBoundary(child: page),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 700));
  }

  CreateCommunityState createAt(CreateCommunityStep step) =>
      const CreateCommunityState().copyWith(
        step: step,
        name: 'Garden Club of the Northern Valleys',
        about: 'Seeds, soil and slow afternoons.',
        relays: const [
          CreateRelayOption(
            relay: CreateCommunityCubit.defaultRelay,
            access: CreateRelayAccess.allowed,
            supportsPrivate: true,
          ),
          CreateRelayOption(
            relay: 'wss://a-much-longer-relay-name.example.test',
            access: CreateRelayAccess.needsInvite,
          ),
        ],
      );

  Map<
      String,
      ({
        Widget page,
        CommunityRoomState state,
        CommunityMoveState moved,
        CreateCommunityState create,
      })> pages() {
    ({
      Widget page,
      CommunityRoomState state,
      CommunityMoveState moved,
      CreateCommunityState create,
    }) entry(
      Widget page, {
      CommunityRoomState? state,
      CommunityMoveState moved = const CommunityMoveState(),
      CreateCommunityState create = const CreateCommunityState(),
    }) =>
        (page: page, state: state ?? room(), moved: moved, create: create);

    return {
      'chat': entry(const CommunityPageContent()),
      'visitor': entry(
        const CommunityPageContent(),
        state: room(membership: CommunityMembership.visitor),
      ),
      'invite': entry(
        const CommunityPageContent(),
        state: room(
          status: CommunityRoomStatus.locked,
          membership: CommunityMembership.visitor,
          isClosed: true,
        ),
      ),
      'moved': entry(
        const CommunityPageContent(),
        moved: CommunityMoveState(move: move),
      ),
      'info': entry(const CommunityInfoPage(), state: room(isClosed: true)),
      'manage': entry(const ManageCommunityPage(), state: room(isClosed: true)),
      'new-thread': entry(const NewCommunityThreadPage()),
      for (final step in CreateCommunityStep.values)
        'create-${step.name}':
            entry(const CreateCommunityContent(), create: createAt(step)),
    };
  }

  for (final locale in [AppLocale.en, AppLocale.ar, AppLocale.ru]) {
    testWidgets('community pages fit in ${locale.languageCode}, large text',
        (tester) async {
      addTearDown(tester.view.reset);
      addTearDown(() => LocaleSettings.setLocaleSync(AppLocale.en));
      await tester.runAsync(() => LocaleSettings.setLocale(locale));
      await tester.runAsync(_loadFonts);
      final problems = <String>[];
      for (final isGlass in [false, true]) {
        themeCubit.setFluidMode(isGlass);
        for (final page in pages().entries) {
          for (final size in _sizes.entries) {
            await pump(
              tester,
              page: page.value.page,
              state: page.value.state,
              moved: page.value.moved,
              create: page.value.create,
              size: size.value,
            );
            Object? error;
            while ((error = tester.takeException()) != null) {
              problems.add(
                '${page.key} ${size.key} glass=$isGlass: '
                '${'$error'.split('\n').first}',
              );
            }
          }
        }
      }
      await tester.pumpWidget(const SizedBox.shrink());
      expect(problems, isEmpty, reason: problems.join('\n'));
    });
  }

  testWidgets('previews', skip: _previews.isEmpty, (tester) async {
    addTearDown(tester.view.reset);
    addTearDown(() => LocaleSettings.setLocaleSync(AppLocale.en));
    await tester.runAsync(_loadFonts);
    for (final (locale, mode, isGlass) in [
      (AppLocale.en, AppThemeMode.neige, false),
      (AppLocale.en, AppThemeMode.ivory, true),
      (AppLocale.ar, AppThemeMode.graphite, true),
      (AppLocale.ar, AppThemeMode.noir, false),
    ]) {
      await tester.runAsync(() => LocaleSettings.setLocale(locale));
      themeCubit
        ..setTheme(mode: mode, primaryColor: themeCubit.state.primaryColor)
        ..setFluidMode(isGlass);
      for (final page in pages().entries) {
        for (final name in ['phone', 'tablet']) {
          await pump(
            tester,
            page: page.value.page,
            state: page.value.state,
            moved: page.value.moved,
            create: page.value.create,
            size: _sizes[name]!,
          );
          while (tester.takeException() != null) {}
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byType(RepaintBoundary).first,
          );
          await tester.runAsync(() async {
            final image = await boundary.toImage();
            final data = await image.toByteData(format: ui.ImageByteFormat.png);
            await File(
              '$_previews/$name-${mode.name}-${locale.languageCode}'
              '-$isGlass-${page.key}.png',
            ).writeAsBytes(data!.buffer.asUint8List());
          });
        }
      }
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

Future<void> _loadFonts() async {
  Future<void> load(String family, String path) async {
    final bytes = await File(path).readAsBytes();
    await (FontLoader(family)
          ..addFont(Future.value(ByteData.sublistView(bytes))))
        .load();
  }

  await load('DMSans', 'assets/fonts/DMSans-Medium.ttf');
  await load('NotoSans', 'assets/fonts/NotoSans-Regular.ttf');
  if (_lucide.isNotEmpty) {
    await load('packages/lucide_icons_flutter/Lucide', _lucide);
  }
}
