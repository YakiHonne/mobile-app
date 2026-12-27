// ignore_for_file: depend_on_referenced_packages

import 'dart:convert';
import 'dart:io';

import 'package:bech32/bech32.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nostr_core_enhanced/core/nostr_core_repository.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/common/nostr_features/checked_invoice.dart';
import 'package:yakihonne/logic/wallets_manager_cubit/wallets_manager_cubit.dart';
import 'package:yakihonne/models/wallet_model.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
import 'package:yakihonne/utils/utils.dart';

String _invoice(String amount) => const Bech32Codec().encode(
      Bech32('lnbc$amount', List.filled(7 + 104, 0)),
      1000,
    );

class _Wallets extends WalletsManagerCubit {
  final payments = <String>[];

  void connect() => emit(
        state.copyWith(
          selectedWalletId: 'w',
          wallets: {
            'w': const NostrWalletConnectModel(
              id: 'w',
              kind: 0,
              lud16: '',
              connectionString: '',
              relays: [],
              secret: '',
              walletPubkey: '',
              permissions: [],
            ),
          },
        ),
      );

  @override
  Future<Map<String, dynamic>> performNwcAction(
    String content,
    NostrWalletConnectModel nostrWalletConnectModel,
  ) async {
    payments.add(content);
    return {
      'result': {'preimage': 'done'},
    };
  }

  @override
  Future<void> requestBalance() async {}
}

void main() {
  group('invoice amount', () {
    test('is exact for every unit', () {
      expect(invoiceMillisats(_invoice('1m')), BigInt.from(100000000));
      expect(invoiceMillisats(_invoice('21u')), BigInt.from(2100000));
      expect(invoiceMillisats(_invoice('210n')), BigInt.from(21000));
      expect(invoiceMillisats(_invoice('10p')), BigInt.one);
      expect(invoiceMillisats(_invoice('1')), BigInt.from(100000000000));
      expect(
        invoiceMillisats('lightning:${_invoice('210n').toUpperCase()}'),
        BigInt.from(21000),
      );
    });

    test('is refused when missing, zero, broken or not exact', () {
      for (final invoice in [
        null,
        '',
        'lnbc',
        'lnbc210n1notaninvoice',
        _invoice(''),
        _invoice('0n'),
        _invoice('15p'),
        _invoice('-5n'),
        _invoice('1e3n'),
        _invoice('210n').replaceFirst('210n', '999n'),
      ]) {
        expect(invoiceMillisats(invoice), isNull, reason: '$invoice');
      }
    });

    test('must equal the approved sats', () {
      expect(isInvoiceForSats(_invoice('210n'), 21), isTrue);
      expect(isInvoiceForSats(_invoice('210n'), 21.4), isTrue);
      expect(isInvoiceForSats(_invoice('210n'), 20), isFalse);
      expect(isInvoiceForSats(_invoice('210u'), 21), isFalse);
      expect(isInvoiceForSats(_invoice('2101p'), 21), isFalse);
      expect(isInvoiceForSats(_invoice('10n'), 0), isFalse);
      expect(isInvoiceForSats(_invoice('10n'), -1), isFalse);
    });
  });

  group('invoice from a lightning address', () {
    var requests = 0;

    Future<MapEntry<String, Event?>?> ask(num sats, String reply) {
      requests = 0;
      final keys = Keychain.generate();
      return http.runWithClient(
        () => genCheckedInvoice(
          sats,
          Metadata.empty().copyWith(lud16: 'someone@example.com'),
          Bip340EventSigner(keys.private, keys.public),
          const [],
          removeNostrEvent: true,
        ),
        () => MockClient((request) async {
          requests++;
          return http.Response(
            jsonEncode(
              request.url.path.contains('.well-known')
                  ? {
                      'callback': 'https://example.com/pay',
                      'minSendable': 1000,
                      'maxSendable': 100000000000,
                      'metadata': '[]',
                      'tag': 'payRequest',
                    }
                  : {'pr': reply, 'routes': <Object>[]},
            ),
            200,
          );
        }),
      );
    }

    test('is returned when the amount is right', () async {
      final invoice = _invoice('210n');
      expect((await ask(21, invoice))?.key, invoice);
      expect(requests, 2);
    });

    test('is refused when the server asks for more or less', () async {
      expect(await ask(21, _invoice('21u')), isNull);
      expect(await ask(21, _invoice('10n')), isNull);
      expect(await ask(21, _invoice('')), isNull);
      expect(requests, 2);
    });

    test('is never requested for zero, negative or invalid sats', () async {
      for (final sats in [0, 0.9, -21, double.nan, double.infinity]) {
        expect(await ask(sats, _invoice('210n')), isNull);
        expect(requests, 0);
      }
    });
  });

  testWidgets('a wallet is never asked to pay an invoice without an amount',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    localDatabaseRepository = LocalDatabaseRepository();
    late BuildContext context;
    await tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          home: Builder(
            builder: (c) {
              context = c;
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    final cubit = (await tester.runAsync(() async {
      nc = NostrCore(loadRemoteCache: false);
      nostrRepository = NostrDataRepository();
      return _Wallets();
    }))!
      ..mainContext = context
      ..connect();
    final failures = <String>[];
    final paid = <String>[];

    for (final amount in ['', '210n']) {
      await cubit.sendUsingInvoice(
        invoice: MapEntry(_invoice(amount), null),
        removeSuccess: true,
        onSuccess: () => paid.add('send$amount'),
        onFailure: failures.add,
      );
      await cubit.payInvoiceAndGetPreimage(
        invoice: _invoice(amount),
        onSuccess: (_) => paid.add('preimage$amount'),
        onFailure: failures.add,
      );
    }

    expect(failures, hasLength(2));
    expect(paid, ['send210n', 'preimage210n']);
    expect(cubit.payments, hasLength(2));
  });

  test('no code asks for an invoice without the amount check', () {
    final unchecked = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => !f.path.endsWith('checked_invoice.dart'))
        .where(
          (f) => RegExp(r'ZapAction\s*\.\s*(genInvoiceCode|handleZap)\b')
              .hasMatch(f.readAsStringSync()),
        )
        .map((f) => f.path);
    expect(unchecked, isEmpty);
  });
}
