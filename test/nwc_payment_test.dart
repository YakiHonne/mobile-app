// ignore_for_file: depend_on_referenced_packages

import 'dart:convert';
import 'dart:io';

import 'package:bech32/bech32.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/cashu/api/cashu_api.dart';
import 'package:nostr_core_enhanced/cashu/business/wallet/cashu_manager.dart';
import 'package:nostr_core_enhanced/cashu/utils/network/response.dart';
import 'package:nostr_core_enhanced/core/nostr_core_repository.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/logic/bot_utils_loading_progress_cubit/bot_utils_loading_progress_cubit.dart';
import 'package:yakihonne/logic/cashu_wallet_manager_cubit/cashu_wallet_manager_cubit.dart';
import 'package:yakihonne/logic/dms_cubit/dms_cubit.dart';
import 'package:yakihonne/logic/theme_cubit/theme_cubit.dart';
import 'package:yakihonne/logic/wallets_manager_cubit/nwc_payment.dart';
import 'package:yakihonne/logic/wallets_manager_cubit/wallets_manager_cubit.dart';
import 'package:yakihonne/models/app_models/app_customization.dart';
import 'package:yakihonne/models/wallet_model.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
import 'package:yakihonne/utils/utils.dart';

String _invoiceFor(int sats) => const Bech32Codec().encode(
      Bech32('lnbc${sats * 10}n', List.filled(7 + 104, 0)),
      1000,
    );

final _invoice = _invoiceFor(21);

const _noAnswer = {
  'error': {'code': nwcNoAnswer, 'message': 'no answer'},
};
const _paid = {
  'result': {'preimage': 'done'},
};
const _notFound = {
  'error': {'code': 'NOT_FOUND', 'message': 'unknown'},
};

Map<String, dynamic> _lookup(String state, [String? preimage]) => {
      'result': {
        'type': 'outgoing',
        'state': state,
        if (preimage != null) 'preimage': preimage,
      },
    };

class _Wallets extends WalletsManagerCubit {
  final sent = <String>[];
  Map<String, dynamic> answer = _noAnswer;
  Map<String, dynamic> lookup = _notFound;

  int count(String method) => sent.where((e) => e == method).length;

  @override
  Future<Map<String, dynamic>> performNwcAction(
    String request,
    NostrWalletConnectModel nostrWalletConnectModel,
  ) async {
    final method = jsonDecode(request)['method'] as String;
    sent.add(method);
    return switch (method) {
      'pay_invoice' => answer,
      'lookup_invoice' => lookup,
      _ => {},
    };
  }
}

class _CashuApi extends CashuAPI {
  final completed = <String>[];
  ResponseCode result = ResponseCode.success;

  @override
  int totalBalance() => 0;

  @override
  Future<CashuResponse<void>> completeDeposit({
    required String mintURL,
    required String quoteID,
    required int amount,
    String unit = 'sat',
    void Function(CashuActionsStatus status)? onStatusUpdate,
  }) async {
    completed.add('$quoteID:$amount');
    return CashuResponse<void>(code: result);
  }
}

class _Cashu extends CashuWalletManagerCubit {
  final api = _CashuApi();

  @override
  CashuAPI get cashuApi => api;

  @override
  Future<void> ensureInitialized() async {}
}

class _Dms extends Fake implements DmsCubit {
  final gifts = <String>[];

  @override
  Future<void> sendPaidGift(
    Map<String, dynamic> gift,
    String preimage,
    Function() onSuccess,
  ) async =>
      gifts.add("${gift['receiver']}:${gift['token']['a']}:$preimage");
}

class _WalletRelay {
  _WalletRelay(this._server, this._wallet) {
    _server.listen((request) async {
      final socket = await WebSocketTransformer.upgrade(request);
      connections++;
      final subscriptions = <String>[];
      socket.listen((data) async {
        final message = jsonDecode(data as String) as List;
        if (message[0] == 'REQ') {
          subscriptions.add(message[1]);
        } else if (message[0] == 'EVENT') {
          final event = Event.fromJson(message[1]);
          socket.add(jsonEncode(['OK', event.id, true, '']));
          final text = await _wallet.decrypt04(event.content, event.pubkey);
          final method = jsonDecode(text!)['method'];
          if (method == 'pay_invoice') {
            await Future.delayed(const Duration(milliseconds: 1500));
          }
          final answer = await Event.genEvent(
            kind: EventKind.NWC_RESPONSE,
            tags: [
              ['p', event.pubkey],
              ['e', event.id],
            ],
            content: (await _wallet.encrypt04(
              jsonEncode(
                method == 'pay_invoice'
                    ? _paid
                    : {
                        'result_type': 'get_balance',
                        'result': {'balance': 5000},
                      },
              ),
              event.pubkey,
            ))!,
            signer: _wallet,
          );
          for (final id in subscriptions) {
            socket.add(jsonEncode(['EVENT', id, answer!.toJson()]));
          }
        }
      });
    });
  }

  final HttpServer _server;
  final Bip340EventSigner _wallet;
  int connections = 0;

