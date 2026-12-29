// ignore_for_file: depend_on_referenced_packages, implementation_imports

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_android/src/billing_client_wrappers/pending_purchases_params_wrapper.dart';
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:in_app_purchase_storekit/in_app_purchase_storekit.dart';
import 'package:nostr_core_enhanced/nostr/event_signer/event_signer.dart';
import 'package:yakihonne/logic/checkout_cubit/checkout_cubit.dart';
import 'package:yakihonne/logic/checkout_cubit/store_account_token.dart';
import 'package:yakihonne/logic/subscription_cubit/subscription_cubit.dart';
import 'package:yakihonne/models/app_models/pricing_plan_model.dart';
import 'package:yakihonne/models/subscription_models.dart';
import 'package:yakihonne/repositories/http_functions_repository.dart';
import 'package:yakihonne/utils/utils.dart';

const _pathChannel = MethodChannel('plugins.flutter.io/path_provider');
const _token = '11111111-2222-4333-8444-555555555555';
const _otherToken = '99999999-8888-4777-8666-555555555555';
const _productId = 'plan.premium';

const PricingPlan _plan = (
  id: 'fixture',
  plan: 'premium',
  priceId: '',
  productId: '',
  iapProductId: _productId,
  yakiproIapProductId: '',
  paymentProvider: 'stripe',
  name: 'Premium',
  price: r'$19',
  satsRaw: 0,
  sats: '0',
  period: '/month',
  desc: '',
  highlighted: false,
  features: <({String text, bool dim})>[],
);

final _product = ProductDetails(
  id: _productId,
  title: 'Premium',
  description: '',
  price: r'$19',
  rawPrice: 19,
  currencyCode: 'USD',
);

