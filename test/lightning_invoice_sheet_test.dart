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

  Finder waiting() => find.text(text.pricing_waiting);
  Finder lost() => find.text(text.pricing_connection_lost);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 15; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump(const Duration(milliseconds: 1));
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
      (await HttpFunctionsRepository.getDio()).httpClientAdapter =
          _Adapter(() => ResponseBody(body.stream, status));
    });
    await tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          home: Scaffold(
            body: LightningInvoiceSheet(
              invoice: 'lnbc1fixture',
              planName: 'Basic',
              sats: '100',
              pubkey: 'pubkey',
              onPaid: () => paid++,
            ),
          ),
        ),
      ),
    );
    await settle(tester);
  }

  void send(String line) => body.add(utf8.encode('$line\n\n'));

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('invoice_sheet_test');
    body = StreamController<Uint8List>();
    paid = 0;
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
    await settle(tester);

    expect(lost(), findsOneWidget);
    expect(waiting(), findsNothing);
    expect(paid, 0);
  });

  testWidgets('says the connection is lost when it drops', (tester) async {
    await open(tester);
    send('data: {"status":"waiting"}');
    body.addError(const SocketException('lost'));
    unawaited(body.close());
    await settle(tester);

    expect(lost(), findsOneWidget);
    expect(waiting(), findsNothing);
    expect(paid, 0);
  });

  testWidgets('says the connection is lost when the server closes it',
      (tester) async {
    await open(tester);
    unawaited(body.close());
    await settle(tester);

    expect(lost(), findsOneWidget);
    expect(waiting(), findsNothing);
    expect(paid, 0);
  });

  for (final status in [401, 503]) {
    testWidgets('says the connection is lost on a $status', (tester) async {
      unawaited(body.close());
      await open(tester, status: status);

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
      await settle(tester);

      expect(find.text(text.pricing_payment_confirmed), findsOneWidget);
      expect(lost(), findsNothing);
      expect(paid, 0);

      await tester.pump(const Duration(seconds: 2));
      expect(paid, 1);
    });
  }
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
