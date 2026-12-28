import 'dart:async';

import 'package:bot_toast/bot_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:nostr_core_enhanced/core/nostr_core_repository.dart';
import 'package:nostr_core_enhanced/db/nostr_cache_manager.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:yakihonne/common/notifications/notification_tap.dart';
import 'package:yakihonne/common/tracker/umami_tracker.dart';
import 'package:yakihonne/logic/dms_cubit/dms_cubit.dart';
import 'package:yakihonne/logic/main_cubit/main_cubit.dart';
import 'package:yakihonne/logic/notifications_cubit/notifications_cubit.dart';
import 'package:yakihonne/logic/single_event_cubit/single_event_cubit.dart';
import 'package:yakihonne/logic/theme_cubit/theme_cubit.dart';
import 'package:yakihonne/repositories/missing_event_finder.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
import 'package:yakihonne/utils/utils.dart';
import 'package:yakihonne/views/article_view/article_view.dart';
import 'package:yakihonne/views/dm_view/dm_view.dart';
import 'package:yakihonne/views/dm_view/messages_page.dart';
import 'package:yakihonne/views/notifications_view/notifications_page.dart';
import 'package:yakihonne/views/notifications_view/widgets/notifications_customization.dart';
import 'package:yakihonne/views/settings_view/settings_page.dart';
import 'package:yakihonne/views/settings_view/widgets/property_appearance.dart';

final _id = '1' * 64;

