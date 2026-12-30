import 'dart:async';

import 'package:bot_toast/bot_toast.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/nostr_core.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/globals.dart';
import 'package:yakihonne/i18n/translations/translations.g.dart';
import 'package:yakihonne/logic/points_management_cubit/points_management_cubit.dart';
import 'package:yakihonne/logic/subscription_cubit/subscription_cubit.dart';
import 'package:yakihonne/logic/theme_cubit/theme_cubit.dart';
import 'package:yakihonne/logic/wallets_manager_cubit/wallets_manager_cubit.dart';
import 'package:yakihonne/models/app_models/app_customization.dart';
import 'package:yakihonne/models/redeem_result.dart';
import 'package:yakihonne/models/subscription_models.dart';
import 'package:yakihonne/models/wallet_model.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
import 'package:yakihonne/utils/bot_toast_util.dart';
import 'package:yakihonne/utils/constants.dart';
import 'package:yakihonne/utils/global_keys.dart';
import 'package:yakihonne/views/dm_view/widgets/dm_redeem_widget.dart';
import 'package:yakihonne/views/subscription_view/widgets/usage_section.dart';
import 'package:yakihonne/views/wallet_view/redeem_code_view/redeem_code_result.dart';
import 'package:yakihonne/views/wallet_view/redeem_code_view/redeem_code_view.dart';

import 'support/fake_api_server.dart';

const _path = '/api/v1/points/codes/redeem';
const _code = 'YR-AB12CD34';

class _Theme extends Fake implements ThemeCubit {
  _Theme({this.isFluid = false});

  final bool isFluid;

  @override
  bool get isDark => false;

  @override
  ThemeState get state => ThemeState(
        textScaleFactor: 1,
        mode: AppThemeMode.graphite,
        isFluid: isFluid,
        fluidCards: false,
        glassQuality: GlassQuality.minimal,
        theme: ThemeData.light(),
        primaryColor: Colors.orange,
      );

  @override
  Stream<ThemeState> get stream => const Stream.empty();
}

class _Wallets extends WalletsManagerCubit {
  int balanceRequests = 0;

  void use(String? address) {
    final wallet = NostrWalletConnectModel.fromMap({
      'id': 'w',
      'kind': 1,
      'connectionString': 'nostr+walletconnect://w?secret=made-up',
      'relays': const ['wss://relay.example.com'],
      'secret': 'made-up',
      'walletPubkey': 'pubkey',
      'lud16': address ?? '',
      'permissions': const <String>[],
    });
    emit(state.copyWith(wallets: {'w': wallet}, selectedWalletId: 'w'));
  }

  @override
  void requestBalance() => balanceRequests++;
}

