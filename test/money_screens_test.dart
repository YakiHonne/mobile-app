// ignore_for_file: depend_on_referenced_packages

import 'package:bech32/bech32.dart';
import 'package:bot_toast/bot_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/cashu/api/cashu_api.dart';
import 'package:nostr_core_enhanced/cashu/business/wallet/cashu_manager.dart';
import 'package:nostr_core_enhanced/cashu/models/cashu_pending.dart';
import 'package:nostr_core_enhanced/cashu/models/mint_model.dart';
import 'package:nostr_core_enhanced/cashu/utils/network/response.dart';
import 'package:nostr_core_enhanced/core/nostr_core_repository.dart';
import 'package:nostr_core_enhanced/models/metadata.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/enums.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/common/nostr_features/lightning_recipient.dart';
import 'package:yakihonne/logic/bot_utils_loading_progress_cubit/bot_utils_loading_progress_cubit.dart';
import 'package:yakihonne/logic/cashu_wallet_manager_cubit/cashu_payment.dart';
import 'package:yakihonne/logic/cashu_wallet_manager_cubit/cashu_wallet_manager_cubit.dart';
import 'package:yakihonne/logic/metadata_cubit/metadata_cubit.dart';
import 'package:yakihonne/logic/smart_widget_app_cubit/mini_app_bridge.dart';
import 'package:yakihonne/logic/theme_cubit/theme_cubit.dart';
import 'package:yakihonne/logic/wallets_manager_cubit/wallets_manager_cubit.dart';
import 'package:yakihonne/models/app_models/app_customization.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
import 'package:yakihonne/utils/utils.dart';
import 'package:yakihonne/views/wallet_cashu_view/widgets/cashu_pay_view.dart';
import 'package:yakihonne/views/wallet_cashu_view/widgets/cashu_payment_review.dart';
import 'package:yakihonne/views/wallet_cashu_view/widgets/mints_list.dart';
import 'package:yakihonne/views/wallet_view/send_zaps_view/address_recipient.dart';
import 'package:yakihonne/views/wallet_view/send_zaps_view/send_zaps_results.dart';

const _mint = 'https://mint.example.com';
final _alice = 'a' * 64;
final _invoice = const Bech32Codec().encode(
  Bech32('lnbc10000n', List.filled(7 + 104, 0)),
  1000,
);

class _Api extends CashuAPI {
  int reserve = 20;
  ResponseCode result = ResponseCode.success;
  final paid = <CashuPaymentQuote?>[];
  final toggled = <String>[];

  @override
  int totalBalance() => 0;

  @override
  Future<CashuResponse<CashuPaymentQuote>> getPaymentQuote({
    required String mintURL,
    required String invoice,
    String unit = 'sat',
  }) async {
    final quote = CashuPaymentQuote(quote: 'q', amount: 1000, reserve: reserve);
    return CashuResponse(
      code: reserve > maximumMintFee(1000)
          ? ResponseCode.mintFeeTooHigh
          : ResponseCode.success,
      data: quote,
    );
  }

  @override
  Future<CashuResponse<void>> payInvoice({
    required String mintURL,
    required String invoice,
    String unit = 'sat',
    CashuPaymentQuote? quote,
    void Function(CashuActionsStatus status)? onStatusUpdate,
  }) async {
    paid.add(quote);
    return CashuResponse(code: result, errorMsg: 'no route');
  }

  @override
  Future<bool> updateWalletMints(String mint) async {
    toggled.add(mint);
    return false;
  }
}

class _Cashu extends CashuWalletManagerCubit {
  final api = _Api();

  @override
  CashuAPI get cashuApi => api;

  @override
  Future<void> ensureInitialized() async {}

  @override
  Future<void> loadRecommendedMints({bool forceRefresh = false}) async {}

  void hold(int balance) {
    final mint = IMint(
      pubkey: '',
      mintURL: _mint,
      name: 'Minibits',
      balance: balance,
    );
    cm.mints
      ..clear()
      ..[_mint] = mint;
    emit(
      state.copyWith(
        mints: {_mint: mint},
        walletMints: [_mint],
        activeMint: _mint,
        isInitializing: false,
      ),
    );
  }
}

class _Profiles extends MetadataCubit {
  void add(Metadata profile) => emit(
        state.copyWith(metadataCache: {profile.pubkey: profile}),
      );

  @override
  Future<void> requestMetadata(String pubkey) async {}
}