  String get url => 'ws://127.0.0.1:${_server.port}';
  Future<void> stop() => _server.close(force: true);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late String owner;
  late _Wallets wallets;
  late BuildContext context;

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

  Future<_Wallets> openApp(WidgetTester tester) async {
    final wallets = (await tester.runAsync(() async {
      final wallets = _Wallets()..mainContext = context;
      await wallets.init();
      return wallets;
    }))!;
    wallets
      ..stopWatchingPendingPayments()
      ..watchPendingPayments()
      ..sent.clear();
    walletManagerCubit = wallets;
    return wallets;
  }

  Future<void> start(WidgetTester tester) async {
    await tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          home: Builder(
            builder: (value) {
              context = value;
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    FlutterSecureStorage.setMockInitialValues({
      'global_app_wallets': jsonEncode({
        owner: [
          {
            'id': 'w',
            'kind': 1,
            'connectionString': 'nostr+walletconnect://w?secret=made-up',
            'relays': ['wss://relay.example.com'],
            'secret': 'made-up',
            'walletPubkey': 'pubkey-w',
            'lud16': 'w@example.com',
            'permissions': <String>[],
          },
        ],
      }),
    });
    localDatabaseRepository.secureStorage = const FlutterSecureStorage();
    await prefs.clear();
    await prefs.setString('selected_wallet_id', 'w');
    wallets = await openApp(tester);
  }

  Future<List<String>> pay({String? invoice}) async {
    final results = <String>[];
    await wallets.sendUsingInvoice(
      invoice: MapEntry(invoice ?? _invoice, null),
      removeSuccess: true,
      onSuccess: () => results.add('paid'),
      onFailure: (_) => results.add('failed'),
      onPending: (_) => results.add('pending'),
    );
    return results;
  }

  String saved() => localDatabaseRepository.getPendingWalletPayments();

  test('an answer is read as paid, pending or failed', () {
    NwcPaymentStatus read(Map<String, dynamic> answer) =>
        NwcPayment.fromAnswer(answer).status;

    expect(read(_paid), NwcPaymentStatus.paid);
    expect(read(_noAnswer), NwcPaymentStatus.pending);
    expect(read({'result': {}}), NwcPaymentStatus.pending);
    expect(read({}), NwcPaymentStatus.failed);
    expect(
      read({
        'error': {'code': 'PAYMENT_FAILED', 'message': 'no route'},
      }),
      NwcPaymentStatus.failed,
    );
    expect(
      NwcPayment.fromLookup({
        'result': {'type': 'incoming', 'settled_at': 5, 'preimage': 'x'},
      }),
      isNull,
    );
    expect(
      NwcPayment.fromLookup({
        'result': {'settled_at': 5, 'preimage': 'x'},
      })?.status,
      NwcPaymentStatus.paid,
    );
    expect(
      NwcPayment.fromLookup({
        'result': {'preimage': 'x', 'settled_at': null},
      })?.status,
      NwcPaymentStatus.pending,
    );
  });

  testWidgets('a paid invoice leaves nothing to check', (tester) async {
    await start(tester);
    wallets.answer = _paid;

    expect(await pay(), ['paid']);
    expect(PendingNwcPayment.decode(saved()), isEmpty);
    expect(wallets.count('lookup_invoice'), 0);
  });

  testWidgets('a refusal is a failure and can be tried again', (tester) async {
    await start(tester);
    wallets.answer = {
      'error': {'code': 'PAYMENT_FAILED', 'message': 'no route'},
    };

    expect(await pay(), ['failed']);
    expect(await pay(), ['failed']);
    expect(wallets.count('pay_invoice'), 2);
    expect(wallets.count('lookup_invoice'), 0);
  });

  testWidgets('no answer is pending, and the invoice is not sent twice',
      (tester) async {
    await start(tester);

    expect(await pay(), ['pending']);
    expect(await pay(), ['pending']);

    expect(wallets.count('pay_invoice'), 1);
    expect(wallets.state.isLoading, isFalse);
    wallets.stopWatchingPendingPayments();
  });

  testWidgets('a slow payment that was made counts as paid', (tester) async {
    await start(tester);
    wallets.lookup = _lookup('settled', 'done');

    expect(await pay(), ['paid']);
    expect(PendingNwcPayment.decode(saved()), isEmpty);
  });

  testWidgets('an unclear error is checked before it is called a failure',
      (tester) async {
    await start(tester);
    wallets.answer = {
      'error': {'code': 'INTERNAL', 'message': 'timeout'},
    };

    expect(await pay(), ['failed']);
    wallets.lookup = _lookup('pending');
    expect(await pay(), ['pending']);
    wallets.lookup = _noAnswer;
    expect(await pay(invoice: _invoiceFor(22)), ['pending']);
    expect(wallets.count('lookup_invoice'), 3);
    wallets.stopWatchingPendingPayments();
  });

  testWidgets('a pending payment is reported once it is done', (tester) async {
    await start(tester);
    wallets.lookup = _lookup('pending');
    final results = await pay();
    expect(results, ['pending']);

    wallets.lookup = _lookup('settled', 'done');
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 20));

    expect(results, ['pending']);
    expect(PendingNwcPayment.decode(saved()), isEmpty);
    final checks = wallets.count('lookup_invoice');
    await tester.pump(const Duration(minutes: 10));
    expect(wallets.count('lookup_invoice'), checks);
  });