class _Subscription extends Cubit<SubscriptionState>
    implements SubscriptionCubit {
  _Subscription()
      : super(
          const SubscriptionState(
            subscriptionStatus: SubscriptionStatus(active: true),
          ),
        );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Points extends Cubit<PointsManagementState>
    implements PointsManagementCubit {
  _Points()
      : super(
          const PointsManagementState(
            isUpdated: true,
            isNew: false,
            standards: [],
            currentXp: 0,
            currentLevel: 0,
            nextLevelXp: 0,
            additionalXp: 0,
            currentLevelXp: 0,
            consumablePoints: 0,
            percentage: 0,
          ),
        );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final user = Keychain.generate();
  final checker = Keychain.generate();

  late FakeApiServer server;
  late _Wallets wallets;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    localDatabaseRepository = LocalDatabaseRepository();
    nc = NostrCore(loadRemoteCache: false);
    nostrRepository = NostrDataRepository();
    wallets = _Wallets();
    walletManagerCubit = wallets;
  });

  int redeems() => server.paths.where((p) => p == _path).length;

  Future<void> show(WidgetTester tester, Widget child) async {
    server = (await tester.runAsync(() => FakeApiServer.start(user, checker)))!;
    themeCubit = _Theme();
    wallets
      ..balanceRequests = 0
      ..use('me@example.com');
    server.respond = (request) => switch (request.uri.path) {
          _path => answerOf(200, const {'success': true, 'amount': 1000}),
          '/api/v1/points/codes' => answerOf(200, {
              'codes': [
                {'code': _code, 'amount': 1000, 'status': false},
              ],
            }),
          _ => answerOf(200, <String, Object>{}),
        };
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          builder: (context, child) => ResponsiveBreakpoints.builder(
            breakpoints: const [Breakpoint(start: 0, end: 1000, name: MOBILE)],
            child: BotToastInit()(context, child),
          ),
          home: BlocProvider<WalletsManagerCubit>.value(
            value: wallets,
            child: Scaffold(body: child),
          ),
        ),
      ),
    );
  }

  Future<void> settle(WidgetTester tester, {Finder? until}) async {
    bool isWaiting() =>
        find.byType(SpinKitCircle).evaluate().isNotEmpty ||
        (until?.evaluate().isEmpty ?? false);
    for (var i = 0; i < 25 || (i < 1000 && isWaiting()); i++) {
      await tester.pump(const Duration(milliseconds: 20));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
    }
    await tester.pump(const Duration(milliseconds: 400));
  }

  void answer(int status, String message) {
    final before = server.respond!;
    server.respond = (request) async => request.uri.path == _path
        ? answerOf(status, {'message': message})
        : await before(request);
  }

  group('the card in messages', () {
    const card = DMRedeemWidget(text: 'You won', code: _code);

    testWidgets('redeems to the selected wallet and is then done',
        (tester) async {
      await show(tester, card);
      await tester.tap(find.text(t.redeem));
      await settle(tester);

      expect(server.requests.last.data, {
        'code': _code,
        'lightning_address': 'me@example.com',
      });
      expect(find.text(t.points_code_redeemed), findsOneWidget);
      expect(find.byType(TextButton), findsNothing);
      expect(wallets.balanceRequests, 1);
    });

    testWidgets('two quick taps send one request', (tester) async {
      await show(tester, card);
      await tester.tap(find.text(t.redeem));
      await tester.tap(find.text(t.redeem));
      await settle(tester);
      expect(server.logins, 1);
      expect(redeems(), 2, reason: 'the refused call and its repeat');
    });

    testWidgets('no address: says so and sends nothing', (tester) async {
      await show(tester, card);
      wallets.use(null);
      await tester.tap(find.text(t.redeem));
      await settle(tester);
      expect(find.text(t.missingLightningAddress), findsOneWidget);
      expect(server.requests, isEmpty);
    });

    testWidgets('a used code is done', (tester) async {
      await show(tester, card);
      answer(400, 'Code already redeemed');
      await tester.tap(find.text(t.redeem));
      await settle(tester);
      expect(find.text(t.codeAlreadyRedeemed), findsOneWidget);
      expect(find.text(t.codeAlreadyRedeemedDesc), findsOneWidget);
      expect(find.byType(TextButton), findsNothing);
      expect(wallets.balanceRequests, 1);
    });

    testWidgets('a code in progress is not an error and can be tried again',
        (tester) async {
      await show(tester, card);
      answer(400, 'Your code is being redeemed.');
      await tester.tap(find.text(t.redeem));
      await settle(tester);
      final message = tester.widget<Text>(find.text(t.codeBeingRedeemed));
      expect(message.style!.color, isNot(kRed));
      expect(find.text(t.redeem), findsOneWidget);
      expect(wallets.balanceRequests, 1);
    });

    testWidgets('a wrong code is an error', (tester) async {
      await show(tester, card);
      answer(404, 'Code not found');
      await tester.tap(find.text(t.redeem));
      await settle(tester);
      final message = tester.widget<Text>(find.text(t.codeNotFound));
      expect(message.style!.color, kRed);
      expect(wallets.balanceRequests, 0);
    });

    testWidgets('a refused payment: sends to the wallet first', (tester) async {
      await show(tester, card);
      answer(400, 'Could not redeem the code, please try again later.');
      await tester.tap(find.text(t.redeem));
      await settle(tester);
      expect(find.text(t.redeemFailed), findsOneWidget);
      expect(t.redeemFailed, contains('wallet'));
      expect(wallets.balanceRequests, 1);
      expect(find.text(t.redeem), findsOneWidget);
    });

    testWidgets('read-only account: asks for a login', (tester) async {
      await show(tester, card);
      currentSigner = Bip340EventSigner(null, user.public);
      await tester.tap(find.text(t.redeem));
      await settle(tester);
      expect(find.text(t.redeemLoginNeeded), findsOneWidget);
      expect(server.requests, isEmpty);
    });

    testWidgets('a timeout: asks to check the wallet', (tester) async {
      await show(tester, card);
      server.failure = DioExceptionType.receiveTimeout;
      await tester.tap(find.text(t.redeem));
      await settle(tester);
      expect(find.text(t.redeemUnconfirmedDesc), findsOneWidget);
      expect(redeems(), 1);
      expect(wallets.balanceRequests, 1);
    });

    testWidgets('closed before the answer: nothing breaks', (tester) async {
      await show(tester, card);
      await tester.tap(find.text(t.redeem));
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      await settle(tester);
      expect(tester.takeException(), isNull);
    });
  });

  group('the redeem screen', () {
    Future<void> type(WidgetTester tester, String code) async {
      final enter = find.text(t.enterCode);
      if (find.byType(TextFormField).evaluate().isEmpty) {
        await tester.tap(enter);
        await tester.pump();
      }
      await tester.enterText(find.byType(TextFormField), code);
      await tester.pump();
      await tester.tap(find.widgetWithText(TextButton, t.redeemCode));
      await settle(tester);
    }

    testWidgets('a typed code shows the amount', (tester) async {
      await show(tester, const RedeemCodeView());
      await type(tester, _code);
      expect(find.text(t.congratulations), findsOneWidget);
      expect(find.text(t.satsEarned(amount: 1000)), findsOneWidget);
      expect(server.requests.last.data['code'], _code);
    });

    testWidgets('spaces around a typed code are accepted', (tester) async {
      await show(tester, const RedeemCodeView());
      await type(tester, ' $_code ');
      expect(find.text(t.congratulations), findsOneWidget);
      expect(server.requests.last.data['code'], _code);
    });

    testWidgets('a wrong code says so', (tester) async {
      await show(tester, const RedeemCodeView());
      answer(404, 'Code not found');
      await type(tester, _code);
      expect(find.text(t.redeemingFailed), findsOneWidget);
      expect(find.text(t.codeNotFound), findsOneWidget);
    });

    testWidgets('a retry after a lost answer is not called a failure',
        (tester) async {
      await show(tester, const RedeemCodeView());
      answer(400, 'Code already redeemed');
      await type(tester, _code);
      expect(find.text(t.codeAlreadyRedeemed), findsOneWidget);
      expect(find.text(t.codeAlreadyRedeemedDesc), findsOneWidget);
      expect(t.codeAlreadyRedeemedDesc, contains('wallet'));
      expect(find.text(t.redeemingFailed), findsNothing);
      expect(wallets.balanceRequests, 1);
    });

    testWidgets('a code in progress is not called a failure', (tester) async {
      await show(tester, const RedeemCodeView());
      answer(400, 'Your code is being redeemed.');
      await type(tester, _code);
      expect(find.text(t.redeemUnconfirmed), findsOneWidget);
      expect(find.text(t.codeBeingRedeemed), findsOneWidget);
      expect(find.text(t.redeemingFailed), findsNothing);
      expect(wallets.balanceRequests, 1);
    });

    testWidgets('too many wrong codes says so', (tester) async {
      await show(tester, const RedeemCodeView());
      answer(429, 'Too many wrong codes, please try again later.');
      await type(tester, _code);
      expect(find.text(t.redeemTooManyWrongCodes), findsOneWidget);
      expect(wallets.balanceRequests, 0);
    });

    testWidgets('a server error is not called a failure', (tester) async {
      await show(tester, const RedeemCodeView());
      answer(500, 'Server error');
      await type(tester, _code);
      expect(find.text(t.redeemUnconfirmed), findsOneWidget);
      expect(find.text(t.redeemUnconfirmedDesc), findsOneWidget);
      expect(find.text(t.redeemingFailed), findsNothing);
    });

    testWidgets('closed before the answer: nothing breaks', (tester) async {
      await show(tester, const RedeemCodeView());
      await tester.tap(find.text(t.enterCode));
      await tester.pump();
      await tester.enterText(find.byType(TextFormField), _code);
      await tester.tap(find.widgetWithText(TextButton, t.redeemCode));
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      await settle(tester);
      expect(tester.takeException(), isNull);
    });
  });

  group('the points codes', () {
    Future<void> use(WidgetTester tester) async {
      await settle(tester, until: find.text(t.points_code_use));
      await tester.tap(find.text(t.points_code_use));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'me@example.com');
      await tester.tap(find.widgetWithText(TextButton, t.points_redeem_action));
      await settle(tester);
    }

    Future<void> open(WidgetTester tester) {
      subscriptionCubit = _Subscription();
      pointsManagementCubit = _Points();
      return show(tester, const SingleChildScrollView(child: UsageSection()));
    }

    testWidgets('use the same call', (tester) async {
      await open(tester);
      await use(tester);
      final request = server.requests.where((r) => r.uri.path == _path).last;
      expect(request.data, {
        'code': _code,
        'lightning_address': 'me@example.com',
      });
      expect(find.text(t.points_redeem_success), findsOneWidget);
      expect(wallets.balanceRequests, 1);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
    });

    testWidgets('a timeout asks to check the wallet', (tester) async {
      await open(tester);
      final before = server.respond!;
      server.respond = (request) async => request.uri.path == _path
          ? throw DioException(
              requestOptions: request,
              type: DioExceptionType.receiveTimeout,
            )
          : await before(request);
      await use(tester);
      expect(find.text(t.redeemUnconfirmedDesc), findsOneWidget);
      expect(wallets.balanceRequests, 1);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
    });

    testWidgets('a used code points to the wallet', (tester) async {
      await open(tester);
      answer(400, 'Code already redeemed');
      await use(tester);
      expect(
        find.text('${t.codeAlreadyRedeemed}\n${t.codeAlreadyRedeemedDesc}'),
        findsOneWidget,
      );
      expect(wallets.balanceRequests, 1);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
    });

    testWidgets('show the translated reason, not the server text',
        (tester) async {
      await open(tester);
      answer(503, 'Payouts are paused for now, please try again later.');
      await use(tester);
      expect(find.text(t.redeemPaused), findsOneWidget);
      expect(find.text(t.points_code_use), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
    });
  });

  testWidgets('a forced popup shows its whole text on a small phone',
      (tester) async {
    themeCubit = _Theme(isFluid: true);
    nostrRepository.currentAppCustomization =
        AppCustomization(pubkey: 'p', enableActionsPopups: false);
    addTearDown(() => nostrRepository.currentAppCustomization = null);
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: GlobalKeys.navigatorKey,
        home: const Scaffold(),
      ),
    );

    for (final locale in AppLocale.values) {
      final texts = (await tester.runAsync(locale.build))!;
      final message =
          '${texts.codeAlreadyRedeemed}\n${texts.codeAlreadyRedeemedDesc}';
      BotToastUtils.showWarning(message, force: true);
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));
      final text = tester.renderObject<RenderParagraph>(find.text(message));
      expect(text.didExceedMaxLines, isFalse, reason: locale.name);
      await tester.pumpAndSettle(const Duration(seconds: 3));
      expect(find.text(message), findsNothing);
    }

    BotToastUtils.showSuccess('hidden');
    await tester.pump();
    expect(find.text('hidden'), findsNothing);
    BotToastUtils.showSuccess('shown', force: true);
    await tester.pump();
    expect(find.text('shown'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 7));
  });

  testWidgets('every result has its own text in every language',
      (tester) async {
    for (final locale in AppLocale.values) {
      await tester.runAsync(() => LocaleSettings.setLocale(locale));
      late List<String> texts;
      await tester.pumpWidget(
        TranslationProvider(
          child: Builder(
            builder: (context) {
              texts = [
                for (final status in RedeemStatus.values)
                  redeemResultMessage(context, status),
              ];
              return const SizedBox();
            },
          ),
        ),
      );
      expect(texts, everyElement(isNotEmpty));
      expect(texts.toSet(), hasLength(texts.length), reason: locale.name);
    }
    await tester.runAsync(() => LocaleSettings.setLocale(AppLocale.en));
  });
}
