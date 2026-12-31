// ignore_for_file: depend_on_referenced_packages

import 'dart:convert';

import 'package:bech32/bech32.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/cashu/api/cashu_api.dart';
import 'package:nostr_core_enhanced/cashu/business/wallet/cashu_manager.dart';
import 'package:nostr_core_enhanced/cashu/utils/network/response.dart';
import 'package:nostr_core_enhanced/core/nostr_core_repository.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/enums.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/logic/bot_utils_loading_progress_cubit/bot_utils_loading_progress_cubit.dart';
import 'package:yakihonne/logic/cashu_wallet_manager_cubit/cashu_wallet_manager_cubit.dart';
import 'package:yakihonne/logic/theme_cubit/theme_cubit.dart';
import 'package:yakihonne/logic/wallets_manager_cubit/wallets_manager_cubit.dart';
import 'package:yakihonne/models/app_models/app_customization.dart';
import 'package:yakihonne/models/wallet_model.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
import 'package:yakihonne/utils/utils.dart';
import 'package:yakihonne/views/wallet_cashu_view/widgets/cashu_deposit_view.dart';
import 'package:yakihonne/views/wallet_cashu_view/widgets/cashu_selection_dropdown.dart';

final _invoice = const Bech32Codec().encode(
  Bech32('lnbc210n', List.filled(7 + 104, 0)),
  1000,
);

const _paid = {
  'result': {'preimage': 'done'},
};
const _refused = {
  'error': {'code': 'INSUFFICIENT_BALANCE', 'message': 'no'},
};
const _timedOut = {
  'error': {'message': 'Error occured while sending sats'},
};

Map<String, dynamic> _nwc(String id) => {
      'id': id,
      'kind': 1,
      'connectionString': 'nostr+walletconnect://$id?secret=made-up-$id',
      'relays': ['wss://relay.example.com'],
      'secret': 'made-up-$id',
      'walletPubkey': 'pubkey-$id',
      'lud16': '$id@example.com',
      'permissions': <String>[],
    };

class _Wallets extends WalletsManagerCubit {
  final payments = <String>[];
  final invoices = <String>[];
  Map<String, dynamic> reply = _paid;
  bool breaks = false;

  @override
  Future<Map<String, dynamic>> performNwcAction(
    String request,
    NostrWalletConnectModel nostrWalletConnectModel,
  ) async {
    if (jsonDecode(request)['method'] != 'pay_invoice') {
      return {};
    }
    payments.add(nostrWalletConnectModel.id);
    invoices.add(jsonDecode(request)['params']['invoice']);
    if (breaks) {
      throw StateError('relay closed');
    }
    return reply;
  }
}

class _CashuApi extends CashuAPI {
  final completed = <String>[];

  @override
  int totalBalance() => 0;

  @override
  int? amountOfLightningInvoice(String pr) => 21;

  @override
  Future<CashuResponse<void>> completeDeposit({
    required String mintURL,
    required String quoteID,
    required int amount,
    String unit = 'sat',
    void Function(CashuActionsStatus status)? onStatusUpdate,
  }) async {
    completed.add('$quoteID:$amount');
    return CashuResponse<void>();
  }
}

class _Cashu extends CashuWalletManagerCubit {
  final api = _CashuApi();

  @override
  CashuAPI get cashuApi => api;

  @override
  Future<void> ensureInitialized() async {}

  final quotes = <int>[];

