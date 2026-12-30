// ignore_for_file: depend_on_referenced_packages

import 'dart:convert';

import 'package:bech32/bech32.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/core/nostr_core_repository.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/logic/theme_cubit/theme_cubit.dart';
import 'package:yakihonne/logic/wallets_manager_cubit/wallets_manager_cubit.dart';
import 'package:yakihonne/models/wallet_model.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
import 'package:yakihonne/utils/global_keys.dart';
import 'package:yakihonne/utils/utils.dart';
import 'package:yakihonne/views/wallet_view/widgets/alby_removed_notice.dart';
import 'package:yakihonne/views/wallet_view/widgets/wallet_options_view.dart';

const _storageKey = 'global_app_wallets';
const _selectedKey = 'selected_wallet_id';
const _otherOwner = 'other-account';

final _invoice = const Bech32Codec().encode(
  Bech32('lnbc210n', List.filled(7 + 104, 0)),
  1000,
);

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

Map<String, dynamic> _alby(String id) => {
      'id': id,
      'kind': 2,
      'accessToken': 'made-up-access-$id',
      'refreshToken': 'made-up-refresh-$id',
      'expiry': 7200,
      'createdAt': 1700000000,
      'lud16': '$id@getalby.com',
    };

class _Wallets extends WalletsManagerCubit {
  final used = <String>[];

