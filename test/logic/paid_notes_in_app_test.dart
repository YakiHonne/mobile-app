import 'dart:async';
import 'dart:convert';

import 'package:bot_toast/bot_toast.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/db/nostr_cache_manager.dart';
import 'package:nostr_core_enhanced/models/app_shared_settings.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/nostr_core.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/logic/app_settings_manager_cubit/app_settings_manager_cubit.dart';
import 'package:yakihonne/logic/contact_list_cubit/contact_list_cubit.dart';
import 'package:yakihonne/logic/leading_cubit/leading_cubit.dart';
import 'package:yakihonne/logic/notifications_cubit/notifications_cubit.dart';
import 'package:yakihonne/logic/paid_notes_cubit/paid_notes_cubit.dart';
import 'package:yakihonne/logic/points_management_cubit/points_management_cubit.dart';
import 'package:yakihonne/logic/settings_cubit/settings_cubit.dart';
import 'package:yakihonne/logic/subscription_cubit/subscription_cubit.dart';
import 'package:yakihonne/logic/theme_cubit/theme_cubit.dart';
import 'package:yakihonne/logic/wallets_manager_cubit/wallets_manager_cubit.dart';
import 'package:yakihonne/logic/write_note_cubit/write_note_cubit.dart';
import 'package:yakihonne/models/app_client_model.dart';
import 'package:yakihonne/models/app_models/app_customization.dart';
import 'package:yakihonne/models/app_models/extended_model.dart';
import 'package:yakihonne/models/detailed_note_model.dart';
import 'package:yakihonne/models/event_relation.dart';
import 'package:yakihonne/models/mute_model.dart';
import 'package:yakihonne/models/wot_configuration.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
import 'package:yakihonne/utils/utils.dart';
import 'package:yakihonne/views/dashboard_view/widgets/dashboard_items.dart';
import 'package:yakihonne/views/notifications_view/widgets/notification_event_quote.dart';
import 'package:yakihonne/views/write_note_view/widgets/paid_note_process.dart';

import '../support/fake_api_server.dart';

const _path = '/api/v1/paid-notes/check';
final _friend = 'c' * 64;

class _Db implements NostrDB {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      invocation.memberName == #loadEvents
          ? Future.value(<Event>[])
          : Future<void>.value();
}

class _Core implements NostrCore {
  @override
  NostrDB db = _Db();

  final filters = <Filter>[];
  List<Event> relayEvents = [];

  @override
  List<String> missingRelays(List<String> relays) => const [];