GooglePlayPurchaseDetails _oldPurchase(String? accountId) =>
    GooglePlayPurchaseDetails.fromPurchase(
      PurchaseWrapper(
        orderId: 'order',
        packageName: 'fixture',
        purchaseTime: 0,
        purchaseToken: 'old-purchase-token',
        signature: '',
        products: const ['plan.basic'],
        isAutoRenewing: true,
        originalJson: '{}',
        isAcknowledged: true,
        purchaseState: PurchaseStateWrapper.purchased,
        obfuscatedAccountId: accountId,
      ),
    ).single;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  group('token of the buying account', () {
    for (final (name, pubkey, status, expected) in [
      (
        'matching account',
        'a',
        {'pubkey': 'a', 'store_account_token': _token},
        _token,
      ),
      (
        'uppercase token',
        'a',
        {'pubkey': 'a', 'store_account_token': _token.toUpperCase()},
        _token.toUpperCase(),
      ),
      ('no answer', 'a', null, null),
      ('old API', 'a', {'pubkey': 'a'}, null),
      (
        'another account',
        'a',
        {'pubkey': 'b', 'store_account_token': _token},
        null,
      ),
      (
        'answer without an account',
        'a',
        {'store_account_token': _token},
        null,
      ),
      (
        'nobody signed in',
        null,
        {'store_account_token': _token},
        null,
      ),
      (
        'empty account',
        '',
        {'pubkey': '', 'store_account_token': _token},
        null,
      ),
      for (final bad in <Object?>[
        null,
        '',
        42,
        'not-a-uuid',
        '$_token\n',
        ' $_token',
        '${_token}0',
        _token.replaceAll('-', ''),
        '{$_token}',
      ])
        (
          'bad token ${jsonEncode(bad)}',
          'a',
          {'pubkey': 'a', 'store_account_token': bad},
          null,
        ),
    ]) {
      test(name, () => expect(storeAccountTokenFor(pubkey, status), expected));
    }
  });

  group('Play plan switch', () {
    for (final (name, replacedId, token, expected) in [
      ('from a purchase of the same account', _token, _token, _token),
      ('from a purchase of another account', _otherToken, _token, _token),
      ('from a purchase without an account id', null, _token, null),
      ('from a purchase with an empty account id', '', _token, null),
      ('without a token', _token, null, null),
    ]) {
      test(name, () {
        final old = _oldPurchase(replacedId);
        final param = storePurchaseParam(
          product: _product,
          accountToken: token,
          replacedPurchase: old,
        ) as GooglePlayPurchaseParam;

        expect(param.applicationUserName, expected);
        expect(param.changeSubscriptionParam!.oldPurchaseDetails, old);
        expect(
          param.changeSubscriptionParam!.replacementMode,
          ReplacementMode.withTimeProration,
        );
      });
    }
  });

  group('the purchase being replaced belongs to another account', () {
    const own = 'old-purchase-token';
    for (final (name, id, token, android, apple, expected) in [
      ('same account id', _token, _token, '', '', false),
      ('same id in capitals', _token.toUpperCase(), _token, '', '', false),
      ('same id, outdated server record', _token, _token, 'x', '', false),
      ('different account id', _otherToken, _token, '', '', true),
      ('different id, same server record', _otherToken, _token, own, '', true),
      ('no id, same server record', null, _token, own, '', false),
      ('no id, different server record', null, _token, 'x', '', true),
      ('no id, the account pays through Apple', null, _token, '', 'x', true),
      ('no id, old Apple record', null, _token, own, 'x', false),
      ('no id, no server record', null, _token, '', '', false),
      ('no token, different server record', _token, null, 'x', '', true),
      ('no token, no server record', _token, null, '', '', false),
    ]) {
      test('$name: $expected', () {
        expect(
          isOtherAccountsPurchase(
            _oldPurchase(id),
            accountToken: token,
            status: SubscriptionStatus(
              androidPurchaseToken: android,
              appleOriginalTransactionId: apple,
            ),
          ),
          expected,
        );
      });
    }

    test('unknown status: false', () {
      expect(
        isOtherAccountsPurchase(
          _oldPurchase(null),
          accountToken: _token,
          status: null,
        ),
        isFalse,
      );
    });
  });

  group('the plugin hands the token to the native side', () {
    test('iPhone, StoreKit 2', () async {
      const channel =
          'dev.flutter.pigeon.in_app_purchase_storekit.InAppPurchase2API.purchase';
      ByteData? sent;
      messenger.setMockMessageHandler(channel, (message) async {
        sent = message;
        return null;
      });
      addTearDown(() => messenger.setMockMessageHandler(channel, null));

      expect(InAppPurchaseStoreKitPlatform.isStoreKit2Enabled, isTrue);
      await expectLater(
        InAppPurchaseStoreKitPlatform().buyNonConsumable(
          purchaseParam:
              storePurchaseParam(product: _product, accountToken: _token),
        ),
        throwsA(isA<PlatformException>()),
      );
      final text = latin1.decode(
        sent!.buffer.asUint8List(sent!.offsetInBytes, sent!.lengthInBytes),
      );
      expect(text, allOf(contains(_token), contains(_productId)));
    });

    for (final (name, old) in [
      ('new purchase', null),
      ('plan switch', _oldPurchase(_token)),
    ]) {
      test('Android, $name', () async {
        final billing = _Billing();
        await InAppPurchaseAndroidPlatform(
          manager: BillingClientManager(
            billingClientFactory: (_, __) => billing,
          ),
        ).buyNonConsumable(
          purchaseParam: storePurchaseParam(
            product: _product,
            accountToken: _token,
            replacedPurchase: old,
          ),
        );

        expect(billing.launched, {
          'product': _productId,
          'accountId': _token,
          'oldProduct': old == null ? null : 'plan.basic',
          'purchaseToken': old == null ? null : 'old-purchase-token',
        });
      });
    }
  });

  group('checkout', () {
    late Directory tempDir;
    late _Api api;
    late _Store store;
    late List<String> printed;

    setUp(() async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      InAppPurchase.instance;
      InAppPurchasePlatform.instance = store = _Store();
      HttpFunctionsRepository.dispose();
      tempDir = Directory.systemTemp.createTempSync('store_account_token');
      messenger.setMockMethodCallHandler(
        _pathChannel,
        (_) async => tempDir.path,
      );
      api = _Api();
      (await HttpFunctionsRepository.getDio()).httpClientAdapter = api;
      currentSigner = _Signer('a');
      subscriptionCubit = SubscriptionCubit();
      printed = [];
    });

    tearDown(() async {
      debugDefaultTargetPlatformOverride = null;
      currentSigner = null;
      await subscriptionCubit.close();
      await store.updates.close();
      HttpFunctionsRepository.dispose();
      messenger.setMockMethodCallHandler(_pathChannel, null);
      tempDir.deleteSync(recursive: true);
    });

    Future<CheckoutCubit> buy({bool android = false}) => runZoned(
          () async {
            final cubit = CheckoutCubit(
              plan: _plan,
              method: CheckoutMethod.iap,
              isAndroid: android,
            );
            addTearDown(cubit.close);
            await cubit.start();
            return cubit;
          },
          zoneSpecification: ZoneSpecification(
            print: (_, __, ___, line) => printed.add(line),
          ),
        );

    test('a purchase carries the token and never logs it', () async {
      final cubit = await buy();

      expect(store.bought.single.applicationUserName, _token);
      expect(cubit.state.phase, CheckoutPhase.paying);
      expect(printed.join(), contains('account token sent: true'));
      expect(printed.join(), isNot(contains(_token)));
    });

    for (final (name, status, body) in <(String, int, Object)>[
      ('an old API', 200, {'pubkey': 'a'}),
      ('a failed login', 401, {'message': 'The user is logged out'}),
      ('an API that is off', 503, {}),
      (
        'a badly formed token',
        200,
        {'pubkey': 'a', 'store_account_token': 'x'},
      ),
      (
        'a session of the previous account',
        200,
        {'pubkey': 'b', 'store_account_token': _otherToken},
      ),
    ]) {
      test('$name still opens the store, without a token', () async {
        api.status = () => (status, body);
        final cubit = await buy();

        expect(store.bought.single.applicationUserName, isNull);
        expect(cubit.state.phase, CheckoutPhase.paying);
        expect(printed.join(), isNot(contains(_otherToken)));
      });
    }

    test('an account switched during checkout sends no token', () async {
      store.onQuery = () => currentSigner = _Signer('b');
      await buy();

      expect(store.bought.single.applicationUserName, isNull);
    });

    test('a token that never arrives does not block the purchase', () async {
      final never = Completer<void>();
      addTearDown(never.complete);
      api.statusGate = never.future;
      await buy();

      expect(store.bought.single.applicationUserName, isNull);
    });

    test('trying again reads the token again', () async {
      api.status = () => (503, {});
      final cubit = await buy();
      api.status = () =>
          (200, {'pubkey': 'a', 'store_account_token': _token});
      await cubit.start();

      expect(
        store.bought.map((p) => p.applicationUserName),
        [null, _token],
      );
    });

    group('Android plan switch', () {
      setUp(() {
        subscriptionCubit.emitOnlineStats(
          const SubscriptionStatus(active: true, lastPaymentMethod: 'iap'),
        );
        store.owned = _oldPurchase(_token);
      });

      test('loads the old plan, then buys the new one', () async {
        final cubit = await buy(android: true);

        expect(store.queried, [
          {_productId},
          {'plan.basic'},
        ]);
        final param = store.bought.single as GooglePlayPurchaseParam;
        expect(param.productDetails.id, _productId);
        expect(param.applicationUserName, _token);
        expect(
          param.changeSubscriptionParam!.oldPurchaseDetails,
          store.owned,
        );
        expect(cubit.state.phase, CheckoutPhase.paying);
      });

      for (final (name, id, serverToken) in [
        ('by its account id', _otherToken, ''),
        ('by the server record', null, 'another-purchase-token'),
      ]) {
        test('a plan of another account is not replaced, $name', () async {
          store.owned = _oldPurchase(id);
          subscriptionCubit.emitOnlineStats(
            SubscriptionStatus(
              active: true,
              lastPaymentMethod: 'iap',
              androidPurchaseToken: serverToken,
            ),
          );
          final cubit = await buy(android: true);

          expect(store.bought, isEmpty);
          expect(cubit.state.phase, CheckoutPhase.failed);
          expect(cubit.state.error, t.pricing_restore_other_account);
          final log = printed.join();
          for (final secret in [
            _token,
            _otherToken,
            'another-purchase-token',
            'old-purchase-token',
          ]) {
            expect(log, isNot(contains(secret)));
          }
        });
      }

      for (final (name, id) in [('with', _otherToken), ('without', null)]) {
        test('a session of the previous account stops a switch, $name an id',
            () async {
          api.status = () =>
              (200, {'pubkey': 'b', 'store_account_token': _otherToken});
          store.owned = _oldPurchase(id);
          subscriptionCubit.emitOnlineStats(
            const SubscriptionStatus(
              active: true,
              lastPaymentMethod: 'iap',
              androidPurchaseToken: 'old-purchase-token',
            ),
          );
          final cubit = await buy(android: true);

          expect(store.bought, isEmpty);
          expect(cubit.state.phase, CheckoutPhase.failed);
          expect(cubit.state.error, t.pricing_error_store);
        });
      }

      test('an account switched while loading stops a switch', () async {
        store.onQuery = () => currentSigner = _Signer('b');
        final cubit = await buy(android: true);

        expect(store.bought, isEmpty);
        expect(cubit.state.error, t.pricing_error_store);
      });

      test('an API that is off does not stop a switch', () async {
        api.status = () => (503, {});
        await buy(android: true);

        expect(store.bought.single, isA<GooglePlayPurchaseParam>());
      });

      test('a plan bought before the token existed can be switched', () async {
        store.owned = _oldPurchase(null);
        subscriptionCubit.emitOnlineStats(
          const SubscriptionStatus(
            active: true,
            lastPaymentMethod: 'iap',
            androidPurchaseToken: 'old-purchase-token',
          ),
        );
        await buy(android: true);

        expect(store.bought.single, isA<GooglePlayPurchaseParam>());
        expect(store.bought.single.applicationUserName, isNull);
      });

      test('an old plan the store cannot load stops before buying', () async {
        store.missing = {'plan.basic'};
        final cubit = await buy(android: true);

        expect(store.bought, isEmpty);
        expect(cubit.state.phase, CheckoutPhase.failed);
        expect(cubit.state.error, t.pricing_error_store);

        store.missing = {};
        await cubit.start();
        expect(store.bought, hasLength(1));
        expect(cubit.state.phase, CheckoutPhase.paying);
      });

      test('a store that never answers about the old plan stops', () async {
        store.hanging = 'plan.basic';
        final cubit = await buy(android: true);

        expect(store.bought, isEmpty);
        expect(cubit.state.phase, CheckoutPhase.failed);
        expect(cubit.state.error, t.pricing_error_store);
      });

      test('closing while the old plan loads opens no store', () async {
        final cubit = CheckoutCubit(
          plan: _plan,
          method: CheckoutMethod.iap,
          isAndroid: true,
        );
        store.onQuery = () {
          if (store.queried.length == 2) {
            unawaited(cubit.close());
          }
        };
        await cubit.start();

        expect(store.queried, hasLength(2));
        expect(store.bought, isEmpty);
      });

      test('a first purchase loads only the new plan', () async {
        subscriptionCubit.reset();
        await buy(android: true);

        expect(store.queried, [
          {_productId},
        ]);
        expect(store.bought.single, isNot(isA<GooglePlayPurchaseParam>()));
      });

      test('iPhone never loads the old plan', () async {
        await buy();

        expect(store.queried, [
          {_productId},
        ]);
        expect(store.bought.single, isNot(isA<GooglePlayPurchaseParam>()));
      });
    });

    test('the paid purchase is validated and finished as before', () async {
      final cubit = await buy();
      store.updates.add([
        PurchaseDetails(
          purchaseID: 'id',
          productID: _productId,
          verificationData: PurchaseVerificationData(
            localVerificationData: '',
            serverVerificationData: 'receipt',
            source: 'fixture',
          ),
          transactionDate: null,
          status: PurchaseStatus.purchased,
        ),
      ]);
      await cubit.stream
          .firstWhere((s) => s.phase == CheckoutPhase.success)
          .timeout(const Duration(seconds: 5));

      expect(api.validated.single, {
        'platform': 'android',
        'receipt': 'receipt',
        'product_id': _productId,
        'pubkey': 'a',
      });
      expect(store.finished, ['id']);
    });
  });
}