void main() {
  late _Cashu cashu;
  late WalletsManagerCubit wallets;
  late _Profiles profiles;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    localDatabaseRepository = LocalDatabaseRepository();
    nc = NostrCore(loadRemoteCache: false);
    nostrRepository = NostrDataRepository();
    final keys = Keychain.generate();
    currentSigner = Bip340EventSigner(keys.private, keys.public);
    CashuManager.shared.pubkey = keys.public;
    nostrRepository.currentAppCustomization = AppCustomization(
      pubkey: keys.public,
      enableActionsPopups: false,
    );
  });

  setUp(() {
    themeCubit = ThemeCubit();
    botUtilsLoadingProgressCubit = BotUtilsLoadingProgressCubit();
    wallets = WalletsManagerCubit();
    walletManagerCubit = wallets;
    cashu = _Cashu();
    cashuWalletManagerCubit = cashu;
    profiles = _Profiles();
    metadataCubit = profiles;
  });

  Future<void> show(
    WidgetTester tester,
    Widget child, {
    double textScale = 1,
    TextDirection direction = TextDirection.ltr,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      TranslationProvider(
        child: Sizer(
          builder: (_, __, ___) => MultiBlocProvider(
            providers: [
              BlocProvider<ThemeCubit>.value(value: themeCubit),
              BlocProvider<WalletsManagerCubit>.value(value: wallets),
              BlocProvider<CashuWalletManagerCubit>.value(value: cashu),
              BlocProvider<MetadataCubit>.value(value: profiles),
            ],
            child: MaterialApp(
              theme: themeCubit.state.theme,
              navigatorObservers: [BotToastNavigatorObserver()],
              builder: (context, child) => ResponsiveBreakpoints.builder(
                breakpoints: const [
                  Breakpoint(start: 0, end: 600, name: MOBILE),
                ],
                child: BotToastInit()(context, child),
              ),
              home: Scaffold(
                body: Builder(
                  builder: (context) {
                    gc = context;
                    wallets.mainContext = context;
                    return MediaQuery(
                      data: MediaQuery.of(context).copyWith(
                        textScaler: TextScaler.linear(textScale),
                      ),
                      child: Directionality(
                        textDirection: direction,
                        child: child,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  group('paying with Cashu', () {
    Future<void> review(WidgetTester tester) async {
      cashu.hold(5000);
      await show(tester, CashuPayView(input: _invoice));
      await tester.tap(find.text('Pay'));
      await settle(tester);
    }

    testWidgets('shows the fee and pays only after the second tap',
        (tester) async {
      await review(tester);

      expect(find.text('Confirm payment'), findsOneWidget);
      expect(find.text('20 sats'), findsOneWidget);
      expect(find.text('1020 sats'), findsOneWidget);
      expect(cashu.api.paid, isEmpty);

      cashu.api.result = ResponseCode.failed;
      await tester.tap(find.text('Pay'));
      await settle(tester);
      expect(cashu.api.paid.single!.fee, 20);
      expect(find.text('Confirm payment'), findsNothing);
      await tester.pump(const Duration(seconds: 10));
    });

    testWidgets('going back pays nothing', (tester) async {
      await review(tester);

      await tester.tap(find.text('Back'));
      await settle(tester);

      expect(find.text('Confirm payment'), findsNothing);
      expect(cashu.api.paid, isEmpty);
    });

    testWidgets('a fee above the limit cannot be paid', (tester) async {
      cashu.api.reserve = 80;
      await review(tester);

      expect(find.text("The mint's fee is too high"), findsOneWidget);
      expect(find.textContaining('up to 80 sats'), findsOneWidget);
      expect(find.textContaining('limit is 30 sats'), findsOneWidget);
      expect(find.text('Pay'), findsNothing);
      expect(cashu.api.paid, isEmpty);
    });

    test('a pending payment is not called paid or failed', () async {
      cashu.hold(5000);
      cashu.api.result = ResponseCode.paymentPending;
      final request = await cashu.preparePayment(
        invoice: _invoice,
        mintUrl: _mint,
      );
      expect((await cashu.confirmPayment(request!)).name, 'pending');
    });
  });

  testWidgets('a pending zap offers no way to pay again', (tester) async {
    await show(
      tester,
      SendZapsResult(
        onSwitchToSend: () => fail('went back to paying'),
        data: const {'pending': true, 'amount': 1000},
      ),
    );

    expect(find.text('Payment pending'), findsOneWidget);
    expect(find.text('1000'), findsOneWidget);
    expect(find.textContaining("Don't pay again"), findsOneWidget);
    expect(find.text('Close'), findsOneWidget);
    expect(find.text('Payment failed'), findsNothing);
    expect(find.text('Payment succeeded'), findsNothing);
  });

  group('the recipient of a mini app payment', () {
    Metadata profile(String address) => Metadata.empty(pubkey: _alice)
        .copyWith(name: 'Alice', displayName: 'Alice', lud16: address);

    Future<void> open(WidgetTester tester, String pubkey) => show(
          tester,
          AddressRecipient(
            address: 'tips@other.com',
            pubkey: pubkey,
            personHeader: (_) => const Text('photo'),
          ),
        );

    testWidgets('is the person when the address is theirs', (tester) async {
      profiles.add(profile('Tips@Other.com'));
      await open(tester, _alice);

      expect(find.text('photo'), findsOneWidget);
      expect(find.text('Alice'), findsOneWidget);
      expect(find.text('tips@other.com'), findsOneWidget);
      expect(find.text('You are paying'), findsNothing);
    });

    testWidgets('is the address when it is not theirs', (tester) async {
      profiles.add(profile('alice@home.com'));
      await open(tester, _alice);

      expect(find.text('photo'), findsNothing);
      expect(find.text('You are paying'), findsOneWidget);
      expect(find.text('tips@other.com'), findsOneWidget);
      expect(
        find.textContaining('says this is for Alice'),
        findsOneWidget,
      );
    });

    testWidgets('is the address while the profile is unknown', (tester) async {
      await open(tester, _alice);
      expect(find.text('photo'), findsNothing);
      expect(find.text('tips@other.com'), findsOneWidget);
    });

    testWidgets('is the address when no person is named', (tester) async {
      await open(tester, '');
      expect(find.text('tips@other.com'), findsOneWidget);
      expect(find.textContaining('mini app says'), findsNothing);
    });

    test('is compared by where the money goes', () {
      final lnurl = Zap.getLnurlFromLud16('tips@other.com')!;
      expect(isAddressOf(profile('tips@other.com'), lnurl), isTrue);
      expect(isAddressOf(profile('').copyWith(lud06: lnurl), 'tips@other.com'),
          isTrue);
      expect(isAddressOf(profile('tips@other.com.evil.io'), 'tips@other.com'),
          isFalse);
      expect(isAddressOf(profile(''), ''), isFalse);
      expect(isAddressOf(profile('broken'), 'broken'), isFalse);
      expect(isAddressOf(null, 'tips@other.com'), isFalse);
    });

    test('ignores a person that is not a real key', () {
      expect(miniAppPubkeyOf(_alice), _alice);
      expect(miniAppPubkeyOf(Nip19.encodePubkey(_alice)), _alice);
      expect(miniAppPubkeyOf('Alice'), '');
      expect(miniAppPubkeyOf(null), '');
      expect(miniAppPubkeyOf({'a': 1}), '');
    });
  });

  group('deleting a mint', () {
    Future<void> askToDelete(WidgetTester tester, int balance) async {
      cashu.hold(balance);
      await show(
        tester,
        ActiveMintsList(scrollController: ScrollController()),
      );
      await tester.tap(find.byIcon(FeatureIcons.more));
      await settle(tester);
      await tester.tap(find.text('Delete'));
      await settle(tester);
    }

    testWidgets('asks first and names the balance', (tester) async {
      await askToDelete(tester, 1250);

      expect(find.text('Delete Minibits?'), findsOneWidget);
      expect(find.textContaining('It holds 1250 sats'), findsOneWidget);
      expect(cashu.api.toggled, isEmpty);

      await tester.tap(find.text('Cancel'));
      await settle(tester);
      expect(cashu.api.toggled, isEmpty);
      expect(find.text('Delete Minibits?'), findsNothing);
    });

    testWidgets('deletes after a yes', (tester) async {
      await askToDelete(tester, 0);

      expect(find.textContaining('It holds no sats'), findsOneWidget);
      await tester.tap(find.text('Delete').last);
      await settle(tester);
      expect(cashu.api.toggled, [_mint]);
      await tester.pump(const Duration(seconds: 10));
    });
  });

  for (final mode in [AppThemeMode.graphite, AppThemeMode.ivory]) {
    for (final direction in TextDirection.values) {
      testWidgets('the screens fit large text in $mode, $direction',
          (tester) async {
        themeCubit.setTheme(mode: mode, primaryColor: kMainColor);
        profiles.add(
          Metadata.empty(pubkey: _alice).copyWith(displayName: 'Alice ' * 8),
        );

        CashuPaymentReview review(int reserve) => CashuPaymentReview(
              request: CashuPaymentRequest(
                invoice: _invoice,
                mintUrl: _mint,
                quote: CashuPaymentQuote(
                  quote: 'q',
                  amount: 100000000,
                  reserve: reserve,
                ),
                feeLimit: 30,
              ),
              mintName: 'A mint with a very long name ' * 3,
              amountDisplay: const Text('100000000'),
            );

        for (final screen in <Widget>[
          review(20),
          review(80),
          const SendZapsResult(
            onSwitchToSend: _nothing,
            data: {'pending': true, 'amount': 100000000},
          ),
          SingleChildScrollView(
            child: AddressRecipient(
              address: 'a-very-long-name@${'long.' * 30}com',
              pubkey: _alice,
              personHeader: (_) => const SizedBox(),
            ),
          ),
        ]) {
          await show(tester, screen, textScale: 2, direction: direction);
          expect(tester.takeException(), isNull, reason: '$screen');
        }
      });
    }
  }
}

void _nothing() {}
