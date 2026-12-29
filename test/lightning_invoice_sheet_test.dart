import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakihonne/i18n/translations/translations.g.dart';
import 'package:yakihonne/repositories/http_functions_repository.dart';
import 'package:yakihonne/views/subscription_view/pricing/widgets/lightning_invoice_sheet.dart';

const _pathChannel = MethodChannel('plugins.flutter.io/path_provider');

void main() {
  final text = AppLocale.en.buildSync();
  late Directory tempDir;
  late StreamController<Uint8List> body;
  late int paid;
  late int checks;
  late int connections;
  late Future<bool> Function() check;

  Finder waiting() => find.text(text.pricing_waiting);
  Finder lost() => find.text(text.pricing_connection_lost);
  Finder confirmed() => find.text(text.pricing_payment_confirmed);
  Finder refresh() => find.widgetWithText(TextButton, 'Refresh');

  Future<void> settle(WidgetTester tester, {Finder? until}) async {
    final rounds = until == null ? 15 : 400;
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump(const Duration(milliseconds: 1));
      if (until != null && until.evaluate().isNotEmpty) {
        return;
      }
    }
  }

  Future<void> open(WidgetTester tester, {int status = 200}) async {
    tester.view.physicalSize = const Size(1200, 2600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathChannel, (_) async => tempDir.path);
    dotenv.testLoad();
    HttpFunctionsRepository.dispose();
    await tester.runAsync(() async {
      (await HttpFunctionsRepository.getDio()).httpClientAdapter = _Adapter(() {
        connections++;
        return ResponseBody(body.stream, status);
      });
    });
    await tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => Scaffold(
                    body: LightningInvoiceSheet(
                      invoice: 'lnbc1fixture',
                      planName: 'Basic',
                      sats: '100',
                      pubkey: 'pubkey',
                      onPaid: () => paid++,
                      checkPayment: () {
                        checks++;
                        return check();
                      },
                    ),
                  ),
                ),
              ),
              child: const Text('plans'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('plans'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
  }

  void send(String line) => body.add(utf8.encode('$line\n\n'));

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('invoice_sheet_test');
    body = StreamController<Uint8List>();
    paid = 0;
    checks = 0;
    connections = 0;
    check = () async => false;
  });

  tearDown(() {
    HttpFunctionsRepository.dispose();
    tempDir.deleteSync(recursive: true);
  });

  testWidgets('waits through keep-alives, then a silent minute is a lost one',
      (tester) async {
    await open(tester);
    send('data: {"status":"waiting"}');
    for (var i = 0; i < 4; i++) {
      await settle(tester);
      await tester.pump(const Duration(seconds: 25));
      send(':');
    }
    await settle(tester);

    expect(waiting(), findsOneWidget);
    expect(lost(), findsNothing);

    await tester.pump(const Duration(seconds: 61));
    await settle(tester, until: lost());

    expect(lost(), findsOneWidget);
    expect(waiting(), findsNothing);
    expect(paid, 0);
  });

  testWidgets('says the connection is lost when it drops', (tester) async {
    await open(tester);
    send('data: {"status":"waiting"}');
    body.addError(const SocketException('lost'));
    unawaited(body.close());
    await settle(tester, until: lost());

    expect(lost(), findsOneWidget);
    expect(waiting(), findsNothing);
    expect(paid, 0);
  });

  testWidgets('says the connection is lost when the server closes it',
      (tester) async {
    await open(tester);
    unawaited(body.close());
    await settle(tester, until: lost());

    expect(lost(), findsOneWidget);
    expect(waiting(), findsNothing);
    expect(paid, 0);
  });

  for (final status in [401, 503]) {
    testWidgets('says the connection is lost on a $status', (tester) async {
      unawaited(body.close());
      await open(tester, status: status);
      await settle(tester, until: lost());

      expect(lost(), findsOneWidget);
      expect(waiting(), findsNothing);
      expect(paid, 0);
    });
  }

  for (final next in ['1798531200', '"1798531200"', 'null']) {
    testWidgets('a payment stays confirmed after the close, next = $next',
        (tester) async {
      await open(tester);
      send('data: {"status":"paid","next_subscription":$next}');
      unawaited(body.close());
      await settle(tester, until: confirmed());

      expect(confirmed(), findsOneWidget);
      expect(lost(), findsNothing);
      expect(paid, 1);

      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(confirmed(), findsNothing);
      expect(find.text('plans'), findsOneWidget);
      expect(paid, 1);
    });
  }

  Future<void> lose(WidgetTester tester) async {
    await open(tester);
    unawaited(body.close());
    await settle(tester, until: lost());
    expect(lost(), findsOneWidget);
    body = StreamController<Uint8List>();
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    await settle(tester);
    expect(find.text('plans'), findsOneWidget);
  }

  void away(WidgetTester tester) {
    [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
  }

  void back(WidgetTester tester) {
    [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
  }

  testWidgets('refresh finds a payment made while disconnected',
      (tester) async {
    await lose(tester);
    check = () async => true;
    await tester.tap(refresh());
    await settle(tester, until: confirmed());

    expect(confirmed(), findsOneWidget);
    expect(paid, 1);
    expect(connections, 1);
    await finish(tester);
  });

  testWidgets('refresh listens again when nothing was paid yet',
      (tester) async {
    await lose(tester);
    await tester.tap(refresh());
    await settle(tester);

    expect(waiting(), findsOneWidget);
    expect(refresh(), findsOneWidget);
    expect(connections, 2);

    send('data: {"status":"paid"}');
    await settle(tester, until: confirmed());
    expect(confirmed(), findsOneWidget);
    expect(paid, 1);
    await finish(tester);
  });

  testWidgets('a payment made while reconnecting is not missed',
      (tester) async {
    await lose(tester);
    await tester.tap(refresh());
    await settle(tester);
    check = () async => true;
    send('data: {"status":"waiting"}');
    await settle(tester, until: confirmed());

    expect(confirmed(), findsOneWidget);
    expect(paid, 1);
    await finish(tester);
  });

  testWidgets('a login that leaves the app does not start another check',
      (tester) async {
    await lose(tester);
    await tester.tap(refresh());
    await settle(tester);
    final login = Completer<bool>();
    check = () => login.future;
    send('data: {"status":"waiting"}');
    await settle(tester);
    expect(checks, 2);
    expect(refresh(), findsNothing);

    away(tester);
    back(tester);
    login.complete(false);
    send('data: {"status":"waiting"}');
    await settle(tester);

    expect(checks, 2);
    expect(connections, 2);
    expect(waiting(), findsOneWidget);
    expect(refresh(), findsOneWidget);
    unawaited(body.close());
    await settle(tester, until: lost());
  });

  testWidgets('refresh that fails says the connection is still lost',
      (tester) async {
    await lose(tester);
    unawaited(body.close());
    await tester.tap(refresh());
    await settle(tester, until: lost());

    expect(lost(), findsOneWidget);
    expect(refresh(), findsOneWidget);
    expect(paid, 0);
  });

  testWidgets('coming back from the wallet app checks the payment once',
      (tester) async {
    await open(tester);
    away(tester);
    check = () async => true;
    back(tester);
    await settle(tester, until: confirmed());

    expect(confirmed(), findsOneWidget);
    expect(checks, 1);
    expect(paid, 1);
    await finish(tester);
  });

  testWidgets('losing focus without leaving the app does not reconnect',
      (tester) async {
    await open(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle(tester);

    expect(checks, 0);
    expect(connections, 1);
    unawaited(body.close());
    await settle(tester);
  });

  testWidgets('closing right after a payment counts it and pops only once',
      (tester) async {
    await open(tester);
    send('data: {"status":"paid"}');
    await settle(tester);
    expect(paid, 1);

    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pump(const Duration(milliseconds: 100));
    await finish(tester);

    expect(find.text('plans'), findsOneWidget);
    expect(paid, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('closing during a check does nothing afterwards', (tester) async {
    await lose(tester);
    final answer = Completer<bool>();
    check = () => answer.future;
    await tester.tap(refresh());
    await tester.pump();
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 1));
    answer.complete(true);
    await settle(tester);

    expect(paid, 0);
    expect(connections, 1);
    expect(tester.takeException(), isNull);
  });
}

class _Adapter implements HttpClientAdapter {
  _Adapter(this.respond);

  final ResponseBody Function() respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async =>
      respond();

  @override
  void close({bool force = false}) {}
}
