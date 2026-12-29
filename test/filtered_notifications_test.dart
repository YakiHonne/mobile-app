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
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/logic/contact_list_cubit/contact_list_cubit.dart';
import 'package:yakihonne/logic/metadata_cubit/metadata_cubit.dart';
import 'package:yakihonne/logic/notifications_cubit/notifications_cubit.dart';
import 'package:yakihonne/logic/single_event_cubit/single_event_cubit.dart';
import 'package:yakihonne/logic/spam_filter/nspam_safety_service.dart';
import 'package:yakihonne/logic/theme_cubit/theme_cubit.dart';
import 'package:yakihonne/main.dart';
import 'package:yakihonne/models/app_models/app_customization.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
import 'package:yakihonne/utils/utils.dart';
import 'package:yakihonne/views/notifications_view/notifications_view.dart';
import 'package:yakihonne/views/notifications_view/widgets/filtered_notifications.dart';
import 'package:yakihonne/views/widgets/fluid_switch.dart';
import 'package:yakihonne/views/widgets/link_previewer.dart';

const _previews = String.fromEnvironment('previews');

const _names = {
  'b': 'eth_bonus_4471',
  'c': 'Nadia Brooks',
  'd': 'Lena Ortiz',
  'e': 'Tom Keller',
};

class _Metadata extends MetadataCubit {
  _Metadata() {
    emit(
      MetadataState(
        metadataCache: {
          for (final entry in _names.entries)
            entry.key * 64: Metadata.empty(pubkey: entry.key * 64)
                .copyWith(name: entry.value),
        },
      ),
    );
  }

  final requested = <String>{};

  @override
  void requestMetadata(String pubkey) => requested.add(pubkey);

  @override
  Future<void> loadNip05(List<Metadata> metadatas) async {}
}

class _Events extends Cubit<SingleEventState> implements SingleEventCubit {
  _Events()
      : super(
          const SingleEventState(refresh: false, pollStats: {}, events: {}),
        );

  @override
  Future<Event?> getEvent(
    String id,
    bool r, {
    List<String>? relays,
    String? author,
    int? kind,
  }) async =>
      state.events[id];

  @override
  Event? getProviderEvent(String id, r,
          {List<String>? relays, String? author, int? kind}) =>
      null;

  void add(Event event) => emit(
        SingleEventState(
          refresh: false,
          pollStats: const {},
          events: {...state.events, event.id: event},
        ),
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Contacts extends ContactListCubit {
  @override
  Future<ContactList?> getContactList(String pubkey) async =>
      ContactList(pubkey: pubkey, contacts: ['d' * 64, 'e' * 64]);
}

class _Notifications extends NotificationsCubit {
  Completer<void> history = Completer<void>();
  int loads = 0;

  @override
  Future<void> loadHistory({
    bool force = false,
    bool restoreSnapshot = false,
  }) {
    loads++;
    return history.future;
  }

  void show(List<Event> events, Set<String> filteredIds) => emit(
        state.copyWith(
          events: events,
          filteredIds: filteredIds,
          isLoading: false,
        ),
      );
}

void main() {
  const spam = 'XMAS ETH GIVEAWAY! Collect your ETH prize before midnight';
  const mistake = 'Thanks for the tip, changing the relay fixed it for me.';
  final filter = NSpamSafetyService.instance;
  late _Notifications cubit;
  late List<Event> events;
  late String me;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    localDatabaseRepository = LocalDatabaseRepository();
    final keys = Keychain.generate();
    currentSigner = Bip340EventSigner(keys.private, keys.public);
    me = keys.public;
    themeCubit = ThemeCubit();
    nostrRepository = NostrDataRepository()
      ..currentAppCustomization = AppCustomization(pubkey: me);
    metadataCubit = _Metadata();
    singleEventCubit = _Events();
    contactListCubit = _Contacts();
    notificationsCubit = cubit = _Notifications();
    filter
      ..scoreAuthors = (histories) async {
        return {
          for (final entry in histories.entries)
            entry.key: entry.value.any(
              (n) => n.content.contains('GIVEAWAY') || n.content == mistake,
            )
                ? 0.95
                : 0.1,
        };
      }
      ..savedFollowers = ((authors, _) async => {})
      ..relayFollowers = ((_, __) async =>
          (followers: const <String, int>{}, isComplete: true))
      ..addListener(cubit.refreshFiltered);

    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    Event note(int id, String from, String content) => Event.partial(
          pubkey: from * 64,
          content: content,
          createdAt: now - id * 240,
          tags: [
            ['p', me],
          ],
        )..id = '$id'.padLeft(64, '0');
    events = [
      note(1, 'b', spam),
      note(2, 'd', 'Agreed, the new relay list made my feed much faster.'),
      note(3, 'c', mistake),
      note(4, 'b', '$spam, last hours'),
      note(5, 'e', 'Does this also work on Android tablets?'),
    ];
  });