  testWidgets('a pending payment is checked after the app was closed',
      (tester) async {
    await start(tester);
    expect(await pay(), ['pending']);
    wallets.stopWatchingPendingPayments();

    wallets = await openApp(tester);
    expect(await pay(), ['pending']);
    expect(wallets.count('pay_invoice'), 0);

    wallets.lookup = _lookup('failed');
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 1));
    expect(PendingNwcPayment.decode(saved()), isEmpty);

    wallets.answer = _paid;
    expect(await pay(), ['paid']);
  });

  testWidgets('another account does not check it', (tester) async {
    await start(tester);
    await pay();
    final signer = currentSigner;
    final keys = Keychain.generate();
    currentSigner = Bip340EventSigner(keys.private, keys.public);
    wallets.sent.clear();

    await wallets.checkPendingPayments();

    expect(wallets.sent, isEmpty);
    expect(PendingNwcPayment.decode(saved()), hasLength(1));
    currentSigner = signer;
    wallets.stopWatchingPendingPayments();
  });

  testWidgets('a gift paid late is sent after the app was closed',
      (tester) async {
    await start(tester);
    final dms = _Dms();
    dmsCubit = dms;
    var pending = 0;
    wallets.lookup = _lookup('settled');

    await wallets.payInvoiceAndGetPreimage(
      invoice: _invoice,
      followUp: const {
        'type': 'gift',
        'receiver': 'r',
        'token': {'a': 21},
      },
      onSuccess: (_) => fail('no preimage yet'),
      onPending: (_) => pending++,
      onFailure: (_) => fail('called a failure'),
    );
    expect(pending, 1);
    wallets.stopWatchingPendingPayments();

    wallets = await openApp(tester);
    wallets.lookup = _lookup('settled');
    await wallets.checkPendingPayments();
    expect(dms.gifts, isEmpty);

    wallets.lookup = _lookup('settled', 'done');
    await wallets.checkPendingPayments();
    await wallets.checkPendingPayments();
    expect(dms.gifts, ['r:21:done']);
    wallets.stopWatchingPendingPayments();
  });

  testWidgets('a deposit paid late is credited after the app was closed',
      (tester) async {
    await start(tester);
    final cashu = _Cashu();
    cashuWalletManagerCubit = cashu;

    expect(await cashu.payMintQuoteWithNwc(_invoice, 'q', 'w'), isFalse);
    expect(cashu.api.completed, isEmpty);
    wallets.stopWatchingPendingPayments();

    wallets = await openApp(tester);
    wallets.lookup = _lookup('settled', 'done');
    cashu.api.result = ResponseCode.failed;
    await wallets.checkPendingPayments();
    expect(PendingNwcPayment.decode(saved()), hasLength(1));

    cashu.api.result = ResponseCode.success;
    await wallets.checkPendingPayments();
    await wallets.checkPendingPayments();

    expect(cashu.api.completed, ['q:21', 'q:21']);
    expect(PendingNwcPayment.decode(saved()), isEmpty);
    wallets.stopWatchingPendingPayments();
    await cashu.close();
  });

  testWidgets('a balance request does not cut a payment that waits',
      (tester) async {
    await start(tester);

    await tester.runAsync(() async {
      final walletKeys = Keychain.generate();
      final appKeys = Keychain.generate();
      final relay = _WalletRelay(
        await HttpOverrides.runWithHttpOverrides(
          () => HttpServer.bind(InternetAddress.loopbackIPv4, 0),
          _RealNetwork(),
        ),
        Bip340EventSigner(walletKeys.private, walletKeys.public),
      );
      final wallet = NostrWalletConnectModel(
        id: 'w',
        kind: 1,
        lud16: '',
        connectionString: '',
        relays: [relay.url],
        secret: appKeys.private,
        walletPubkey: walletKeys.public,
        permissions: const [],
      );

      await HttpOverrides.runWithHttpOverrides(() async {
        final real = WalletsManagerCubit()..mainContext = context;
        final payment = real.payNwcInvoice(_invoice, wallet);
        await Future.delayed(const Duration(milliseconds: 500));
        final balance = await real.performNwcAction(
          jsonEncode({'method': 'get_balance'}),
          wallet,
        );

        expect(balance['result']['balance'], 5000);
        final result = await payment;
        expect(result.status, NwcPaymentStatus.paid);
        expect(relay.connections, 1);

        await Future.delayed(const Duration(milliseconds: 300));
        expect(real.wnc.connectStatus[relay.url], isNot(1));
        await relay.stop();

        final offline = await real.payNwcInvoice(_invoiceFor(30), wallet);
        expect(offline.status, NwcPaymentStatus.failed);
      }, _RealNetwork()).timeout(const Duration(seconds: 25));
    });
  });
}

class _RealNetwork extends HttpOverrides {}
