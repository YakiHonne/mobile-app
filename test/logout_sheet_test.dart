import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:yakihonne/common/account_backup.dart';
import 'package:yakihonne/logic/metadata_cubit/metadata_cubit.dart';
import 'package:yakihonne/logic/theme_cubit/theme_cubit.dart';
import 'package:yakihonne/models/wallet_model.dart';
import 'package:yakihonne/utils/utils.dart';
import 'package:yakihonne/views/main_view/widgets/logout_sheet.dart';
import 'package:yakihonne/views/widgets/secret_key_card.dart';

class _ThemeCubit extends Cubit<ThemeState> implements ThemeCubit {
  _ThemeCubit(bool isFluid)
      : super(ThemeState(
          textScaleFactor: 1,
          mode: AppThemeMode.graphite,
          isFluid: isFluid,
          fluidCards: false,
          glassQuality: GlassQuality.minimal,
          theme: ThemeData.dark(),
          primaryColor: Colors.orange,
        ));

  @override
  bool get isDark => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Metadata extends Cubit<MetadataState> implements MetadataCubit {
  _Metadata() : super(const MetadataState());

  @override
  void requestMetadata(String pubkey) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

const _wallet = NostrWalletConnectModel(
  id: '1',
  kind: 1,
  lud16: 'a@b.test',
  connectionString: 'nostr+walletconnect://a?secret=b',
  relays: [],
  secret: '',
  walletPubkey: '',
  permissions: [],
);

AccountBackup _account(
  AppSigner signer, {
  bool hasWallet = false,
}) {
  final keys = Keychain.generate();
  return AccountBackup(
    pubkey: keys.public,
    signer: signer,
    secretKey: signer == AppSigner.nSec ? keys.private : null,
    wallets: [if (hasWallet) _wallet],
  );
}

void main() {
  bool? answer;
  late BuildContext context;

  setUp(() {
    answer = null;
    metadataCubit = _Metadata();
  });

  Future<void> start(
    WidgetTester tester,
    Widget home, {
    bool isFluid = false,
    AppLocale locale = AppLocale.en,
    double textScale = 1,
  }) async {
    themeCubit = _ThemeCubit(isFluid);
    await tester.runAsync(() => LocaleSettings.setLocale(locale));
    addTearDown(() => LocaleSettings.setLocaleSync(AppLocale.en));
    await tester.pumpWidget(
      TranslationProvider(
        child: MultiBlocProvider(
          providers: [
            BlocProvider<ThemeCubit>.value(value: themeCubit),
            BlocProvider<MetadataCubit>.value(value: metadataCubit),
          ],
          child: MaterialApp(
            theme: ThemeData.dark(),
            builder: (c, child) => ResponsiveBreakpoints.builder(
              breakpoints: const [
                Breakpoint(start: 0, end: 720, name: MOBILE),
                Breakpoint(start: 721, end: 5000, name: TABLET),
              ],
              child: Directionality(
                textDirection: locale == AppLocale.ar
                    ? TextDirection.rtl
                    : TextDirection.ltr,
                child: MediaQuery(
                  data: MediaQuery.of(c)
                      .copyWith(textScaler: TextScaler.linear(textScale)),
                  child: child!,
                ),
              ),
            ),
            home: Builder(builder: (c) {
              context = c;
              return Scaffold(body: home);
            }),
          ),
        ),
      ),
    );
  }

  Future<void> open(
    WidgetTester tester,
    List<AccountBackup> accounts, {
    bool isAll = false,
  }) async {
    await start(tester, const SizedBox());
    confirmLogout(context, accounts, isAll: isAll)
        .then((value) => answer = value);
    await tester.pumpAndSettle();
  }

  VoidCallback? logout(WidgetTester tester, {String? label}) => tester
      .widget<TextButton>(find.widgetWithText(TextButton, label ?? t.logout))
      .onPressed;

  testWidgets('a key must be saved before logging out', (tester) async {
    await open(tester, [_account(AppSigner.nSec)]);
    expect(find.text(t.logoutKeyTitle), findsOneWidget);
    expect(find.text(t.logoutKeyDesc), findsOneWidget);
    expect(logout(tester), isNull);

    await tester.tap(find.text(t.logoutKeySaved));
    await tester.pump();
    await tester.tap(find.widgetWithText(TextButton, t.logout));
    await tester.pumpAndSettle();
    expect(answer, isTrue);
  });

  testWidgets('cancel and closing the sheet keep the account', (tester) async {
    await open(tester, [_account(AppSigner.nSec)]);
    await tester.tap(find.text(t.cancel.capitalizeFirst()));
    await tester.pumpAndSettle();
    expect(answer, isFalse);

    answer = null;
    await open(tester, [_account(AppSigner.nSec)]);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(answer, isFalse);
  });

  testWidgets('copy gives the secret key', (tester) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add((call.arguments as Map)['text'] as String);
      }
      return null;
    });
    final account = _account(AppSigner.nSec);
    await open(tester, [account]);
    final button = find.widgetWithText(TextButton, t.saveKeyCopy);
    try {
      tester.widget<TextButton>(button).onPressed!();
    } catch (_) {}
    expect(copied, [account.nsec]);
  });

  for (final signer in [
    AppSigner.Amber,
    AppSigner.Bunker,
    AppSigner.Google,
  ]) {
    testWidgets('${signer.name} only asks', (tester) async {
      await open(tester, [_account(signer)]);
      expect(find.text(t.logoutTitle), findsOneWidget);
      expect(
        find.text(t.logoutExternalDesc(name: signer.name)),
        findsOneWidget,
      );
      expect(find.byType(BackupActions), findsNothing);
      expect(logout(tester), isNotNull);
    });
  }

  testWidgets('a view only account only asks', (tester) async {
    await open(tester, [_account(AppSigner.nPub)]);
    expect(find.text(t.logoutViewOnlyDesc), findsOneWidget);
    expect(logout(tester), isNotNull);
  });

  testWidgets('wallets of a signer account must be saved', (tester) async {
    await open(tester, [_account(AppSigner.Amber, hasWallet: true)]);
    expect(find.text(t.logoutWalletsTitle), findsOneWidget);
    expect(find.text(t.saveKeyCopy), findsNothing);
    expect(logout(tester), isNull);
    await tester.tap(find.text(t.logoutWalletsSaved));
    await tester.pump();
    expect(logout(tester), isNotNull);
  });

  testWidgets('logging out of all lists every account', (tester) async {
    await open(
      tester,
      [
        _account(AppSigner.nSec, hasWallet: true),
        _account(AppSigner.nSec),
        _account(AppSigner.Amber),
      ],
      isAll: true,
    );
    expect(find.text(t.logoutKeysTitle), findsOneWidget);
    expect(find.text('${t.logoutHasKey} · Wallets: 1'), findsOneWidget);
    expect(find.text(t.logoutHasKey), findsOneWidget);
    expect(find.text(t.logoutSignsWith(name: 'Amber')), findsOneWidget);
    expect(find.text(t.saveKeyAll), findsOneWidget);
    expect(logout(tester, label: t.logoutAllAction), isNull);
    await tester.tap(find.text(t.logoutKeysSaved));
    await tester.pump();
    expect(logout(tester, label: t.logoutAllAction), isNotNull);
  });

  testWidgets('sign-up hides the key until it is asked for', (tester) async {
    final account = _account(AppSigner.nSec);
    await start(tester, SecretKeyStep(account: account));
    expect(find.text(account.nsec!), findsNothing);
    await tester.tap(find.byTooltip(t.mySecretKey));
    await tester.pump();
    expect(find.text(account.nsec!), findsOneWidget);
  });

  for (final isFluid in [false, true]) {
    for (final locale in AppLocale.values) {
      testWidgets('fits a small phone, ${locale.name}, fluid: $isFluid',
          (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        for (final home in [
          SingleChildScrollView(
            child: LogoutSheet(
              accounts: [
                _account(AppSigner.nSec, hasWallet: true),
                _account(AppSigner.Google),
              ],
              isAll: true,
            ),
          ),
          SingleChildScrollView(
            child: LogoutSheet(accounts: [_account(AppSigner.nSec)]),
          ),
          SecretKeyStep(account: _account(AppSigner.nSec)),
        ]) {
          await start(
            tester,
            home,
            isFluid: isFluid,
            locale: locale,
            textScale: 1.6,
          );
          expect(tester.takeException(), isNull);
        }
      });
    }
  }
}