class _ThemeCubit extends Cubit<ThemeState> implements ThemeCubit {
  _ThemeCubit({bool isFluid = false})
      : super(ThemeState(
          textScaleFactor: 1,
          mode: AppThemeMode.graphite,
          isFluid: isFluid,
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

class _Analytics extends Fake implements UmamiAnalytics {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

class _MainState extends Fake implements MainState {
  _MainState(this.mainView);

  @override
  final MainViews mainView;
}

class _Notifications extends Cubit<NotificationsState>
    implements NotificationsCubit {
  _Notifications()
      : super(const NotificationsState(
          events: [],
          index: 0,
          isRead: true,
          isLoading: false,
          refresh: false,
        ));

  final views = <bool>[];
  final filters = <int>[];
  int loads = 0;
  int reads = 0;

  @override
  bool isNotificationView = false;

  @override
  void setNotificationView(bool isNotification) {
    isNotificationView = isNotification;
    views.add(isNotification);
  }

  @override
  void setIndex(int index) => filters.add(index);

  @override
  void markRead() => reads++;

  @override
  Future<void> loadHistory({
    bool force = false,
    bool restoreSnapshot = false,
  }) async =>
      loads++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MainCubit extends Fake implements MainCubit {
  _MainCubit(this.context);

  @override
  Stream<MainState> get stream => const Stream.empty();

  @override
  MainState state = _MainState(MainViews.leading);

  @override
  final BuildContext context;
  final opened = <MainViews>[];

  @override
  void updateIndex(MainViews mainView) => opened.add(mainView);
}

class _Dms extends Cubit<DmsState> implements DmsCubit {
  _Dms()
      : super(const DmsState(
          dmSessionDetails: {},
          isUsingNip44: false,
          index: 0,
          rebuild: false,
          mutes: [],
          isSendingMessage: false,
          selectedTime: 0,
          isLoadingHistory: false,
          dmDataState: DmDataState.enabled,
          pendingEventIds: {},
        ));

  @override
  bool showDmsRelayMessage = false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Pages extends NavigatorObserver {
  final names = <String?>[];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      names.add(route.settings.name);
}

class _Cubit extends SingleEventCubit {
  _Cubit()
      : super(
          finder: MissingEventFinder(
            loadSaved: (_) async => null,
            ask: (_, __) async => (isReached: true, event: null),
            authorWriteRelays: (_) async => const [],
            searchRelays: () => const [],
            userRelays: () => const [],
            excludedRelays: () async => const [],
          ),
        );

  final searched = <String>[];
  Completer<void>? gate;
  Event? found;

  @override
  Future<Event?> findNotificationEvent(EventReference reference) async {
    searched.add(reference.id);
    await gate?.future;
    return found;
  }
}

void main() {
  group('the payload', () {
    test('keeps its meaning through an Android notification', () {
      for (final message in <Map<String, dynamic>>[
        {'type': 'activity', 'event_id': _id},
        {'type': 'digest', 'event_id': _id},
        {'type': 'private_message'},
        {'type': 'news', 'event_id': _id},
        {'type': 'news', 'screen': 'wallet'},
      ]) {
        expect(
          NotificationTap.fromPayload(
            NotificationTap.payloadOf({
              ...message,
              'gcm.notification.title': 'Title',
              'google.sent_time': 1,
            }),
          ),
          NotificationTap.fromPayload(message),
        );
      }
    });

    test('reads each type', () {
      NotificationType type(String? value) =>
          NotificationTap.fromPayload({'type': value, 'event_id': _id}).type;
      expect(type('activity'), NotificationType.event);
      expect(type('digest'), NotificationType.event);
      expect(type('private_message'), NotificationType.privateMessage);
      expect(type('news'), NotificationType.news);
      expect(type('something_new'), NotificationType.event);
      expect(type(null), NotificationType.event);
    });

    test('still opens notifications shown by the previous version', () {
      expect(NotificationTap.fromPayload({'id': _id}).eventId, _id);
    });

    test('ignores values that are not text', () {
      final tap = NotificationTap.fromPayload(const {
        'type': 1,
        'event_id': null,
        'screen': ['wallet'],
        'aps': {'alert': 'x'},
      });
      expect(tap, const NotificationTap());
      expect(tap.opensNothing, isTrue);
    });
  });

  group('a tap', () {
    late _Cubit cubit;
    late _MainCubit mainCubit;
    late _Notifications notifications;
    late _Pages pages;
    late BuildContext context;

    setUp(() {
      umamiAnalytics = _Analytics();
      nc = NostrCore(db: NostrDB(), loadRemoteCache: false);
      nostrRepository = NostrDataRepository();
      themeCubit = _ThemeCubit();
      singleEventCubit = cubit = _Cubit();
      notificationsCubit = notifications = _Notifications();
      currentSigner = null;
    });

    tearDown(() async {
      await cubit.close();
      await nc.dispose();
    });

    Future<void> start(WidgetTester tester, {bool isReady = true}) async {
      pages = _Pages();
      await tester.pumpWidget(
        TranslationProvider(
          child: MultiBlocProvider(
            providers: [
              BlocProvider<ThemeCubit>.value(value: themeCubit),
            ],
            child: MaterialApp(
              theme: themeCubit.state.theme,
              builder: BotToastInit(),
              navigatorObservers: [pages],
              home: Builder(builder: (c) {
                context = c;
                return const SizedBox();
              }),
            ),
          ),
        ),
      );
      pages.names.clear();
      mainCubit = _MainCubit(context);
      if (isReady) {
        nostrRepository.mainCubit = mainCubit;
      }
    }

    void tap(Map<String, String> payload) =>
        cubit.handleNotificationTap(NotificationTap.fromPayload(payload));

    testWidgets('on a private message opens the messages tab', (tester) async {
      await start(tester);
      tap({'type': 'private_message'});
      expect(mainCubit.opened, [MainViews.dms]);
      expect(pages.names, isEmpty);
    });

    testWidgets('on a private message keeps the page that is open',
        (tester) async {
      await start(tester);
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const Text('unsent note')),
      );
      await tester.pumpAndSettle();
      pages.names.clear();
      tap({'type': 'private_message'});
      expect(pages.names, ['$MessagesPage']);
      expect(mainCubit.opened, isEmpty);
      expect(find.text('unsent note', skipOffstage: false), findsOneWidget);
      Navigator.of(context).pop();
    });

    for (final isFluid in [false, true]) {
      testWidgets('messages page goes back to what was open, fluid: $isFluid',
          (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final keys = Keychain.generate();
        currentSigner = Bip340EventSigner(keys.private, keys.public);
        addTearDown(() => currentSigner = null);
        themeCubit = _ThemeCubit(isFluid: isFluid);
        dmsCubit = _Dms();
        await start(tester);
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const Text('unsent note')),
        );
        await tester.pump(const Duration(seconds: 1));
        tap({'type': 'private_message'});
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull);
        expect(find.byType(DmsView), findsOneWidget);
        expect(find.text('Private messages'), findsOneWidget);

        await Navigator.of(context).maybePop();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(DmsView), findsNothing);
        expect(find.text('unsent note'), findsOneWidget);
        expect(mainCubit.opened, isEmpty);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 10));
      });
    }

    testWidgets('on a group opens the notifications tab', (tester) async {
      await start(tester);
      tap(NotificationTap.groupPayload);
      expect(mainCubit.opened, [MainViews.notifications]);
      expect(pages.names, isEmpty);
      expect(notifications.filters, [0]);
      expect(notifications.reads, 1);
    });

