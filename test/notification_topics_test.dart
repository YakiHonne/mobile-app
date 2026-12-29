import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:nostr_core_enhanced/core/nostr_core_repository.dart';
import 'package:nostr_core_enhanced/db/nostr_cache_manager.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/common/notifications/notification_helper.dart';
import 'package:yakihonne/common/notifications/notification_topics.dart';
import 'package:yakihonne/common/notifications/push_core.dart';
import 'package:yakihonne/logic/main_cubit/main_cubit.dart';
import 'package:yakihonne/logic/notifications_cubit/customize_notifications_cubit/customize_notifications_cubit.dart';
import 'package:yakihonne/logic/notifications_cubit/notifications_cubit.dart';
import 'package:yakihonne/logic/spam_filter/nspam_safety_service.dart';
import 'package:yakihonne/logic/theme_cubit/theme_cubit.dart';
import 'package:yakihonne/models/app_models/app_customization.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
import 'package:yakihonne/utils/utils.dart';
import 'package:yakihonne/views/notifications_view/widgets/notification_topics_card.dart';
import 'package:yakihonne/views/notifications_view/widgets/notifications_customization.dart';
import 'package:yakihonne/views/widgets/fluid_switch.dart';

class _ThemeCubit extends Cubit<ThemeState> implements ThemeCubit {
  _ThemeCubit(bool isFluid)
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

class _Notifications extends Fake implements NotificationsCubit {
  final registered = <List<String>>[];

  @override
  Future<void> refreshPushConfiguration() async => registered.add(
        NotificationTopics.of(nostrRepository.currentAppCustomization),
      );
}

class _MainCubit extends Fake implements MainCubit {
  _MainCubit(this.context);

