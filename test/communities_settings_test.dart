import 'dart:async';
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
import 'package:nostr_core_enhanced/services/groups_list_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/logic/community_settings_cubit/community_settings_cubit.dart';
import 'package:yakihonne/logic/metadata_cubit/metadata_cubit.dart';
import 'package:yakihonne/logic/theme_cubit/theme_cubit.dart';
import 'package:yakihonne/models/community_settings.dart';
import 'package:yakihonne/repositories/communities_repository.dart';
import 'package:yakihonne/repositories/community_notifications.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
import 'package:yakihonne/utils/utils.dart';
import 'package:yakihonne/views/notifications_view/widgets/community_notification_container.dart';
import 'package:yakihonne/views/settings_view/communities_settings_view.dart';
import 'package:yakihonne/views/widgets/fluid_switch.dart';

const _previews = String.fromEnvironment('previews');
const _own = 'wss://groups.example.org';
const _browsed = 'wss://pyramid.example.com';

class _Metadata extends MetadataCubit {
  @override
  void requestMetadata(String pubkey) {}

  @override
  Metadata? getMemoryMetadata(String pubkey) =>
      Metadata.empty(pubkey: pubkey).copyWith(name: 'Carol Diaz');
}

class _Repository extends CommunitiesRepository {
  GroupsList list = const GroupsList(
    tags: [
      ['group', 'g', _own, 'Garden Club'],
      ['r', _own],
      ['r', _browsed],
    ],
  );
  final _announced = StreamController<GroupsList?>.broadcast();

  @override
  Stream<GroupsList?> get listChanges => _announced.stream;

  @override
  GroupsList? get groupsList => list;

  @override
  Future<GroupsListEditResult> editGroupsList(
    GroupsList Function(GroupsList list) change,
  ) async {
    list = change(list);
    _announced.add(list);
    return GroupsListEditResult(GroupsListEditStatus.success, list: list);
  }

  @override
  Future<CommunityRelayCheck> checkRelay(String address) async =>
      CommunityRelayCheck(
        CommunityRelayStatus.found,
        relay: CommunitiesRepository.relayFromAddress(address),
        names: const ['Gardeners', 'Night Riders'],
      );
}

void main() {
  late _Repository repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    localDatabaseRepository = LocalDatabaseRepository();
    final keys = Keychain.generate();
    currentSigner = Bip340EventSigner(keys.private, keys.public);
    themeCubit = ThemeCubit();
    nostrRepository = NostrDataRepository();
    metadataCubit = _Metadata();
    repository = _Repository();
  });

  tearDown(() => currentSigner = null);

  Future<void> pump(WidgetTester tester, Widget child) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 2100);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      TranslationProvider(
        child: MultiBlocProvider(
          providers: [
            BlocProvider<MetadataCubit>.value(value: metadataCubit),
            BlocProvider<ThemeCubit>.value(value: themeCubit),
          ],
          child: MaterialApp(
            theme: themeCubit.state.theme,
            home: RepaintBoundary(child: child),
          ),
        ),
      ),
    );
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
  }

  Future<void> pumpPage(WidgetTester tester) async {
    final cubit = CommunitySettingsCubit(
      repository: repository,
      nameOf: (_) => null,
    );
    addTearDown(cubit.close);
    await pump(
      tester,
      BlocProvider.value(
        value: cubit,
        child: const CommunitiesSettingsContent(),
      ),
    );
  }

  Future<Widget> notificationRows() async {
    final me = currentSigner!.getPublicKey();
    await repository.updateSettings(
      (s) => s.withNotifications(CommunityNotificationsMode.off),
    );
    communityNotifications = CommunityNotifications(
      repository: repository,
      nameOf: (_) => null,
      deliver: (_, __) async => true,
    );
    Event event(String id, List<List<String>> tags) => Event(
          id: id * 64,
          pubkey: 'b' * 64,
          createdAt: 1766480000,
          kind: 9,
          tags: [
            ['h', 'g'],
            ['p', me],
            ...tags,
          ],
          content: 'nice work on the docs!',
          sig: '',
        );
    return Scaffold(
      body: Column(
        children: [
          CommunityNotificationContainer(event: event('1', const [])),
          CommunityNotificationContainer(
            event: event('2', [
              ['q', '3' * 64, _own, me],
            ]),
          ),
        ],
      ),
    );
  }

  testWidgets('shows and changes every setting', (tester) async {
    await pumpPage(tester);
    expect(find.text('Gardeners · Night Riders'), findsOneWidget);
    expect(find.text('Garden Club'), findsOneWidget);

    await tester.tap(find.text(t.cmSetNotifEvery));
    await tester.pump();
    expect(repository.settings.notifications, CommunityNotificationsMode.every);

    await tester.tap(find.text('groups.example.org').first);
    await tester.pump();
    expect(repository.settings.createRelay, _own);

    tester.widget<FluidSwitch>(find.byType(FluidSwitch)).onChanged(false);
    await tester.pump();
    expect(repository.isAutoSignIn(_own), isFalse);

    await tester.tap(find.byIcon(LucideIcons.trash2));
    await tester.pump();
    expect(repository.list.relays, [_own]);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('says why a relay was not added', (tester) async {
    await pumpPage(tester);
    await tester.enterText(find.byType(TextField), 'hello');
    await tester.pump();
    await tester.tap(find.text(t.add.capitalizeFirst()));
    await tester.pump();
    expect(find.text(t.cmSetRelayBad), findsOneWidget);
  });

  testWidgets('fits every theme and long languages', (tester) async {
    addTearDown(() => LocaleSettings.setLocale(AppLocale.en));
    for (final locale in [AppLocale.ru, AppLocale.ar]) {
      await tester.runAsync(() => LocaleSettings.setLocale(locale));
      for (final mode in AppThemeMode.values) {
        themeCubit.setTheme(
          mode: mode,
          primaryColor: themeCubit.state.primaryColor,
        );
        for (final isFluid in [false, true]) {
          themeCubit.setFluidMode(isFluid);
          await pumpPage(tester);
          expect(find.text(t.cmSetHowTitle), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      }
    }
  });

  testWidgets('a notification names the person and the community',
      (tester) async {
    await pump(tester, await notificationRows());
    final texts = [
      for (final text in tester.widgetList<Text>(find.byType(Text)))
        text.data ?? '',
    ];
    expect(texts, contains(endsWith('mentioned you in Garden Club')));
    expect(texts, contains(endsWith('replied to you in Garden Club')));
    expect(tester.takeException(), isNull);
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
    Future<void> save(String name) async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byType(RepaintBoundary).first,
      );
      await tester.runAsync(() async {
        final image = await boundary.toImage();
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        await File('$_previews/$name.png')
            .writeAsBytes(data!.buffer.asUint8List());
      });
    }

    for (final mode in [AppThemeMode.graphite, AppThemeMode.ivory]) {
      themeCubit.setTheme(
        mode: mode,
        primaryColor: themeCubit.state.primaryColor,
      );
      for (final isFluid in [false, true]) {
        themeCubit.setFluidMode(isFluid);
        await pumpPage(tester);
        await save('${mode.name}-$isFluid');
      }
    }
    await pump(tester, await notificationRows());
    await save('notifications');
  });
}