    testWidgets('on a group keeps the page that is open', (tester) async {
      await start(tester);
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const Text('unsent note')),
      );
      await tester.pumpAndSettle();
      pages.names.clear();
      tap(NotificationTap.groupPayload);
      expect(pages.names, ['$NotificationsPage']);
      expect(mainCubit.opened, isEmpty);
      expect(find.text('unsent note', skipOffstage: false), findsOneWidget);
      Navigator.of(context).pop();
    });

    for (final isFluid in [false, true]) {
      testWidgets('notifications page loads and gives back, fluid: $isFluid',
          (tester) async {
        themeCubit = _ThemeCubit(isFluid: isFluid);
        await start(tester);
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const Text('unsent note')),
        );
        await tester.pump(const Duration(seconds: 1));
        tap(NotificationTap.groupPayload);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull);
        expect(find.text('Notifications'), findsOneWidget);
        expect(notifications.views, [true]);
        expect(notifications.loads, 1);
        expect(notifications.filters, [0]);
        expect(notifications.reads, 1);

        await Navigator.of(context).maybePop();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('unsent note'), findsOneWidget);
        expect(notifications.views, [true, false]);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 10));
      });
    }

    testWidgets('a second notifications page gives back to the first',
        (tester) async {
      await start(tester);
      for (var i = 0; i < 2; i++) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const NotificationsPage()),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }
      Navigator.of(context).pop();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(notifications.isNotificationView, isTrue);
      Navigator.of(context).pop();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(notifications.isNotificationView, isFalse);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 10));
    });

    testWidgets('on activity, digest and news with an event finds the event',
        (tester) async {
      await start(tester);
      final ids = ['2' * 64, '3' * 64, '4' * 64];
      tap({'type': 'activity', 'event_id': ids[0]});
      tap({'type': 'digest', 'event_id': ids[1]});
      tap({'type': 'news', 'event_id': ids[2], 'screen': 'appearance'});
      await tester.pump();
      expect(cubit.searched, ids);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      expect(pages.names, isEmpty);
    });

    testWidgets('on news with a screen opens that settings page',
        (tester) async {
      await start(tester);
      tap({'type': 'news', 'screen': 'appearance'});
      expect(pages.names, ['$PropertyAppearance']);
      Navigator.of(context).pop();
    });

    testWidgets('on news with an unknown screen only opens the app',
        (tester) async {
      await start(tester);
      tap({'type': 'news', 'screen': 'moon'});
      tap({'type': 'news'});
      expect(pages.names, isEmpty);
      expect(cubit.searched, isEmpty);
      expect(mainCubit.opened, isEmpty);
    });

    testWidgets('reported twice opens once', (tester) async {
      await start(tester);
      tap({'type': 'activity', 'event_id': _id});
      tap({'type': 'activity', 'event_id': _id});
      await tester.pump();
      expect(cubit.searched, [_id]);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
    });

    testWidgets('during a slow search does not open the page twice',
        (tester) async {
      await start(tester);
      cubit
        ..gate = Completer<void>()
        ..found = Event.partial(
          id: _id,
          pubkey: 'a' * 64,
          kind: EventKind.LONG_FORM,
          tags: [
            ['d', 'slug'],
          ],
        );
      tap({'type': 'activity', 'event_id': _id});
      tap({'type': 'digest', 'event_id': _id});
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5100)),
      );
      tap({'type': 'activity', 'event_id': _id});
      expect(cubit.searched, [_id]);
      cubit.gate!.complete();
      await tester.idle();
      expect(pages.names, ['$ArticleView']);
      Navigator.of(context).pop();
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
    });

    testWidgets('before the app is ready waits for it', (tester) async {
      await start(tester, isReady: false);
      tap({'type': 'private_message'});
      nostrRepository.mainCubit = mainCubit;
      expect(mainCubit.opened, isEmpty);
      cubit.flushPendingPushNotification();
      expect(mainCubit.opened, [MainViews.dms]);
      cubit.flushPendingPushNotification();
      expect(mainCubit.opened, hasLength(1));
    });
  });

  group('settings pages', () {
    setUp(() {
      umamiAnalytics = _Analytics();
      nostrRepository = NostrDataRepository();
    });

    const signedInOnly = [
      'customization',
      'content_moderation',
      'language',
      'wallet',
      'notifications',
    ];

    test('need an account, except appearance', () {
      currentSigner = null;
      expect(settingsPage('appearance'), isA<PropertyAppearance>());
      for (final screen in signedInOnly) {
        expect(settingsPage(screen), isNull, reason: screen);
      }
    });

    test('all exist when signed in', () {
      final keys = Keychain.generate();
      currentSigner = Bip340EventSigner(keys.private, keys.public);
      for (final screen in signedInOnly) {
        expect(settingsPage(screen), isNotNull, reason: screen);
      }
      expect(settingsPage('notifications'), isA<NotificationsCustomization>());
      expect(settingsPage('wallet'), isA<BlocProvider<dynamic>>());
      expect(settingsPage('unknown'), isNull);
      currentSigner = null;
    });
  });
}