  @override
  Future<Map<String, dynamic>> performNwcAction(
    String content,
    NostrWalletConnectModel nostrWalletConnectModel,
  ) async {
    used.add('${jsonDecode(content)['method']}:${nostrWalletConnectModel.id}');
    return {
      'result': {'preimage': 'done'},
    };
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late String owner;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    localDatabaseRepository = LocalDatabaseRepository();
    themeCubit = ThemeCubit();
    nc = NostrCore(loadRemoteCache: false);
    nostrRepository = NostrDataRepository();
    final keys = Keychain.generate();
    owner = keys.public;
    currentSigner = Bip340EventSigner(keys.private, keys.public);
  });

  Future<_Wallets> open(String stored, {String selected = ''}) async {
    FlutterSecureStorage.setMockInitialValues({_storageKey: stored});
    localDatabaseRepository.secureStorage = const FlutterSecureStorage();
    await prefs.clear();
    await prefs.setString(_selectedKey, selected);
    final cubit = _Wallets();
    await cubit.init();
    return cubit;
  }

  Future<String> saved() => localDatabaseRepository.getWallets();

  test('only Alby: no wallet is left, none is selected, tokens are gone',
      () async {
    final cubit = await open(
      jsonEncode({
        owner: [_alby('a')],
      }),
      selected: 'a',
    );

    expect(cubit.state.wallets, isEmpty);
    expect(cubit.state.selectedWalletId, '');
    expect(cubit.used, isEmpty);
    expect(jsonDecode(await saved()), {owner: <Object>[]});
  });

  test('Alby selected: the first remaining wallet takes over and stays',
      () async {
    final cubit = await open(
      jsonEncode({
        owner: [_alby('a'), _nwc('n1'), _nwc('n2')],
      }),
      selected: 'a',
    );

    expect(cubit.state.wallets.keys, ['n1', 'n2']);
    expect(cubit.state.selectedWalletId, 'n1');
    expect(prefs.getString(_selectedKey), 'n1');
    expect(cubit.used, ['get_balance:n1']);
    expect(jsonDecode(await saved()), {
      owner: [_nwc('n1'), _nwc('n2')],
    });
  });

  test('Alby not selected: the selected wallet does not change', () async {
    final cubit = await open(
      jsonEncode({
        owner: [_nwc('n1'), _alby('a'), _nwc('n2')],
      }),
      selected: 'n2',
    );

    expect(cubit.state.wallets.keys, ['n1', 'n2']);
    expect(cubit.state.selectedWalletId, 'n2');
    expect(prefs.getString(_selectedKey), 'n2');
  });

  test('no Alby: the saved text is left exactly as it was', () async {
    final stored = '${jsonEncode({
          owner: [_nwc('n1')],
        })}  ';
    final cubit = await open(stored, selected: 'n1');

    expect(cubit.state.wallets.keys, ['n1']);
    expect(cubit.state.selectedWalletId, 'n1');
    expect(await saved(), stored);
  });

  test('every account on the phone is cleaned and keeps its other wallets',
      () async {
    final cubit = await open(
      jsonEncode({
        _otherOwner: [_alby('b'), _nwc('o1')],
        owner: [_nwc('n1')],
        'third': [_alby('c')],
      }),
      selected: 'n1',
    );

    expect(cubit.state.selectedWalletId, 'n1');
    expect(cubit.globalWallets[_otherOwner]!.map((w) => w.id), ['o1']);
    expect(cubit.globalWallets['third'], isEmpty);
    expect(await saved(), isNot(contains('made-up-access')));
    expect(await saved(), isNot(contains('made-up-refresh')));
    cubit.saveWalletsToSecureStorage();
    await Future<void>.delayed(Duration.zero);
    expect(jsonDecode(await saved()), {
      _otherOwner: [_nwc('o1')],
      owner: [_nwc('n1')],
      'third': <Object>[],
    });
  });

  test('opening the app again changes nothing more', () async {
    await open(
      jsonEncode({
        owner: [_alby('a'), _nwc('n1')],
      }),
      selected: 'a',
    );
    final first = await saved();
    final again = _Wallets();
    await again.init();

    expect(await saved(), first);
    expect(again.state.selectedWalletId, 'n1');
  });

  test('a damaged Alby wallet is removed without touching the others',
      () async {
    final cubit = await open(
      jsonEncode({
        owner: [
          {'kind': 2},
          {'id': 'x', 'accessToken': 'made-up-access-x'},
          _nwc('n1'),
        ],
      }),
      selected: 'x',
    );

    expect(cubit.state.wallets.keys, ['n1']);
    expect(cubit.state.selectedWalletId, 'n1');
    expect(jsonDecode(await saved()), {
      owner: [_nwc('n1')],
    });
  });

  test('a damaged entry hides neither the other wallets nor the accounts',
      () async {
    final broken = {'id': 'broken', 'kind': 1};
    final cubit = await open(
      jsonEncode({
        _otherOwner: 'not a list',
        owner: [broken, 7, null, _alby('a'), _nwc('n1')],
      }),
      selected: 'a',
    );

    expect(cubit.state.wallets.keys, ['n1']);
    expect(cubit.state.selectedWalletId, 'n1');
    expect(jsonDecode(await saved()), {
      _otherOwner: 'not a list',
      owner: [broken, 7, null, _nwc('n1')],
    });
  });

  test('unreadable or empty storage opens with no wallet and is not rewritten',
      () async {
    for (final stored in ['', '{', 'null', '[]', '"text"', '{"a":']) {
      final cubit = await open(stored, selected: 'n1');
      expect(cubit.state.wallets, isEmpty, reason: stored);
      expect(cubit.state.selectedWalletId, '', reason: stored);
      expect(await saved(), stored);
      expect(prefs.getString(_selectedKey), 'n1', reason: stored);
    }
  });

  testWidgets('payments without a usable wallet fail and never hang',
      (tester) async {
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
    final cubit = (await tester.runAsync(
      () => open(
        jsonEncode({
          owner: [_alby('a')],
        }),
        selected: 'a',
      ),
    ))!
      ..mainContext = context;
    final failures = <String>[];
    final paid = <String>[];

    await cubit.sendUsingInvoice(
      invoice: MapEntry(_invoice, null),
      onSuccess: () => paid.add('send'),
      onFailure: failures.add,
    );
    await cubit.payInvoiceAndGetPreimage(
      invoice: _invoice,
      onSuccess: (_) => paid.add('preimage'),
      onFailure: failures.add,
    );
    await cubit.payInvoiceAndGetPreimage(
      invoice: _invoice,
      onSuccess: (_) => paid.add('external gift'),
      onFailure: failures.add,
      useDefaultWallet: true,
    );
    await cubit.handleInternalWalletZapSplit(
      walletModel: const WalletModel(id: 'x', kind: 2, lud16: ''),
      onSuccess: (_) => paid.add('split'),
      onFailure: failures.add,
    );

    expect(paid, isEmpty);
    expect(cubit.used, isEmpty);
    expect(failures, hasLength(4));
    expect(cubit.state.isLoading, isFalse);
  });

  testWidgets('an NWC wallet that takes over still pays', (tester) async {
    final cubit = (await tester.runAsync(
      () => open(
        jsonEncode({
          owner: [_alby('a'), _nwc('n1')],
        }),
        selected: 'a',
      ),
    ))!;
    cubit.used.clear();
    final paid = <String>[];

    await cubit.payInvoiceAndGetPreimage(
      invoice: _invoice,
      onSuccess: paid.add,
    );

    expect(paid, ['done']);
    expect(cubit.used.first, 'pay_invoice:n1');
  });

  group('the notice', () {
    Future<_Wallets> show(
      WidgetTester tester,
      Map<String, List<Map<String, dynamic>>> stored,
    ) async {
      final cubit = (await tester.runAsync(
        () => open(jsonEncode(stored), selected: 'a'),
      ))!;
      await tester.pumpWidget(
        TranslationProvider(
          child: MaterialApp(
            navigatorKey: GlobalKeys.navigatorKey,
            builder: (_, child) => ResponsiveBreakpoints.builder(
              breakpoints: const [Breakpoint(start: 0, end: 450, name: MOBILE)],
              child: BlocProvider<WalletsManagerCubit>.value(
                value: cubit,
                child: child,
              ),
            ),
            home: const Scaffold(),
          ),
        ),
      );
      cubit.showAlbyRemovedNotice();
      await tester.pumpAndSettle();
      return cubit;
    }

    testWidgets('names the active wallet and is shown once', (tester) async {
      final cubit = await show(tester, {
        owner: [_alby('a'), _nwc('n1')],
      });

      expect(find.byType(AlbyRemovedNotice), findsOneWidget);
      expect(find.text('n1@example.com'), findsOneWidget);
      cubit.showAlbyRemovedNotice();
      await tester.pumpAndSettle();
      expect(find.byType(AlbyRemovedNotice), findsOneWidget);

      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(localDatabaseRepository.getAlbyRemovedOwners(), isEmpty);
      cubit.showAlbyRemovedNotice();
      await tester.pumpAndSettle();
      expect(find.byType(AlbyRemovedNotice), findsNothing);
    });

    testWidgets('names no wallet when none is left', (tester) async {
      await show(tester, {
        owner: [_alby('a')],
      });

      expect(find.byType(AlbyRemovedNotice), findsOneWidget);
      expect(find.text('Now using'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('opens the add wallet window, without Alby', (tester) async {
      await show(tester, {
        owner: [_alby('a')],
      });
      await tester.tap(find.text('Add wallet'));
      await tester.pumpAndSettle();

      expect(find.byType(AlbyRemovedNotice), findsNothing);
      expect(find.byType(WalletOptions), findsOneWidget);
      expect(find.textContaining('Alby'), findsNothing);
      expect(localDatabaseRepository.getAlbyRemovedOwners(), isEmpty);
    });

    testWidgets('counts the back button as seen, another pop does not',
        (tester) async {
      final cubit = await show(tester, {
        owner: [_alby('a')],
      });
      GlobalKeys.navigatorKey.currentState!.pop();
      await tester.pumpAndSettle();
      expect(localDatabaseRepository.getAlbyRemovedOwners(), [owner]);

      cubit.showAlbyRemovedNotice();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(AlbyRemovedNotice), findsNothing);
      expect(localDatabaseRepository.getAlbyRemovedOwners(), isEmpty);
    });

    testWidgets('waits for the account that had the Alby wallet',
        (tester) async {
      final cubit = await show(tester, {
        owner: [_nwc('n1')],
        _otherOwner: [_alby('b')],
      });

      expect(find.byType(AlbyRemovedNotice), findsNothing);
      expect(localDatabaseRepository.getAlbyRemovedOwners(), [_otherOwner]);

      await localDatabaseRepository.setAlbyRemovedOwners([_otherOwner, owner]);
      cubit.switchWallets();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.byType(AlbyRemovedNotice), findsOneWidget);
    });

    testWidgets('waits until the login page has closed', (tester) async {
      final cubit = await show(tester, {
        owner: [_nwc('n1')],
      });
      final navigator = GlobalKeys.navigatorKey.currentState!;
      navigator.push(
        MaterialPageRoute<void>(builder: (_) => const Scaffold()),
      );
      await tester.pumpAndSettle();
      await localDatabaseRepository.setAlbyRemovedOwners([owner]);
      cubit.switchWallets();
      await tester.pump(const Duration(seconds: 5));
      expect(find.byType(AlbyRemovedNotice), findsNothing);

      navigator.popUntil((route) => route.isFirst);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.byType(AlbyRemovedNotice), findsOneWidget);
    });

    testWidgets('names a wallet that has no address', (tester) async {
      await show(tester, {
        owner: [
          _alby('a'),
          {..._nwc('n1'), 'lud16': ''},
        ],
      });

      expect(find.text('NWC Wallet'), findsOneWidget);
    });

    testWidgets('fits every language on a small phone', (tester) async {
      tester.view.physicalSize = const Size(320, 480);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      addTearDown(() => LocaleSettings.setLocale(AppLocale.en));

      for (final locale in AppLocale.values) {
        await tester.runAsync(() => LocaleSettings.setLocale(locale));
        await show(tester, {
          owner: [_alby('a'), _nwc('n1')],
        });
        expect(find.byType(AlbyRemovedNotice), findsOneWidget);
        expect(tester.takeException(), isNull, reason: '$locale');
        GlobalKeys.navigatorKey.currentState!.pop();
        await tester.pumpAndSettle();
      }
    });
  });
}