  @override
  Future<Map<String, dynamic>?> createDepositQuote(int amount) async {
    quotes.add(amount);
    return {'invoice': _invoice, 'quote': 'q'};
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late String owner;
  late _Wallets wallets;
  late _Cashu cashu;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    localDatabaseRepository = LocalDatabaseRepository();
    themeCubit = ThemeCubit();
    botUtilsLoadingProgressCubit = BotUtilsLoadingProgressCubit();
    nc = NostrCore(loadRemoteCache: false);
    nostrRepository = NostrDataRepository();
    final keys = Keychain.generate();
    owner = keys.public;
    currentSigner = Bip340EventSigner(keys.private, keys.public);
    CashuManager.shared.pubkey = owner;
    nostrRepository.currentAppCustomization = AppCustomization(
      pubkey: owner,
      enableActionsPopups: false,
    );
  });

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({
      'global_app_wallets': jsonEncode({
        owner: [_nwc('active'), _nwc('picked')],
      }),
    });
    localDatabaseRepository.secureStorage = const FlutterSecureStorage();
    await prefs.clear();
    await prefs.setString('selected_wallet_id', 'active');
    wallets = _Wallets();
    await wallets.init();
    walletManagerCubit = wallets;
    cashu = _Cashu();
  });

  Future<void> withContext(WidgetTester tester) => tester.pumpWidget(
        TranslationProvider(
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                wallets.mainContext = context;
                return const SizedBox();
              },
            ),
          ),
        ),
      );

  testWidgets('a Cashu deposit is paid by the picked wallet only',
      (tester) async {
    await withContext(tester);
    expect(wallets.state.selectedWalletId, 'active');

    expect(await cashu.payMintQuoteWithNwc(_invoice, 'q', 'picked'), isTrue);

    expect(wallets.payments, ['picked']);
    expect(wallets.invoices, [_invoice]);
    expect(wallets.state.selectedWalletId, 'active');
    expect(prefs.getString('selected_wallet_id'), 'active');
    expect(cashu.api.completed, ['q:21']);
  });

  testWidgets('a refusal, a timeout reply or an empty answer credits nothing',
      (tester) async {
    await withContext(tester);

    for (final reply in <Map<String, dynamic>>[
      _refused,
      _timedOut,
      {},
      {
        'result': {'preimage': ''},
      },
    ]) {
      wallets.payments.clear();
      wallets.reply = reply;

      expect(
        await cashu.payMintQuoteWithNwc(_invoice, 'q', 'picked'),
        isFalse,
        reason: '$reply',
      );
      expect(wallets.payments, ['picked'], reason: '$reply');
      expect(wallets.state.isLoading, isFalse, reason: '$reply');
    }

    expect(cashu.api.completed, isEmpty);
    expect(wallets.state.selectedWalletId, 'active');
    wallets.stopWatchingPendingPayments();
  });

  testWidgets('a payment that breaks credits nothing', (tester) async {
    await withContext(tester);
    wallets.breaks = true;

    expect(await cashu.payMintQuoteWithNwc(_invoice, 'q', 'picked'), isFalse);
    expect(wallets.payments, ['picked']);
    expect(cashu.api.completed, isEmpty);
    wallets.stopWatchingPendingPayments();
  });

  testWidgets('a picked wallet that is gone never falls back to the active one',
      (tester) async {
    await withContext(tester);
    final failures = <String>[];

    for (final id in ['gone', '']) {
      expect(await cashu.payMintQuoteWithNwc(_invoice, 'q', id), isFalse);
      await wallets.sendUsingInvoice(
        invoice: MapEntry(_invoice, null),
        walletId: id,
        onSuccess: () => fail('paid without a wallet'),
        onFailure: failures.add,
      );
    }

    expect(failures, hasLength(2));
    expect(wallets.payments, isEmpty);
    expect(cashu.api.completed, isEmpty);
  });

  testWidgets('an invoice without an amount is not paid', (tester) async {
    await withContext(tester);

    final noAmount = const Bech32Codec().encode(
      Bech32('lnbc', List.filled(7 + 104, 0)),
      1000,
    );

    for (final invoice in ['lnbc', noAmount]) {
      expect(await cashu.payMintQuoteWithNwc(invoice, 'q', 'picked'), isFalse);
    }
    expect(wallets.payments, isEmpty);
    expect(cashu.api.completed, isEmpty);
  });

  testWidgets('other invoice payments still use the active wallet',
      (tester) async {
    await withContext(tester);
    var paid = 0;

    await wallets.sendUsingInvoice(
      invoice: MapEntry(_invoice, null),
      removeSuccess: true,
      onSuccess: () => paid++,
    );

    expect(paid, 1);
    expect(wallets.payments, ['active']);
  });

  testWidgets('the deposit screen pays from the wallet picked on it',
      (tester) async {
    wallets.reply = _refused;
    await tester.pumpWidget(
      TranslationProvider(
        child: MultiBlocProvider(
          providers: [
            BlocProvider<WalletsManagerCubit>.value(value: wallets),
            BlocProvider<CashuWalletManagerCubit>.value(value: cashu),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                wallets.mainContext = context;
                return const Scaffold(body: CashuDepositView());
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '21');
    await tester.pump();

    await tester.tap(find.byType(CashuSelectionDropdown<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('picked@example.com').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deposit').last);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));

    expect(cashu.quotes, [21]);
    expect(wallets.payments, ['picked']);
    expect(wallets.state.selectedWalletId, 'active');
  });
}
