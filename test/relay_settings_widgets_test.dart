import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/nostr_core.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/common/tracker/umami_tracker.dart';
import 'package:yakihonne/globals.dart';
import 'package:yakihonne/i18n/translations/translations.g.dart';
import 'package:yakihonne/logic/app_settings_manager_cubit/app_settings_manager_cubit.dart';
import 'package:yakihonne/logic/metadata_cubit/metadata_cubit.dart';
import 'package:yakihonne/logic/properties_cubit/update_relays_cubit/update_relays_cubit.dart';
import 'package:yakihonne/logic/relay_info_cubit/relay_info_cubit.dart';
import 'package:yakihonne/logic/theme_cubit/theme_cubit.dart';
import 'package:yakihonne/main.dart';
import 'package:yakihonne/repositories/communities_repository.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
import 'package:yakihonne/views/communities_view/widgets/community_common.dart';
import 'package:yakihonne/views/settings_view/widgets/properties_relay_list.dart';
import 'package:yakihonne/views/settings_view/widgets/relay_info_view.dart';
import 'package:yakihonne/views/settings_view/widgets/relay_settings_tabs.dart';
import 'package:yakihonne/views/settings_view/widgets/relay_settings_widgets.dart';
import 'package:yakihonne/views/settings_view/widgets/relays_update.dart';

const _previews = String.fromEnvironment('previews');

const _damus = 'wss://relay.damus.io';
const _yaki = 'wss://nostr-01.yakihonne.com';
const _offline = 'wss://offline.example.com';
const _long =
    'wss://a-very-long-relay-address.with-many-parts.example-community.org/inbox/main';

class _Analytics extends Fake implements UmamiAnalytics {
  @override
  Future<void> trackEvent({String? screenName}) async {}
}

class _Core extends Fake implements NostrCore {
  final List<(Map<String, ReadWriteMarker>, List<String>)> published = [];
  bool accepts = true;

  @override
  List<String> currentUserActiveRelays(List<String> rs) => [
        for (final r in rs)
          if (r != _offline) r,
      ];

  @override
  Future<bool> checkRelayConnectivity(String relay) async => relay != _offline;

  @override
  Future<UserRelayList?> setNip65Relays(
    Map<String, ReadWriteMarker> newRelays,
    List<String> relays,
    EventSigner signer,
    OKCallBack okCallBack,
  ) async {
    published.add((Map.of(newRelays), relays));
    return accepts
        ? UserRelayList(
            pubkey: signer.getPublicKey(),
            relays: newRelays,
            createdAt: 1,
            refreshedTimestamp: 1,
          )
        : null;
  }

  @override
  Future<void> connectNonConnectedRelays(
    Set<String> relays, {
    Duration? connectTimeout,
  }) async {}
}

class _Communities extends Fake implements CommunitiesRepository {
  @override
  Future<Set<String>> communityRelays() async => {};
}

class _Settings extends Fake implements AppSettingsManagerCubit {
  @override
  Future<bool> checkRelayConnectivity(String relay) async =>
      !relay.contains('offline');
}

class _RelayInfos extends RelayInfoCubit {
  @override
  RelayInfo? getCurrentRelayInfo(String relay) => null;

  @override
  Future<List<String>> getActiveGlobalRelays() async => state.globalRelays;

  void set(List<RelayInfo> infos, List<String> online) => emit(
        state.copyWith(
          relayInfos: {for (final i in infos) i.url: i},
          globalRelays: online,
        ),
      );
}

class _Metadata extends MetadataCubit {
  @override
  void requestMetadata(String pubkey) {}
}

class _InstantCubit extends UpdateRelaysCubit {
  _InstantCubit() : super(nostrRepository: nostrRepository);

  final List<String> calls = [];
  final Completer<void> answer = Completer();

  @override
  Future<void> updateDmRelay({
    required String relay,
    required bool isAdding,
    Function()? onSuccess,
  }) async {
    calls.add('${isAdding ? 'add' : 'remove'} $relay');
    await answer.future;
  }
}

RelayInfo _info(String url, String name) => RelayInfo(
      name: name,
      description: 'A public relay for everyone. Be kind and keep it legal.',
      pubkey: 'b' * 64,
      contact: 'mailto:admin@example.com',
      nips: const ['1', '2', '4', '9', '11', '42', '50', '65'],
      software: 'git+https://github.com/hoytech/strfry.git',
      icon: '',
      version: '1.0.4',
      url: url,
      location: '',
      latency: '',
      isPaid: false,
      isAuth: false,
      lastUpdated: 0,
    );