  @override
  final BuildContext context;
}

void main() {
  late _Notifications notifications;
  late BuildContext context;

  AppCustomization choices() => nostrRepository.currentAppCustomization!;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    localDatabaseRepository = LocalDatabaseRepository();
    themeCubit = _ThemeCubit(false);
    nostrRepository = NostrDataRepository()
      ..currentAppCustomization = AppCustomization(pubkey: 'me');
    notificationsCubit = notifications = _Notifications();
    final keys = Keychain.generate();
    currentSigner = Bip340EventSigner(keys.private, keys.public);
    NotificationTopics.isAllowedByPhone = () async => true;
  });

  tearDown(() => currentSigner = null);

  Future<void> start(
    WidgetTester tester,
    Widget home, {
    double textScale = 1,
    AppLocale locale = AppLocale.en,
  }) async {
    await tester.runAsync(() => LocaleSettings.setLocale(locale));
    addTearDown(() => LocaleSettings.setLocaleSync(AppLocale.en));
    await tester.pumpWidget(
      TranslationProvider(
        child: BlocProvider<ThemeCubit>.value(
          value: themeCubit,
          child: MaterialApp(
            theme: themeCubit.state.theme,
            builder: (c, child) => Directionality(
              textDirection: locale == AppLocale.ar
                  ? TextDirection.rtl
                  : TextDirection.ltr,
              child: MediaQuery(
                data: MediaQuery.of(c).copyWith(
                  textScaler: TextScaler.linear(textScale),
                ),
                child: child!,
              ),
            ),
            home: Builder(builder: (c) {
              context = c;
              return home;
            }),
          ),
        ),
      ),
    );
    await tester.pump();
    nostrRepository.mainCubit = _MainCubit(context);
  }

  Finder switches() => find.descendant(
        of: find.byType(NotificationTopicsCard),
        matching: find.byType(FluidSwitch),
      );

  group('choices', () {
    test('are off for new and existing accounts', () {
      expect(NotificationTopics.of(AppCustomization(pubkey: 'a')), isEmpty);
      final old = AppCustomization(pubkey: 'a').toMap()
        ..remove('notifDigest')
        ..remove('notifNews')
        ..remove('askedNotifTopics');
      final loaded = AppCustomization.fromMap(old);
      expect(NotificationTopics.of(loaded), isEmpty);
      expect(loaded.askedNotifTopics, isFalse);
      expect(NotificationTopics.of(null), isEmpty);
    });

    test('are kept when saved', () {
      final loaded = AppCustomization.fromJson(
        AppCustomization(pubkey: 'a', notifNews: true, askedNotifTopics: true)
            .toJson(),
      );
      expect(NotificationTopics.of(loaded), ['news']);
      expect(loaded.askedNotifTopics, isTrue);
    });

    test('are sent with the time zone, and as an empty list when off', () {
      expect(NotificationHelper.topicChoices(choices()), {
        'topics': <String>[],
        'tzOffset': DateTime.now().timeZoneOffset.inMinutes,
      });
      choices()
        ..notifDigest = true
        ..notifNews = true;
      expect(
        NotificationHelper.topicChoices(choices())['topics'],
        ['digest', 'news'],
      );
    });
  });

  testWidgets('a switch registers at once, without leaving the page',
      (tester) async {
    final cubit = CustomizeNotificationsCubit();
    expect(cubit.state.notifDigest, isFalse);
    expect(cubit.state.notifNews, isFalse);

    cubit
      ..setNews(true)
      ..setDigest(true);
    expect(choices().notifNews, isTrue);
    await tester.pump(const Duration(seconds: 1));
    expect(notifications.registered, [
      ['digest', 'news'],
    ]);

    cubit.setNews(false);
    expect(notifications.registered.last, ['digest']);
    cubit.setDigest(false);
    expect(notifications.registered.last, isEmpty);
    expect(cubit.isUpdated, isFalse);
    await cubit.close();
  });

  group('the card', () {
    Future<void> ask(WidgetTester tester) async {
      NotificationTopics.scheduleAsk();
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('starts off and needs a choice', (tester) async {
      await start(tester, const Scaffold());
      await ask(tester);
      expect(find.byType(NotificationTopicsCard), findsOneWidget);
      expect(find.text(t.notifNewsDesc), findsOneWidget);
      for (final item in tester.widgetList<FluidSwitch>(switches())) {
        expect(item.value, isFalse);
      }
      final turnOn = find.widgetWithText(TextButton, t.notifTurnOn);
      expect(tester.widget<TextButton>(turnOn).onPressed, isNull);

      await tester.tap(switches().last);
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(turnOn);
      await tester.pumpAndSettle();
      expect(find.byType(NotificationTopicsCard), findsNothing);
      expect(NotificationTopics.of(choices()), ['news']);
      await tester.pump(const Duration(seconds: 1));
      expect(notifications.registered.last, ['news']);
    });

    testWidgets('is shown once, and not now keeps both off', (tester) async {
      await start(tester, const Scaffold());
      await ask(tester);
      await tester.tap(find.text(t.cmNotNow));
      await tester.pumpAndSettle();
      expect(NotificationTopics.of(choices()), isEmpty);
      await ask(tester);
      expect(find.byType(NotificationTopicsCard), findsNothing);
    });

    testWidgets('waits for an open sheet to close', (tester) async {
      await start(tester, const Scaffold());
      showModalBottomSheet<void>(
        context: context,
        builder: (_) => const Text('payment sent'),
      );
      await tester.pumpAndSettle();
      await ask(tester);
      expect(find.byType(NotificationTopicsCard), findsNothing);
      expect(choices().askedNotifTopics, isFalse);

      Navigator.of(context).pop();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(NotificationTopicsCard), findsOneWidget);
      await tester.tap(find.text(t.cmNotNow));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('is not shown when push is off, chosen or signed out',
        (tester) async {
      await start(tester, const Scaffold());
      choices().enablePushNotification = false;
      await ask(tester);
      choices()
        ..enablePushNotification = true
        ..notifNews = true;
      await ask(tester);
      choices().notifNews = false;
      currentSigner = null;
      await ask(tester);
      expect(find.byType(NotificationTopicsCard), findsNothing);
      expect(choices().askedNotifTopics, isFalse);
    });

    testWidgets('waits while a full page such as the composer is open',
        (tester) async {
      await start(tester, const Scaffold());
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const Text('composer')),
      );
      await tester.pumpAndSettle();
      await ask(tester);
      expect(find.byType(NotificationTopicsCard), findsNothing);
      Navigator.of(context).pop();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(NotificationTopicsCard), findsOneWidget);
    });

    testWidgets('registers nothing by being shown', (tester) async {
      await start(tester, const Scaffold());
      await ask(tester);
      await tester.pump(const Duration(seconds: 3));
      expect(choices().askedNotifTopics, isTrue);
      expect(notifications.registered, isEmpty);
    });

    testWidgets('is not shown to another account', (tester) async {
      await start(tester, const Scaffold());
      NotificationTopics.scheduleAsk();
      final other = Keychain.generate();
      currentSigner = Bip340EventSigner(other.private, other.public);
      nostrRepository.currentAppCustomization = AppCustomization(pubkey: 'b');
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(NotificationTopicsCard), findsNothing);
      expect(choices().askedNotifTopics, isFalse);
    });

    testWidgets('is kept for later when the phone blocks notifications',
        (tester) async {
      NotificationTopics.isAllowedByPhone = () async => false;
      await start(tester, const Scaffold());
      await ask(tester);
      expect(find.byType(NotificationTopicsCard), findsNothing);
      expect(choices().askedNotifTopics, isFalse);
    });
  });

  group('registration', () {
    late List<List<dynamic>> sent;
    late List<Completer<bool>> signing;
    late NotificationHelper helper;
    late NostrCore core;

    setUp(() {
      core = nc = NostrCore(db: NostrDB(), loadRemoteCache: false);
      sent = [];
      signing = [];
      helper = NotificationHelper.forTest(
        encodeContent: (_, content) async {
          final turn = Completer<bool>();
          signing.add(turn);
          return await turn.future
              ? Event.partial(pubkey: 'a' * 64, content: content)
              : null;
        },
        sendRegistration: (event) async {
          final map = jsonDecode(event.content) as Map<String, dynamic>;
          sent.add(map['topics'] as List<dynamic>);
          return true;
        },
      );
    });

    tearDown(() async {
      helper.timer?.cancel();
      await core.dispose();
    });

    Future<void> settle() =>
        Future<void>.delayed(const Duration(milliseconds: 20));

    Future<void> register() async {
      unawaited(helper.setNotification('token', [1]));
      await settle();
    }

    test('sends the choices with the device', () async {
      choices().notifNews = true;
      await register();
      signing.single.complete(true);
      await settle();
      expect(sent, [
        ['news'],
      ]);
    });

    test('sends the spam filter switch, and again when it changes', () async {
      final filter = NSpamSafetyService.instance;
      final switches = <Object?>[];
      final helper = NotificationHelper.forTest(
        encodeContent: (_, content) async =>
            Event.partial(pubkey: 'a' * 64, content: content),
        sendRegistration: (event) async {
          switches.add((jsonDecode(event.content) as Map)['spamFilter']);
          return true;
        },
      );
      addTearDown(() => helper.timer?.cancel());
      filter.onEnabledChanged = () => helper.setNotification('token', [1]);
      addTearDown(() => filter.onEnabledChanged = null);

      await helper.setNotification('token', [1]);
      await filter.setEnabled(false);
      await filter.setEnabled(false);
      await filter.setEnabled(true);
      expect(switches, [true, false, true]);
    });

    test('an opt-out during signing replaces the opt-in', () async {
      choices().notifNews = true;
      await register();
      choices().notifNews = false;
      await register();
      expect(signing, hasLength(1));
      signing.first.complete(true);
      await settle();
      expect(sent, isEmpty);
      signing.last.complete(true);
      await settle();
      expect(sent, [<dynamic>[]]);
    });

    test('a refused signature keeps the opt-out for the next try', () async {
      await register();
      signing.first.complete(false);
      await settle();
      expect(sent, isEmpty);
      await register();
      expect(signing, hasLength(1));
      choices().notifMaxMentions = false;
      await register();
      signing.last.complete(true);
      await settle();
      expect(sent, [<dynamic>[]]);
    });

    test('a busy Amber delays a change instead of dropping it', () async {
      helper.forwardedToAmber = true;
      await register();
      expect(signing, isEmpty);
      helper.forwardedToAmber = false;
      await Future<void>.delayed(const Duration(milliseconds: 600));
      signing.single.complete(true);
      await settle();
      expect(sent, hasLength(1));
    });

    test('coming back from Amber does not ask again', () async {
      await register();
      signing.single.complete(true);
      await settle();
      helper.forwardedToAmber = true;
      await register();
      expect(signing, hasLength(1));
      expect(sent, hasLength(1));
    });

    test('nothing is sent for an account that was left', () async {
      choices().notifNews = true;
      await register();
      final other = Keychain.generate();
      currentSigner = Bip340EventSigner(other.private, other.public);
      nostrRepository.currentAppCustomization = AppCustomization(pubkey: 'b');
      await register();
      signing.first.complete(true);
      await settle();
      signing.last.complete(true);
      await settle();
      expect(sent, [<dynamic>[]]);
    });
  });

  for (final isFluid in [false, true]) {
    for (final locale in AppLocale.values) {
      testWidgets('fits a small phone, ${locale.name}, fluid: $isFluid',
          (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        themeCubit = _ThemeCubit(isFluid);

        await start(
          tester,
          const Align(
            alignment: Alignment.bottomCenter,
            child: Material(child: NotificationTopicsCard()),
          ),
          locale: locale,
          textScale: 1.6,
        );
        expect(tester.takeException(), isNull);
        expect(find.text(t.notifTurnOn), findsOneWidget);

        final registration = PushCore.sharedInstance.registration..onFailed();
        addTearDown(registration.stop);
        await start(
          tester,
          const NotificationsCustomization(),
          locale: locale,
          textScale: 1.6,
        );
        await tester.scrollUntilVisible(
          find.text(t.pushRegistrationFailed),
          100,
          scrollable: find.byType(Scrollable).first,
        );
        expect(tester.takeException(), isNull);
        registration.stop();
        await tester.pump();
        expect(find.text(t.pushRegistrationFailed), findsNothing);
        await tester.scrollUntilVisible(
          find.text(t.notifNewsDesc),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(tester.takeException(), isNull);
        expect(find.text(t.notifDigestTitle), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
      });
    }
  }
}