class _Signer extends Fake implements EventSigner {
  _Signer(this.pubkey);
  final String pubkey;
  @override
  bool canSign() => true;
  @override
  String getPublicKey() => pubkey;
}

class _Billing extends Fake implements BillingClient {
  Map<String, Object?>? launched;

  @override
  Future<bool> isReady() async => true;

  @override
  Future<BillingResultWrapper> startConnection({
    required OnBillingServiceDisconnected onBillingServiceDisconnected,
    BillingChoiceMode billingChoiceMode = BillingChoiceMode.playBillingOnly,
    PendingPurchasesParamsWrapper? pendingPurchasesParams,
  }) async =>
      const BillingResultWrapper(responseCode: BillingResponse.ok);

  @override
  Future<BillingResultWrapper> launchBillingFlow({
    required String product,
    String? offerToken,
    String? accountId,
    String? obfuscatedProfileId,
    String? oldProduct,
    String? purchaseToken,
    ReplacementMode? replacementMode,
  }) async {
    launched = {
      'product': product,
      'accountId': accountId,
      'oldProduct': oldProduct,
      'purchaseToken': purchaseToken,
    };
    return const BillingResultWrapper(responseCode: BillingResponse.ok);
  }
}

class _Store extends InAppPurchasePlatform {
  final updates = StreamController<List<PurchaseDetails>>.broadcast();
  final bought = <PurchaseParam>[];
  final finished = <String?>[];
  final queried = <Set<String>>[];
  Set<String> missing = {};
  String? hanging;
  GooglePlayPurchaseDetails? owned;
  void Function()? onQuery;

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => updates.stream;

  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> ids) async {
    queried.add(ids);
    onQuery?.call();
    if (ids.contains(hanging)) {
      return Completer<ProductDetailsResponse>().future;
    }
    final found = ids.difference(missing);
    return ProductDetailsResponse(
      productDetails: [
        for (final id in found)
          ProductDetails(
            id: id,
            title: '',
            description: '',
            price: '',
            rawPrice: 0,
            currencyCode: 'USD',
          ),
      ],
      notFoundIDs: ids.intersection(missing).toList(),
    );
  }

  @override
  Future<void> restorePurchases({String? applicationUserName}) async =>
      updates.add([if (owned != null) owned!]);

  @override
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam}) async {
    if (purchaseParam is GooglePlayPurchaseParam) {
      final old =
          purchaseParam.changeSubscriptionParam!.oldPurchaseDetails.productID;
      if (!queried.any((ids) => ids.contains(old))) {
        throw PlatformException(code: 'IN_APP_PURCHASE_INVALID_OLD_PRODUCT');
      }
    }
    bought.add(purchaseParam);
    return true;
  }

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async =>
      finished.add(purchase.purchaseID);
}

class _Api implements HttpClientAdapter {
  (int, Object) Function() status =
      () => (200, {'pubkey': 'a', 'store_account_token': _token});
  final validated = <Object?>[];
  Future<void>? statusGate;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.uri.path == '/api/v1/subscription-status') {
      await statusGate;
    }
    final (int code, Object body) = switch (options.uri.path) {
      '/api/v1/subscription-status' => status(),
      '/api/v1/iap/validate' => (200, <String, dynamic>{}),
      _ => (503, <String, dynamic>{}),
    };
    if (options.uri.path == '/api/v1/iap/validate') {
      validated.add(options.data);
    }
    return ResponseBody.fromString(
      jsonEncode(body),
      code,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