void main() {
  late _Core core;
  late Map<String, ReadWriteMarker> saved;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    localDatabaseRepository = LocalDatabaseRepository();
    umamiAnalytics = _Analytics();
    themeCubit = ThemeCubit();
    nc = core = _Core();
    communitiesRepository = _Communities();
    appSettingsManagerCubit = _Settings();
    nostrRepository = NostrDataRepository()
      ..dmRelays = [_yaki, _offline]
      ..searchRelays = ['wss://search.nos.today', _offline];
    metadataCubit = _Metadata();
    relayInfoCubit = _RelayInfos()
      ..set(
        [_info(_damus, 'Damus'), _info(_yaki, 'YakiHonne')],
        [_damus, 'wss://nos.lol', 'wss://relay.primal.net', _long],
      );
    final keys = Keychain.generate();
    currentSigner = Bip340EventSigner(keys.private, keys.public);
    saved = {
      _yaki: ReadWriteMarker.readWrite,
      _damus: ReadWriteMarker.readOnly,
      _offline: ReadWriteMarker.writeOnly,
      _long: ReadWriteMarker.readWrite,
    };
    currentUserRelayList = UserRelayList(
      pubkey: keys.public,
      relays: Map.of(saved),
      createdAt: 0,
      refreshedTimestamp: 0,
    );
    LocaleSettings.setLocaleSync(AppLocale.en);
  });

  tearDown(() => currentSigner = null);

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    Size size = const Size(390, 844),
    double textScale = 1,
    bool isPushed = false,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    addTearDown(() => tester.pumpWidget(const SizedBox()));
    await tester.pumpWidget(
      RepaintBoundary(
        child: TranslationProvider(
          child: MultiBlocProvider(
            key: UniqueKey(),
            providers: [
              BlocProvider<MetadataCubit>.value(value: metadataCubit),
              BlocProvider<RelayInfoCubit>.value(value: relayInfoCubit),
            ],
            child: RepositoryProvider<NostrDataRepository>.value(
              value: nostrRepository,
              child: Builder(
                builder: (context) => MaterialApp(
                  debugShowCheckedModeBanner: false,
                  theme: themeCubit.state.theme,
                  builder: (_, child) => Directionality(
                    textDirection: LocaleSettings.currentLocale == AppLocale.ar
                        ? TextDirection.rtl
                        : TextDirection.ltr,
                    child: ResponsiveBreakpoints.builder(
                      breakpoints: AppConstants.responsiveBreakpoints,
                      child: child!,
                    ),
                  ),
                  home: isPushed
                      ? Builder(
                          builder: (context) => TextButton(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(builder: (_) => child),
                            ),
                            child: const Text('open'),
                          ),
                        )
                      : child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    if (isPushed) {
      await tester.tap(find.text('open'));
      await settle(tester);
    }
  }

  Finder row(String relay) => find.ancestor(
        of: find.text(relayLabel(relay)),
        matching: find.byType(RelaySettingsRow),
      );

  Finder action(String relay, String label) => find.descendant(
        of: row(relay),
        matching: find.byTooltip(label),
      );

  Future<void> tapOn(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await settle(tester);
  }

  final save = find.textContaining('Save changes');

  group('content relays', () {
    testWidgets('are grouped by connection', (tester) async {
      await pump(tester, RelayUpdateView());
      double top(Finder finder) => tester.getTopLeft(finder).dy;
      expect(top(find.text(t.connected)), lessThan(top(row(_yaki))));
      expect(top(row(_yaki)), lessThan(top(find.text(t.rsNotConnected))));
      expect(top(find.text(t.rsNotConnected)), lessThan(top(row(_offline))));
      expect(find.text(t.rsWaiting), findsNothing);
      expect(save, findsNothing);
    });

    testWidgets('quick changes wait for Save and publish as one list',
        (tester) async {
      await pump(tester, RelayUpdateView());
      await tapOn(tester, action(_yaki, t.rsWrite));
      await tapOn(tester, action(_damus, t.remove));
      expect(find.text(t.rsWaiting), findsOneWidget);
      expect(find.text(t.rsWillRemove), findsOneWidget);
      expect(core.published, isEmpty);
      expect(find.text(t.rsSaveChanges(count: 2)), findsOneWidget);

      await tapOn(tester, save);
      final (relays, publishedTo) = core.published.single;
      expect(relays, {
        _yaki: ReadWriteMarker.readOnly,
        _offline: ReadWriteMarker.writeOnly,
        _long: ReadWriteMarker.readWrite,
      });
      expect(publishedTo, [
        _yaki,
        _offline,
        _long,
        ...DEFAULT_BOOTSTRAP_RELAYS,
      ]);
      expect(save, findsNothing);
      expect(row(_damus), findsNothing);
    });

    testWidgets('undo and switching back leave nothing to save',
        (tester) async {
      await pump(tester, RelayUpdateView());
      await tapOn(tester, action(_yaki, t.rsWrite));
      await tapOn(tester, action(_damus, t.remove));
      await tapOn(tester, action(_damus, t.undo));
      expect(find.text(t.rsSaveChanges(count: 1)), findsOneWidget);
      await tapOn(tester, action(_yaki, t.rsWrite));
      expect(save, findsNothing);
    });

    testWidgets('scroll under the floating tabs', (tester) async {
      themeCubit.setFluidMode(false);
      await pump(tester, RelayUpdateView(), size: const Size(390, 500));
      final tabs = tester.getRect(find.byType(CommunityTabs));
      final text = find.text(t.rsContentDesc);
      expect(tester.getTopLeft(text).dy, greaterThan(tabs.bottom));
      await tester.drag(find.byType(ListView), const Offset(0, -60));
      await settle(tester);
      expect(tester.getTopLeft(text).dy, lessThan(tabs.bottom));
      expect(tester.getRect(find.byType(CommunityTabs)), tabs);
    });

    testWidgets('reading and writing cannot both be off', (tester) async {
      await pump(tester, RelayUpdateView());
      await tapOn(tester, action(_damus, t.rsRead));
      expect(save, findsNothing);
    });

    testWidgets('a failed save keeps the changes and the button',
        (tester) async {
      core.accepts = false;
      await pump(tester, RelayUpdateView());
      await tapOn(tester, action(_yaki, t.rsWrite));
      await tapOn(tester, save);
      expect(core.published, hasLength(1));
      expect(save, findsOneWidget);
      expect(currentUserRelayList.relays, saved);
    });

    testWidgets('a typed address is saved at once', (tester) async {
      await pump(tester, RelayUpdateView());
      await tester.enterText(find.byType(TextField), 'nos.lol');
      await settle(tester);
      await tapOn(tester, find.text('Add'));
      expect(core.published.single.$1, {
        'wss://nos.lol': ReadWriteMarker.readWrite,
        ...saved,
      });
      expect(row('wss://nos.lol'), findsOneWidget);
      expect(find.text(t.rsWaiting), findsNothing);
    });

    testWidgets('typing a relay already in the list never removes it',
        (tester) async {
      await pump(tester, RelayUpdateView());
      await tester.enterText(find.byType(TextField), 'relay.damus.io');
      await settle(tester);
      await tapOn(tester, find.text('Add'));
      expect(core.published, isEmpty);
      expect(row(_damus), findsOneWidget);
    });

    testWidgets('an unreachable address says so', (tester) async {
      await pump(tester, RelayUpdateView());
      await tester.enterText(find.byType(TextField), 'offline.test');
      await settle(tester);
      expect(find.text(t.rsUnreachable), findsOneWidget);
      expect(find.text('Add'), findsNothing);
    });

    testWidgets('someone without relays can add the first one', (tester) async {
      currentUserRelayList.relays = {};
      await pump(tester, RelayUpdateView());
      expect(find.text(t.noRelays), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'nos.lol');
      await settle(tester);
      await tapOn(tester, find.text('Add'));
      expect(core.published.single.$1, {
        'wss://nos.lol': ReadWriteMarker.readWrite,
      });
    });

    testWidgets('relays picked from the list wait for Save', (tester) async {
      await pump(tester, RelayUpdateView());
      await tapOn(tester, find.text(t.rsBrowse));
      await tapOn(
        tester,
        find.descendant(
          of: find.byType(RelaysList),
          matching: action('wss://nos.lol', 'Add'),
        ),
      );
      expect(core.published, isEmpty);
      Navigator.pop(tester.element(find.byType(RelaysList)));
      await settle(tester);
      expect(find.textContaining(t.rsWillAdd), findsOneWidget);
      await tapOn(tester, action('wss://nos.lol', t.remove));
      expect(row('wss://nos.lol'), findsNothing);
      expect(save, findsNothing);
    });

    testWidgets('leaving with unsaved changes asks first', (tester) async {
      await pump(tester, RelayUpdateView(), isPushed: true);
      await tapOn(tester, action(_yaki, t.rsWrite));
      final navigator =
          Navigator.of(tester.element(find.byType(ContentRelaysTab)));
      unawaited(navigator.maybePop());
      await settle(tester);
      expect(find.text(t.rsLeaveTitle), findsOneWidget);
      await tapOn(tester, find.text('Cancel'));
      expect(find.byType(RelayUpdateView), findsOneWidget);
      unawaited(navigator.maybePop());
      await settle(tester);
      await tapOn(tester, find.text(t.rsLeave));
      expect(find.byType(RelayUpdateView), findsNothing);
      expect(core.published, isEmpty);
    });

    testWidgets('a relay opens all its actions', (tester) async {
      await pump(tester, RelayUpdateView());
      await tapOn(tester, find.text(relayLabel(_yaki)));
      for (final label in [t.rsOpenFeed, t.rsDetails, t.rsCopyAddress]) {
        expect(find.text(label), findsOneWidget);
      }
      await tapOn(tester, find.text(t.writeOnly).last);
      Navigator.pop(tester.element(find.text(t.rsOpenFeed)));
      await settle(tester);
      expect(
        find.descendant(of: row(_yaki), matching: find.text(t.writeOnly)),
        findsOneWidget,
      );
    });
  });

  testWidgets('message relays change at once, one at a time', (tester) async {
    final cubit = _InstantCubit();
    await pump(
      tester,
      BlocProvider<UpdateRelaysCubit>.value(
        value: cubit,
        child: const Scaffold(body: MessageRelaysTab()),
      ),
    );
    await tapOn(tester, action(_yaki, t.remove));
    await tapOn(tester, action(_offline, t.remove));
    expect(cubit.calls, ['remove $_yaki']);
    cubit.answer.complete();
    await settle(tester);
    await tapOn(tester, action('wss://relay.0xchat.com', 'Add'));
    expect(cubit.calls.last, 'add wss://relay.0xchat.com');
    await tester.pumpWidget(const SizedBox());
    await cubit.close();
  });

  testWidgets('search relays show their state', (tester) async {
    await pump(tester, RelayUpdateView(initialIndex: 2));
    expect(row('wss://search.nos.today'), findsOneWidget);
    expect(find.text(t.connected), findsOneWidget);
    expect(find.text(t.rsNotConnected), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  for (final locale in AppLocale.values) {
    testWidgets('fits in ${locale.languageCode} with large text',
        (tester) async {
      await tester.runAsync(() => LocaleSettings.setLocale(locale));
      for (final (isGlass, scale) in [
        (false, 1.0),
        (true, 1.0),
        (false, 1.6)
      ]) {
        themeCubit.setFluidMode(isGlass);
        for (final index in [0, 1, 2]) {
          await pump(
            tester,
            RelayUpdateView(initialIndex: index),
            size: const Size(340, 700),
            textScale: scale,
          );
          expect(tester.takeException(), isNull);
        }
        await pump(
          tester,
          RelayInfoView(relayInfo: _info(_long, 'Community relay')),
          size: const Size(340, 700),
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('previews', skip: _previews.isEmpty, (tester) async {
    await tester.runAsync(() async {
      Future<void> load(String family, List<String> paths) async {
        final loader = FontLoader(family);
        for (final path in paths) {
          final bytes = await File(path).readAsBytes();
          loader.addFont(Future.value(ByteData.sublistView(bytes)));
        }
        await loader.load();
      }

      await load('DMSans', [
        for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold', 'Black'])
          'assets/fonts/DMSans-$weight.ttf',
      ]);
      await load(
        'packages/lucide_icons_flutter/Lucide',
        [Platform.environment['LUCIDE']!],
      );
    });

    Future<void> change() async {
      await tapOn(tester, action(_yaki, t.rsWrite));
      await tapOn(tester, action(_damus, t.remove));
    }

    for (final (mode, isGlass) in [
      (AppThemeMode.ivory, false),
      (AppThemeMode.graphite, false),
      (AppThemeMode.ivory, true),
      (AppThemeMode.graphite, true),
    ]) {
      themeCubit
        ..setTheme(mode: mode, primaryColor: themeCubit.state.primaryColor)
        ..setFluidMode(isGlass);
      final screens = <String, (Widget, Future<void> Function()?)>{
        'content': (RelayUpdateView(), null),
        'changed': (RelayUpdateView(), change),
        'scrolled': (
          RelayUpdateView(),
          () async {
            tester.view.physicalSize = const Size(390, 600);
            await settle(tester);
            await tester.drag(find.byType(ListView), const Offset(0, -110));
            await settle(tester);
          },
        ),
        'actions': (
          RelayUpdateView(),
          () => tapOn(tester, find.text(relayLabel(_damus))),
        ),
        'browse': (
          RelayUpdateView(),
          () => tapOn(tester, find.text(t.rsBrowse)),
        ),
        'dm': (RelayUpdateView(initialIndex: 1), null),
        'search': (RelayUpdateView(initialIndex: 2), null),
        'info': (RelayInfoView(relayInfo: _info(_damus, 'Damus')), null),
      };
      for (final MapEntry(key: name, value: (view, act)) in screens.entries) {
        await pump(tester, view);
        await act?.call();
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byType(RepaintBoundary).first,
        );
        await tester.runAsync(() async {
          final image = await boundary.toImage();
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          await File('$_previews/${mode.name}-$isGlass-$name.png')
              .writeAsBytes(data!.buffer.asUint8List());
        });
      }
    }
  });
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