  @override
  Future<String> doQuery(
    List<Filter> filters,
    List<String> relays, {
    int timeOut = 5,
    bool includeExpired = true,
    EventsSource source = EventsSource.cacheFirst,
    void Function()? onFinished,
    void Function(Event, String)? eventCallBack,
    void Function(String, OKEvent, String, List<String>)? eoseCallBack,
    int? startingTimeout,
    Duration? connectTimeout,
  }) async {
    this.filters.addAll(filters);
    final filter = filters.first;
    final found = relayEvents
        .where(
          (e) =>
              e.createdAt >= (filter.since ?? 0) &&
              e.createdAt <= (filter.until ?? 1 << 40),
        )
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    for (final event in found.take(filter.limit ?? found.length)) {
      eventCallBack?.call(event, 'r');
    }
    for (final relay in relays) {
      eoseCallBack?.call('q', OKEvent('q', true, ''), relay, const []);
    }
    onFinished?.call();
    return 'q';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Nostr extends Fake implements NostrDataRepository {
  @override
  bool get isMainCubitReady => false;
  @override
  String get paidNoteWallet => 'pay@example.test';
  @override
  MuteModel muteModel = MuteModel.empty();
  @override
  AppCustomization? get currentAppCustomization => null;
  @override
  Stream<AppCustomization> get appCustomizationStream => const Stream.empty();
  @override
  Stream<MuteModel> get mutesStream => const Stream.empty();
  @override
  Stream<Set<String>> get deletedNotesStream => const Stream.empty();
  @override
  List<CommonFeedTypes> getLeadingFeedTypes() => const [];
  @override
  bool getLeadingShowSuggestions() => false;
  @override
  WotConfiguration getWotConfiguration(String pubkey) => WotConfiguration(
        pubkey: pubkey,
        threshold: 5,
        notifications: false,
        privateMessages: false,
        postActions: false,
      );
}

class _Settings extends Fake implements SettingsCubit {
  @override
  bool? get gossip => false;
  @override
  SettingsState get state => _SettingsState();
}

class _SettingsState extends Fake implements SettingsState {
  @override
  Map<String, AppClientModel> get appClients => {};
}

class _Sources extends AppSettingsManagerCubit {
  _Sources() {
    emit(
      state.copyWith(
        selectedNotesSource: const MapEntry(SOURCE_PAID, SOURCE_PAID),
      ),
    );
  }

  @override
  MapEntry<AppContentSource, MapEntry<String, dynamic>>
      getNotesSelectedSource() =>
          MapEntry(AppContentSource.community, state.selectedNotesSource);

  @override
  String? getNoteSourceRelay() => null;
}

class _Subscription extends SubscriptionCubit {
  bool premium = false;

  @override
  bool get isPremium => premium;
}

class _WalletState extends Fake implements WalletsManagerState {
  @override
  bool get hasSelectedWallet => false;
  @override
  String get defaultExternalWallet => '';
  @override
  bool get isLoading => false;
  @override
  bool get isLnurlAvailable => false;
  @override
  String get lnurl => '';
}

class _Wallets extends Cubit<WalletsManagerState>
    implements WalletsManagerCubit {
  _Wallets() : super(_WalletState());

  final invoices = <(int, String)>[];
  Function(String)? fail;

  @override
  void resetInvoice() {}

  @override
  Future<void> generateZapInvoice({
    required int sats,
    required Metadata user,
    required String comment,
    required Function(String) onFailure,
    String? eventId,
    String? aTag,
    bool? removeNostrEvent,
    Function(String)? onSuccess,
    List<List<String>>? extraTags,
    List<String> receiptRelays = const [],
  }) async {
    invoices.add((sats, comment));
    fail = onFailure;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Points extends Cubit<PointsManagementState>
    implements PointsManagementCubit {
  _Points() : super(_PointsState());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _PointsState extends Fake implements PointsManagementState {
  @override
  int get consumablePoints => 5000;
}

int _lastId = 0;

Event _note(
  String content, {
  bool hasLabel = true,
  String? pubkey,
  int kind = EventKind.TEXT_NOTE,
  int? at,
  List<List<String>> tags = const [],
}) =>
    Event(
      id: (++_lastId).toRadixString(16).padLeft(64, '0'),
      pubkey: pubkey ?? _friend,
      createdAt: at ?? Helpers.now - _lastId,
      kind: kind,
      tags: [
        if (hasLabel) ['l', 'FLASH NEWS'],
        ...tags,
      ],
      content: content,
      sig: '',
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeApiServer server;
  late _Core core;
  late _Subscription subscription;
  late Set<String> paid;
  late String me;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    localDatabaseRepository = LocalDatabaseRepository();
    final user = Keychain.generate();
    me = user.public;
    server = await FakeApiServer.start(user, Keychain.generate());
    server.openPaths.add(_path);
    paid = {};
    server.respond = (request) => answerOf(200, {
          'paid': [
            for (final note in (request.data as Map)['notes'] as List)
              if (paid.contains(note['id'])) note['id'],
          ],
        });
    nc = core = _Core();
    nostrRepository = _Nostr();
    settingsCubit = _Settings();
    themeCubit = ThemeCubit();
    contactListCubit = ContactListCubit();
    subscriptionCubit = subscription = _Subscription();
    appSettingsManagerCubit = _Sources();
    currentUserRelayList = UserRelayList(
      pubkey: me,
      relays: {'wss://r.test': ReadWriteMarker.readWrite},
      createdAt: 0,
      refreshedTimestamp: 0,
    );
    paidNotesCubit = PaidNotesCubit();
    addTearDown(() => paidNotesCubit.close());
  });

  group('the label is only a claim', () {
    test('a note claims it with the label, not with the old mark', () {
      final old = _note('old', tags: [
        ['yaki_flash_news', 'x'],
      ]);
      final onlyMark = _note('mark', hasLabel: false, tags: [
        ['yaki_flash_news', 'x'],
      ]);

      expect(DetailedNoteModel.fromEvent(old).paidClaim, (
        id: old.id,
        pubkey: old.pubkey,
      ));
      expect(DetailedNoteModel.fromEvent(onlyMark).paidClaim, isNull);
      expect(ExtendedEvent.fromEv(old).claimsPaid(), isTrue);
      expect(ExtendedEvent.fromEv(onlyMark).claimsPaid(), isFalse);
    });

    testWidgets('the dashboard says "Paid" only after the answer',
        (tester) async {
      final note = _note('Hello');
      await tester.pumpWidget(
        TranslationProvider(
          child: MaterialApp(
            theme: themeCubit.state.theme,
            home: Scaffold(
              body: DashboardItemRow(
                item: DashboardItem.of(DetailedNoteModel.fromEvent(note))!,
                showStats: false,
                menu: const SizedBox(),
              ),
            ),
          ),
        ),
      );
      expect(find.textContaining('Paid'), findsNothing);

      paid = {note.id};
      await tester.runAsync(
        () => paidNotesCubit.check([(id: note.id, pubkey: note.pubkey)]),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.textContaining('Paid'), findsOneWidget);
    });

    testWidgets('a notification says "paid note" only after the answer',
        (tester) async {
      final note = _note('Mine', pubkey: me);
      final reaction = _note(
        '+',
        hasLabel: false,
        kind: EventKind.REACTION,
        tags: [
          ['e', note.id],
          ['p', me],
        ],
      );
      await tester.pumpWidget(
        TranslationProvider(
          child: MaterialApp(
            home: Scaffold(
              body: NotificationEventMain(
                event: note,
                mainEvent: EventRelation.fromEvent(reaction),
                metadata: Metadata.empty(pubkey: _friend).copyWith(name: 'Ali'),
                onClick: () {},
              ),
            ),
          ),
        ),
      );
      String text() => tester
          .widgetList<RichText>(find.byType(RichText))
          .map((w) => w.text.toPlainText())
          .join();
      expect(text(), contains('to your note'));

      paid = {note.id};
      await tester.runAsync(
        () => paidNotesCubit.check([(id: note.id, pubkey: note.pubkey)]),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(text(), contains('to your paid note'));
    });
  });

  group('sponsored notes', () {
    Future<List<String>> ads(LeadingCubit cubit) async {
      await cubit.ensurePaidNoteAdsLoaded();
      return cubit.state.paidNoteAds.map((e) => e.content).toList();
    }

    LeadingCubit build() {
      final cubit = LeadingCubit();
      addTearDown(cubit.close);
      return cubit;
    }

    test('only confirmed notes fill the slots', () async {
      core.relayEvents = [_note('faked'), _note('real'), _note('also faked')];
      paid = {core.relayEvents[1].id};

      expect(await ads(build()), ['real']);
    });

    test('250 faked notes do not push out a real one', () async {
      core.relayEvents = [
        for (var i = 0; i < 250; i++) _note('faked'),
        _note('real'),
      ];
      paid = {core.relayEvents.last.id};

      expect(await ads(build()), ['real']);
    });

    test('with the backend off no slot is filled and it is not hammered',
        () async {
      core.relayEvents = [_note('real')];
      paid = {core.relayEvents.single.id};
      server.failure = DioExceptionType.connectionError;
      final cubit = build();

      expect(await ads(cubit), isEmpty);
      final asked = core.filters.length;
      expect(await ads(cubit), isEmpty);
      expect(core.filters, hasLength(asked));
      expect(server.requests, hasLength(1));
      expect(
        await localDatabaseRepository.getPaidNoteAdsLastFetchedAt(),
        0,
      );
    });

    test('the paid feed shows only confirmed notes', () async {
      core.relayEvents = [_note('faked'), _note('real')];
      paid = {core.relayEvents.last.id};
      final cubit = build();

      await cubit.buildLeadingFeedFromCommunity(isAdding: false);
      expect(cubit.state.content.map((e) => e.content), ['real']);

      await cubit.buildLeadingFeedFromCommunity(isAdding: true);
      expect(cubit.state.content.map((e) => e.content), ['real']);
    });
  });

  group('the notification list', () {
    late NotificationsCubit cubit;

    setUp(() {
      cubit = NotificationsCubit()..loadNotifications();
      addTearDown(cubit.close);
    });

    Future<List<String>> receive(Event event) async {
      await cubit.addCommunityEvent(event, me);
      await Future<void>.delayed(const Duration(milliseconds: 320));
      return cubit.state.shownEvents.map((e) => e.content).toList();
    }

    test('a faked paid note of a follow neither shows nor lights the dot',
        () async {
      expect(await receive(_note('faked')), isEmpty);
      expect(cubit.state.isRead, isTrue);
    });

    test('a confirmed one shows and lights the dot', () async {
      final note = _note('real');
      paid = {note.id};
      expect(await receive(note), ['real']);
      expect(cubit.state.isRead, isFalse);
    });

    test('a real one missed by the backend lights the dot once confirmed',
        () async {
      final note = _note('real');
      paid = {note.id};
      server.failure = DioExceptionType.connectionError;
      expect(await receive(note), isEmpty);
      expect(cubit.state.isRead, isTrue);

      server.failure = null;
      await paidNotesCubit.check(
        [(id: note.id, pubkey: note.pubkey)],
        retryNow: true,
      );
      await Future<void>.delayed(const Duration(milliseconds: 320));
      expect(cubit.state.shownEvents.single.content, 'real');
      expect(cubit.state.isRead, isFalse);
    });

    test('a note that mentions me shows with any label', () async {
      server.failure = DioExceptionType.connectionError;
      final note = _note('hi', tags: [
        ['p', me],
      ]);
      expect(await receive(note), ['hi']);
      expect(server.requests, isEmpty);
    });
  });

  group('writing a paid note', () {
    Future<(WriteNoteCubit, bool)> post(
      WidgetTester tester, {
      EventSigner? signer,
    }) async {
      await tester.pumpWidget(
        TranslationProvider(
          child: MaterialApp(
            builder: BotToastInit(),
            navigatorObservers: [BotToastNavigatorObserver()],
            home: const SizedBox(),
          ),
        ),
      );
      final cubit = WriteNoteCubit(null, isMention: false, isQuote: false);
      addTearDown(cubit.close);
      var asksToPay = false;
      await tester.runAsync(
        () => cubit.postNote(
          content: 'Buy this',
          onSuccess: (_) {},
          isPaid: true,
          useSourceRelay: false,
          signer: signer ?? currentSigner!,
          onPaymentProcess: () => asksToPay = true,
        ),
      );
      await tester.pumpAndSettle(const Duration(seconds: 1));
      return (cubit, asksToPay);
    }

    testWidgets('it carries only the label', (tester) async {
      final (cubit, asksToPay) = await post(tester);
      final tags = cubit.toBeSubmittedEvent!.tags;

      expect(asksToPay, isTrue);
      expect(
        tags.where((t) => t.first == 'l').toList(),
        [
          ['l', 'FLASH NEWS'],
        ],
      );
      expect(tags.where((t) => t.first == 'yaki_flash_news'), isEmpty);
    });

    testWidgets('Premium does not cover a note of another account',
        (tester) async {
      subscription.premium = true;
      final other = Keychain.generate();

      final (cubit, asksToPay) = await post(
        tester,
        signer: Bip340EventSigner(other.private, other.public),
      );

      expect(asksToPay, isTrue);
      expect(cubit.toBeSubmittedEvent!.pubkey, other.public);
    });
  });

  group('after the payment stream says paid', () {
    late WriteNoteCubit cubit;
    late Event note;
    late List<FakeAnswer> statuses;

    List<RequestOptions> statusCalls() => server.requests
        .where((r) => r.uri.path == '/api/v1/paid-notes/status/${note.id}')
        .toList();

    setUp(() {
      note = _note('mine');
      statuses = [];
      cubit = WriteNoteCubit(null, isMention: false, isQuote: false)
        ..toBeSubmittedEvent = note
        ..relays = const [];
      addTearDown(cubit.close);
      server
        ..openPaths.addAll([
          '/api/v1/paid-notes/payment-stream/${note.id}',
          '/api/v1/paid-notes/status/${note.id}',
        ])
        ..respond = (request) => request.uri.path.contains('payment-stream')
            ? (
                status: 200,
                body: 'data: {"status":"paid"}\n\n',
                headers: const <String, String>{},
              )
            : statuses.length > 1
                ? statuses.removeAt(0)
                : statuses.single;
    });

    Future<List<PaidNoteVerification>> verify() async {
      final steps = <PaidNoteVerification>[];
      final sub = cubit.stream.listen((s) => steps.add(s.verification));
      await runZonedGuarded(cubit.verifyAndPublish, (_, __) {});
      await sub.cancel();
      return steps;
    }

    test('it is published only after the author is confirmed', () async {
      statuses = [
        answerOf(200, {'status': 'paid'}),
      ];

      unawaited(verify());
      await cubit.stream
          .firstWhere((s) => s.verification == PaidNoteVerification.publishing);

      expect(statusCalls().single.uri.queryParameters, {'author': _friend});
    });

    test('a payment in another name is not published', () async {
      statuses = [
        answerOf(200, {'status': 'unpaid'}),
      ];

      expect(await verify(), isNot(contains(PaidNoteVerification.publishing)));
      expect(cubit.state.verification, PaidNoteVerification.awaitingConfirm);
      expect(cubit.state.paymentStatus, 'paid');
      expect(statusCalls(), hasLength(3));
    });

    test('a busy or broken answer is asked again', () async {
      statuses = [
        answerOf(429, {'message': 'Too many requests'}),
        (status: 200, body: '"broken', headers: const <String, String>{}),
        answerOf(200, {'status': 'paid'}),
      ];

      unawaited(verify());
      await cubit.stream
          .firstWhere((s) => s.verification == PaidNoteVerification.publishing);

      expect(statusCalls(), hasLength(3));
    });

    test('closing the sheet meanwhile publishes nothing', () async {
      statuses = [
        answerOf(200, {'status': 'unpaid'}),
        answerOf(200, {'status': 'paid'}),
      ];

      final steps = verify();
      await cubit.stream.firstWhere((s) => s.paymentStatus == 'paid');
      cubit.resetVerification();

      expect(await steps, isNot(contains(PaidNoteVerification.publishing)));
      expect(cubit.state.verification, PaidNoteVerification.idle);
    });
  });

  group('the payment sheet', () {
    Future<_Wallets> open(WidgetTester tester, Event note) async {
      const pathStream = '/api/v1/paid-notes/payment-stream/';
      server
        ..openPaths.add('$pathStream${note.id}')
        ..respond = (_) => answerOf(404, {});
      pointsManagementCubit = _Points();
      final cubit = WriteNoteCubit(null, isMention: false, isQuote: false)
        ..toBeSubmittedEvent = note;
      final wallets = _Wallets();
      addTearDown(cubit.close);
      addTearDown(wallets.close);
      addTearDown(pointsManagementCubit.close);
      await tester.pumpWidget(
        TranslationProvider(
          child: MaterialApp(
            theme: themeCubit.state.theme,
            home: ResponsiveBreakpoints.builder(
              breakpoints: const [
                Breakpoint(start: 0, end: 2000, name: MOBILE)
              ],
              child: MultiBlocProvider(
                providers: [
                  BlocProvider<WriteNoteCubit>.value(value: cubit),
                  BlocProvider<WalletsManagerCubit>.value(value: wallets),
                ],
                child: const Scaffold(body: PaidNoteProcess(checkZap: false)),
              ),
            ),
          ),
        ),
      );
      return wallets;
    }

    testWidgets('a payment that was seen never leads to a second one',
        (tester) async {
      final note = _note('mine', pubkey: me);
      final wallets = await open(tester, note);
      const api = '/api/v1/paid-notes';
      server
        ..openPaths.add('$api/status/${note.id}')
        ..respond = (request) => request.uri.path.contains('payment-stream')
            ? (
                status: 200,
                body: 'data: {"status":"paid"}\n\n',
                headers: const <String, String>{},
              )
            : answerOf(200, {'status': 'unpaid'});
      await tester.tap(find.text('⚡ Sats'));
      await tester.pump(const Duration(milliseconds: 300));

      await tester.runAsync(() async {
        await tester.tap(find.text('Get invoice'));
        await Future<void>.delayed(const Duration(milliseconds: 2600));
      });
      await tester.pump();
      wallets.fail!('wallet error');
      await tester.pump();

      void expectOnlyCheck() {
        expect(find.byIcon(LucideIcons.chevronLeft), findsNothing);
        expect(find.text('Get invoice'), findsNothing);
        expect(find.textContaining("didn't pay"), findsNothing);
        expect(find.text('Check Payment Status'), findsNWidgets(2));
      }

      expectOnlyCheck();

      await tester.runAsync(() async {
        await tester.tap(find.text('Check Payment Status').last);
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await tester.pump();
      expectOnlyCheck();
    });

    testWidgets('my own note can be paid with points', (tester) async {
      await open(tester, _note('mine', pubkey: me));
      expect(find.text('POINTS'), findsOneWidget);
    });

    testWidgets('a note of another account is paid in its own name',
        (tester) async {
      subscription.premium = true;
      final note = _note('theirs');
      final wallets = await open(tester, note);
      expect(find.text('POINTS'), findsNothing);
      expect(find.text('800'), findsOneWidget);

      await tester.runAsync(() async {
        await tester.tap(find.text('Get invoice'));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump();

      final (sats, comment) = wallets.invoices.single;
      expect(sats, 800);
      expect(decodeGiftToken(comment), {
        'pubkey': note.pubkey,
        'note_id': note.id,
      });
    });
  });

  test('the invoice and gift text has three parts and no signature', () {
    final payload = {'pubkey': me, 'note_id': 'a' * 64, 'm': 'é ✓ ??>>'};
    final token = encodeUnsignedToken(payload);
    final parts = token.split('.');

    expect(parts, hasLength(3));
    expect(parts.last, 'unsigned');
    expect(token, matches(RegExp(r'^[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.\w+$')));
    expect(
      jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts.first))),
      ),
      {'typ': 'JWT', 'alg': 'HS256'},
    );
    expect(decodeGiftToken(token), payload);
    expect(decodeGiftToken('${parts[0]}.${parts[1]}.c2lnbmF0dXJl'), payload);
  });
}
