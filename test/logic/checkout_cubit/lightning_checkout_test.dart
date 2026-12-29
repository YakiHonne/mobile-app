import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/nostr/event_signer/event_signer.dart';
import 'package:yakihonne/globals.dart';
import 'package:yakihonne/logic/checkout_cubit/checkout_cubit.dart';
import 'package:yakihonne/logic/subscription_cubit/subscription_cubit.dart';
import 'package:yakihonne/models/app_models/pricing_plan_model.dart';
import 'package:yakihonne/models/points_system_models.dart';
import 'package:yakihonne/models/subscription_models.dart';

class _Signer extends Fake implements EventSigner {
  _Signer(this.pubkey);
  final String pubkey;
  @override
  bool canSign() => true;
  @override
  String getPublicKey() => pubkey;
}

const PricingPlan _plan = (
  id: 'fixture',
  plan: 'basic',
  priceId: '',
  productId: '',
  iapProductId: '',
  yakiproIapProductId: '',
  paymentProvider: 'stripe',
  name: 'Basic',
  price: r'$9',
  satsRaw: 100,
  sats: '100',
  period: '/month',
  desc: '',
  highlighted: false,
  features: <({String text, bool dim})>[],
);

const _before = SubscriptionStatus(
  active: true,
  lastSubscription: 100,
  lastPaymentMethod: 'lightning',
);
const _paid = SubscriptionStatus(
  active: true,
  lastSubscription: 200,
  lastPaymentMethod: 'lightning',
);

UserGlobalStats _stats(String pubkey, SubscriptionStatus status) =>
    UserGlobalStats.fromMap({
      'pubkey': pubkey,
      'last_updated': 0,
      'current_points': {'points': 0, 'last_updated': 0},
      'plan': status.plan,
      'active': status.active,
      'last_subscription': status.lastSubscription,
      'last_payment_method': status.lastPaymentMethod,
      'history': [
        for (final record in status.history) {'plan': record.plan},
      ],
    });

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SubscriptionStatus? Function() status;
  late String session;
  late int logins;
  late bool loginWorks;

  setUp(() {
    currentSigner = _Signer('account');
    subscriptionCubit = SubscriptionCubit();
    dotenv.testLoad(fileInput: 'YAKIPRO_LIGHTNING_ADDR=pay@example.test');
    logins = 0;
    loginWorks = true;
    session = 'account';
    status = () => _before;
  });

  tearDown(() async {
    currentSigner = null;
    await subscriptionCubit.close();
  });

  Future<CheckoutCubit> openInvoice() async {
    final cubit = CheckoutCubit(
      plan: _plan,
      method: CheckoutMethod.lightning,
      lnurlpLoader: (_) async => {'callback': 'https://example.test/pay'},
      lightningInvoiceLoader: ({
        required callback,
        required amountSats,
        required comment,
      }) async =>
          'lnbc1fixture',
      lightningStatusLoader: () async {
        final current = status();
        return current == null ? null : _stats(session, current);
      },
      sessionRenewer: () async {
        logins++;
        return loginWorks;
      },
    );
    addTearDown(cubit.close);
    await cubit.start();
    expect(cubit.state.invoice, 'lnbc1fixture');
    cubit.invoiceShown();
    return cubit;
  }

  test('an unchanged active plan is not a new payment', () async {
    final cubit = await openInvoice();
    expect(await cubit.checkLightningPayment(), isFalse);
  });

  for (final (name, next) in [
    (
      'a newer payment date',
      _paid,
    ),
    (
      'a new payment in the history',
      const SubscriptionStatus(
        active: true,
        lastSubscription: 100,
        lastPaymentMethod: 'lightning',
        history: [SubscriptionPaymentRecord(plan: 'basic')],
      ),
    ),
  ]) {
    test('$name confirms the payment', () async {
      final cubit = await openInvoice();
      status = () => next;
      expect(await cubit.checkLightningPayment(), isTrue);
    });
  }

  for (final (name, next) in [
    (
      'an inactive plan',
      const SubscriptionStatus(
        lastSubscription: 200,
        lastPaymentMethod: 'lightning',
      ),
    ),
    (
      'a plan that ended and became free',
      const SubscriptionStatus(
        plan: 'free',
        active: true,
        lastSubscription: 200,
        lastPaymentMethod: 'lightning',
        history: [SubscriptionPaymentRecord(plan: 'basic')],
      ),
    ),
    (
      'a plan without a payment method',
      const SubscriptionStatus(active: true, lastSubscription: 200),
    ),
  ]) {
    test('$name does not confirm', () async {
      final cubit = await openInvoice();
      status = () => next;
      expect(await cubit.checkLightningPayment(), isFalse);
    });
  }

  test('a session of another account logs in once, then finds the payment',
      () async {
    final cubit = await openInvoice();
    var calls = 0;
    status = () {
      session = calls++ == 0 ? 'other' : 'account';
      return _paid;
    };
    expect(await cubit.checkLightningPayment(), isTrue);
    expect(logins, 1);
  });

  test('a failed login or a server error does not confirm', () async {
    final cubit = await openInvoice();
    session = 'other';
    status = () => _paid;
    loginWorks = false;
    expect(await cubit.checkLightningPayment(), isFalse);
    expect(logins, 1);

    session = 'account';
    status = () => null;
    expect(await cubit.checkLightningPayment(), isFalse);
    expect(logins, 1);

    status = () => throw StateError('server');
    expect(await cubit.checkLightningPayment(), isFalse);
  });

  test('nothing is confirmed when the plan before is unknown', () async {
    status = () => null;
    loginWorks = false;
    final cubit = await openInvoice();
    status = () => _paid;
    expect(await cubit.checkLightningPayment(), isFalse);
  });

  test('another account cannot confirm the payment', () async {
    final cubit = await openInvoice();
    currentSigner = _Signer('other');
    status = () => _paid;
    expect(await cubit.checkLightningPayment(), isFalse);
  });

  test('the plan of another logged-in session cannot confirm', () async {
    final cubit = await openInvoice();
    session = 'other';
    status = () => _paid;
    expect(await cubit.checkLightningPayment(), isFalse);
    expect(logins, 1);
  });

  test('a sheet closed after a payment ends in success', () async {
    final cubit = await openInvoice();
    cubit.lightningPaid();
    expect(cubit.state.phase, CheckoutPhase.paying);
    await cubit.lightningDismissed();
    expect(cubit.state.phase, CheckoutPhase.success);
  });

  test('a sheet closed without a payment goes back to the plans', () async {
    final cubit = await openInvoice();
    await cubit.lightningDismissed();
    expect(cubit.state.phase, CheckoutPhase.cancelled);
  });
}