  tearDown(() {
    filter.removeListener(cubit.refreshFiltered);
    currentSigner = null;
  });

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    Size size = const Size(390, 780),
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      TranslationProvider(
        child: MultiBlocProvider(
          providers: [
            BlocProvider<MetadataCubit>.value(value: metadataCubit),
            BlocProvider<ThemeCubit>.value(value: themeCubit),
            BlocProvider<SingleEventCubit>.value(value: singleEventCubit),
            BlocProvider<NotificationsCubit>.value(value: cubit),
          ],
          child: MaterialApp(
            theme: themeCubit.state.theme,
            builder: (_, child) => ResponsiveBreakpoints.builder(
              breakpoints: AppConstants.responsiveBreakpoints,
              child: child!,
            ),
            home: RepaintBoundary(child: child),
          ),
        ),
      ),
    );
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 600)),
    );
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Widget list({int index = 0}) => Scaffold(
        body: SelectedNotifications(
          index: index,
          scrollController: ScrollController(),
        ),
      );

  void showAll({bool filtered = true}) => cubit.show(
        events,
        filtered
            ? {
                for (final e in events)
                  if ('bc'.contains(e.pubkey[0])) e.id,
              }
            : {},
      );

  Finder textOf(String text) => find.textContaining(text, findRichText: true);

  testWidgets('the row counts the spam and the list leaves it out',
      (tester) async {
    showAll();
    await pump(tester, list());
    expect(find.text(t.filteredNotifications), findsOneWidget);
    expect(find.text(t.seePotentialSpams(count: 3)), findsOneWidget);
    expect(textOf('Lena Ortiz'), findsOneWidget);
    expect(textOf('eth_bonus'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  Event event(int id, int kind, String content, List<List<String>> tags,
          {String? from}) =>
      Event.partial(
        pubkey: from ?? 'd' * 64,
        kind: kind,
        content: content,
        createdAt: 1000,
        tags: tags,
      )..id = '$id'.padLeft(64, '0');

  List<List<String>> commentTags(int root, String rootPubkey) => [
        ['E', '$root'.padLeft(64, '0'), '', rootPubkey],
        ['K', '1'],
        ['P', rootPubkey],
        ['e', '99'.padLeft(64, '0'), '', rootPubkey],
        ['k', '1111'],
        ['p', me],
      ];

  testWidgets('a comment shows who wrote it and its text', (tester) async {
    (singleEventCubit as _Events)
      ..add(event(70, EventKind.TEXT_NOTE, 'My note', const [], from: me))
      ..add(event(71, EventKind.TEXT_NOTE, 'Their note', const []));
    cubit.show([
      event(80, EventKind.COMMENT, 'On my note', commentTags(70, me)),
      event(81, EventKind.COMMENT, 'On their note', commentTags(71, 'd' * 64)),
      event(82, EventKind.COMMENT, 'Parent missing', commentTags(72, me)),
    ], {});
    await pump(tester, list());
    expect(textOf('Lena Ortiz commented on your note'), findsOneWidget);
    expect(
      textOf('Lena Ortiz commented on a note you were mentioned in'),
      findsOneWidget,
    );
    expect(textOf('Lena Ortiz mentioned you in a comment'), findsOneWidget);
    for (final text in ['On my note', 'On their note', 'Parent missing']) {
      expect(textOf(text), findsWidgets, reason: text);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('a comment on something else still shows its text',
      (tester) async {
    (singleEventCubit as _Events).add(
      event(74, EventKind.HIGHLIGHT, 'Marked text', const [], from: me),
    );
    cubit.show([
      event(85, EventKind.COMMENT, 'On my highlight', commentTags(74, me)),
    ], {});
    await pump(tester, list());
    expect(textOf('undefined'), findsNothing);
    expect(textOf('Lena Ortiz mentioned you in a comment'), findsOneWidget);
    expect(textOf('On my highlight'), findsWidgets);
  });

  testWidgets('a quote of an article without a title shows the quote',
      (tester) async {
    (singleEventCubit as _Events).add(
      event(
          73,
          EventKind.LONG_FORM,
          'Body',
          const [
            ['d', 'x'],
          ],
          from: me)
        ..id = 'x',
    );
    cubit.show([
      event(83, EventKind.TEXT_NOTE, 'Worth reading', [
        ['q', '${EventKind.LONG_FORM}:$me:x'],
        ['p', me],
      ]),
    ], {});
    await pump(tester, list());
    expect(textOf('Lena Ortiz quoted your article'), findsOneWidget);
    expect(textOf('Worth reading'), findsWidgets);
  });

  testWidgets('a filtered note is text only and loads nothing', (tester) async {
    final spamNote = event(
      84,
      EventKind.COMMENT,
      'GIVEAWAY https://spam.example/win and https://spam.example/a.png '
      ':free: nostr:${Nip19.encodePubkey('7' * 64)}',
      [
        ...commentTags(70, me),
        ['emoji', 'free', 'https://spam.example/free.png'],
      ],
      from: 'b' * 64,
    );
    cubit.show([spamNote], {spamNote.id});
    await pump(tester, const FilteredNotificationsPage());
    expect(textOf('GIVEAWAY https://spam.example/win'), findsOneWidget);
    expect(find.byType(ParsedText), findsNothing);
    expect(find.byType(LinkPreviewer), findsNothing);
    expect(textOf('a.png'), findsNothing);
    expect(textOf('free.png'), findsNothing);
    final metadata = metadataCubit as _Metadata;
    expect(metadata.requested, isNot(contains('7' * 64)));

    Metadata sender() =>
        Metadata.empty(pubkey: 'b' * 64).copyWith(nip05: 'a@spam.example');
    expect(metadata.filteredMetadataForNip05Search([sender()]), isEmpty);
    metadata.resumeNip05('b' * 64);
    expect(metadata.filteredMetadataForNip05Search([sender()]), hasLength(1));
  });

  testWidgets('pull to refresh ends when the load ends', (tester) async {
    showAll();
    await pump(tester, list());
    final controller =
        tester.widget<SmartRefresher>(find.byType(SmartRefresher)).controller;
    for (var i = 1; i <= 2; i++) {
      cubit.history = Completer<void>();
      await tester.fling(
        find.byType(FilteredNotificationsRow),
        const Offset(0, 400),
        1200,
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(seconds: 1));
      expect(cubit.loads, i);
      expect(controller.isRefresh, isTrue);
      cubit.history.complete();
      await tester.pump();
      expect(controller.isRefresh, isFalse);
      await tester.pumpAndSettle();
    }
  });

  testWidgets('only All, Mentions and Replies have the row', (tester) async {
    nostrRepository.currentAppCustomization!
      ..notifFollowings = true
      ..notifZaps = true
      ..notifMentionsReplies = true;
    for (var index = 0; index < 5; index++) {
      cubit.setIndex(index);
      showAll();
      await pump(tester, list(index: index));
      expect(
        find.byType(FilteredNotificationsRow),
        [0, 1, 3].contains(index) ? findsOneWidget : findsNothing,
        reason: 'tab $index',
      );
    }
  });

  testWidgets('no spam, no row', (tester) async {
    showAll(filtered: false);
    await pump(tester, list());
    expect(find.byType(FilteredNotificationsRow), findsNothing);
    expect(textOf('eth_bonus'), findsNWidgets(2));
  });

  testWidgets('only spam still shows the row above the empty text',
      (tester) async {
    events.removeWhere((e) => 'de'.contains(e.pubkey[0]));
    showAll();
    await pump(tester, list());
    expect(find.byType(FilteredNotificationsRow), findsOneWidget);
    expect(find.text(t.noNotificationCanBeFound), findsOneWidget);
  });

  testWidgets('"Not spam" restores every note of that person, with undo',
      (tester) async {
    showAll();
    await pump(tester, const FilteredNotificationsPage());
    expect(find.text(t.notSpam), findsNWidgets(3));

    await tester.tap(find.text(t.notSpam).first);
    await settle(tester);
    expect(filter.isAuthorSafelisted('b' * 64), isTrue);
    expect(find.text(t.undo), findsNWidgets(2));
    expect(find.text(t.spamRestored), findsNWidgets(2));
    expect(find.text(t.notSpam), findsOneWidget);
    expect(cubit.state.filteredIds, {events[2].id});

    await tester.tap(find.text(t.undo).first);
    await settle(tester);
    expect(filter.isAuthorSafelisted('b' * 64), isFalse);
    expect(find.text(t.notSpam), findsNWidgets(3));
    expect(cubit.state.filteredIds, hasLength(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the switch turns the filter off and on', (tester) async {
    showAll();
    await pump(tester, const FilteredNotificationsPage());
    tester.widget<FluidSwitch>(find.byType(FluidSwitch)).onChanged(false);
    await settle(tester);
    expect(find.text(t.spamFilterOff), findsOneWidget);
    expect(find.text(t.notSpam), findsNothing);
    expect(cubit.state.filteredIds, isEmpty);

    tester.widget<FluidSwitch>(find.byType(FluidSwitch)).onChanged(true);
    await settle(tester);
    expect(find.text(t.notSpam), findsNWidgets(3));
  });

  testWidgets('nothing filtered shows the empty text', (tester) async {
    showAll(filtered: false);
    await pump(tester, const FilteredNotificationsPage());
    expect(find.text(t.filteredNotificationsEmpty), findsOneWidget);
  });

  testWidgets('fits every language on a small phone', (tester) async {
    addTearDown(() => LocaleSettings.setLocaleSync(AppLocale.en));
    showAll();
    for (final locale in AppLocale.values) {
      await tester.runAsync(() => LocaleSettings.setLocale(locale));
      for (final isFluid in [false, true]) {
        themeCubit.setFluidMode(isFluid);
        await pump(tester, list(), size: const Size(320, 640));
        await pump(
          tester,
          const FilteredNotificationsPage(),
          size: const Size(320, 640),
        );
        expect(tester.takeException(), isNull, reason: locale.languageCode);
      }
    }
  });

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
        for (final weight in ['Regular', 'Medium', 'SemiBold', 'ExtraBold'])
          'assets/fonts/DMSans-$weight.ttf',
      ]);
      await load(
        'packages/lucide_icons_flutter/Lucide',
        [Platform.environment['LUCIDE']!],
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
        final name = '${mode.name}-${isFluid ? 'fluid' : 'normal'}';
        themeCubit.setFluidMode(isFluid);
        showAll();
        await pump(tester, list());
        await save('$name-1-list');
        await pump(tester, const FilteredNotificationsPage());
        await save('$name-2-filtered');
        await tester.tap(find.text(t.notSpam).at(1));
        await settle(tester);
        await save('$name-3-restored');
        await tester.runAsync(() => filter.markAuthorSpam('c' * 64));
        await tester.runAsync(() => filter.setEnabled(false));
        await settle(tester);
        await save('$name-4-off');
        await tester.runAsync(() => filter.setEnabled(true));
        showAll(filtered: false);
        await pump(tester, const FilteredNotificationsPage());
        await save('$name-5-empty');
      }
    }
  });
}
