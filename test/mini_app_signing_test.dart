import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:yakihonne/logic/smart_widget_app_cubit/mini_app_bridge.dart';
import 'package:yakihonne/logic/smart_widget_app_cubit/smart_widget_app_cubit.dart';
import 'package:yakihonne/logic/theme_cubit/theme_cubit.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';
import 'package:yakihonne/utils/utils.dart';
import 'package:yakihonne/views/app_view/widgets/signer_view.dart';

const _site = 'https://app.example.com';

JavaScriptMessage _message(String kind, Object? data) => JavaScriptMessage(
      message: jsonEncode({'scope': 'sw-data', 'kind': kind, 'data': data}),
    );

Map<String, dynamic> _event(int kind) => {
      'kind': kind,
      'content': 'hello',
      'tags': [
        ['t', 'nostr'],
      ],
      'note': 'not signed',
    };

class _Bridge {
  _Bridge({this.answer}) {
    cubit = SmartWidgetAppCubit(
      onSignEvent: (request) {
        asked.add(request);
        return answer?.call(request) ?? Future.value(false);
      },
      onMovedAway: () => moves++,
      evaluate: (_) async => pageOrigin,
      run: (script) async => scripts.add(script),
    );
  }

  final Future<bool> Function(MiniAppSignRequest request)? answer;
  late final SmartWidgetAppCubit cubit;
  final asked = <MiniAppSignRequest>[];
  final scripts = <String>[];
  Object? pageOrigin = _site;
  int moves = 0;

  bool get sentSignedEvent => scripts.any((s) => s.contains('"sig"'));
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    localDatabaseRepository = LocalDatabaseRepository();
    final keys = Keychain.generate();
    currentSigner = Bip340EventSigner(keys.private, keys.public);
    themeCubit = ThemeCubit();
  });

  tearDown(() => currentSigner = null);

  Future<void> pump(WidgetTester tester, Widget child) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 900);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      TranslationProvider(
        child: BlocProvider<ThemeCubit>.value(
          value: themeCubit,
          child: MaterialApp(
            theme: themeCubit.state.theme,
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  gc = context;
                  return child;
                },
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
  }

  group('automatic signing setting', () {
    test('is off by default', () {
      expect(localDatabaseRepository.getAutomaticSigning(), isFalse);
    });

    test('ignores the choice saved by older versions', () async {
      SharedPreferences.setMockInitialValues({'allow_automatic_signing': true});
      prefs = await SharedPreferences.getInstance();
      expect(localDatabaseRepository.getAutomaticSigning(), isFalse);
    });
  });

  group('origin', () {
    test('is read from what each platform returns', () {
      expect(miniAppOriginOf(_site), _site);
      expect(miniAppOriginOf('"$_site"'), _site);
      expect(miniAppOriginOf('$_site:8443/a?b#c'), '$_site:8443');
      expect(miniAppOriginOf('null'), isNull);
      expect(miniAppOriginOf('about:blank'), isNull);
      expect(miniAppOriginOf('data:text/html,hi'), isNull);
    });

    test('stays refused after leaving, even when the page comes back', () {
      final guard = MiniAppOriginGuard();
      expect(guard.accepts(_site), isTrue);
      guard.onNavigated('$_site/next');
      expect(guard.accepts(_site), isTrue);
      guard.onNavigated('https://app.example.com.evil.io/');
      guard.onNavigated('$_site/');
      expect(guard.accepts(_site), isFalse);
      guard.reset();
      expect(guard.accepts(_site), isTrue);
    });
  });

  group('signing', () {
    testWidgets('asks and sends nothing signed when refused', (tester) async {
      await pump(tester, const SizedBox());
      final bridge = (await tester.runAsync(() async => _Bridge()))!;
      await tester.runAsync(
        () => bridge.cubit.handleFrameMessage(
          _message('sign-event', _event(EventKind.TEXT_NOTE)),
        ),
      );
      expect(bridge.asked, hasLength(1));
      expect(bridge.asked.single.site, 'app.example.com');
      expect(bridge.asked.single.preview.containsKey('note'), isFalse);
      expect(bridge.sentSignedEvent, isFalse);
    });

    testWidgets('signs after approval, only for the opened site',
        (tester) async {
      await pump(tester, const SizedBox());
      final bridge = (await tester
          .runAsync(() async => _Bridge(answer: (_) async => true)))!;
      await tester.runAsync(
        () => bridge.cubit.handleFrameMessage(
          _message('sign-event', _event(EventKind.TEXT_NOTE)),
        ),
      );
      expect(bridge.sentSignedEvent, isTrue);
      expect(bridge.scripts.single, endsWith(', "$_site");'));
    });

    testWidgets('automatic signing still asks for sensitive events',
        (tester) async {
      await pump(tester, const SizedBox());
      await localDatabaseRepository.setAutomaticSigning(true);
      final bridge = (await tester.runAsync(() async => _Bridge()))!;
      for (final kind in [
        EventKind.METADATA,
        EventKind.CONTACT_LIST,
        EventKind.EVENT_DELETION,
        EventKind.RELAY_LIST_METADATA,
        EventKind.AUTHENTICATION,
        EventKind.HTTP_AUTH,
        EventKind.APP_CUSTOM,
      ]) {
        await tester.runAsync(
          () => bridge.cubit
              .handleFrameMessage(_message('sign-event', _event(kind))),
        );
      }
      expect(bridge.asked, hasLength(7));
      expect(bridge.sentSignedEvent, isFalse);

      await tester.runAsync(
        () => bridge.cubit.handleFrameMessage(
          _message('sign-event', _event(EventKind.TEXT_NOTE)),
        ),
      );
      expect(bridge.asked, hasLength(7));
      expect(bridge.sentSignedEvent, isTrue);
    });

    testWidgets('ignores every request after moving to another site',
        (tester) async {
      await pump(tester, const SizedBox());
      final bridge = (await tester
          .runAsync(() async => _Bridge(answer: (_) async => true)))!;
      await tester.runAsync(
        () => bridge.cubit.handleFrameMessage(_message('custom-data', 'x')),
      );
      bridge.pageOrigin = 'https://evil.example';
      for (final kind in ['app-loaded', 'sign-event', 'sign-publish']) {
        await tester.runAsync(
          () => bridge.cubit.handleFrameMessage(
            _message(kind, _event(EventKind.TEXT_NOTE)),
          ),
        );
      }
      expect(bridge.asked, isEmpty);
      expect(bridge.scripts, isEmpty);
      expect(bridge.moves, 1);
    });

    testWidgets('signs nothing when the page moves while asking',
        (tester) async {
      await pump(tester, const SizedBox());
      final approval = (await tester.runAsync(() async => Completer<bool>()))!;
      final bridge = (await tester
          .runAsync(() async => _Bridge(answer: (_) => approval.future)))!;
      await tester.runAsync(() async {
        final done = bridge.cubit.handleFrameMessage(
          _message('sign-event', _event(EventKind.TEXT_NOTE)),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));
        bridge.cubit.onNavigated('https://evil.example/');
        approval.complete(true);
        await done;
      });
      expect(bridge.asked, hasLength(1));
      expect(bridge.scripts, isEmpty);
    });

    testWidgets('asks one at a time', (tester) async {
      await pump(tester, const SizedBox());
      final first = (await tester.runAsync(() async => Completer<bool>()))!;
      var calls = 0;
      final bridge = (await tester.runAsync(() async => _Bridge(
            answer: (_) => calls++ == 0 ? first.future : Future.value(false),
          )))!;
      await tester.runAsync(() async {
        final message = _message('sign-event', _event(EventKind.TEXT_NOTE));
        final a = bridge.cubit.handleFrameMessage(message);
        final b = bridge.cubit.handleFrameMessage(message);
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(bridge.asked, hasLength(1));
        first.complete(false);
        await Future.wait([a, b]);
      });
      expect(bridge.asked, hasLength(2));
    });

    testWidgets('refuses a malformed event without asking', (tester) async {
      await pump(tester, const SizedBox());
      final bridge = (await tester
          .runAsync(() async => _Bridge(answer: (_) async => true)))!;
      for (final data in [
        null,
        'text',
        {'kind': '1', 'content': 'x', 'tags': <Object>[]},
        {'kind': 1, 'content': 5, 'tags': <Object>[]},
        {
          'kind': 1,
          'content': 'x',
          'tags': ['t'],
        },
      ]) {
        await tester.runAsync(
          () => bridge.cubit.handleFrameMessage(_message('sign-event', data)),
        );
      }
      expect(bridge.asked, isEmpty);
      expect(bridge.sentSignedEvent, isFalse);
    });
  });

  group('confirmation screen', () {
    Future<List<String>> show(WidgetTester tester, int kind) async {
      final taps = <String>[];
      await pump(
        tester,
        SignerView(
          request: MiniAppSignRequest.parse(
            data: _event(kind),
            origin: _site,
            shouldPublish: true,
          )!,
          onSign: () => taps.add('sign'),
          onCancel: () => taps.add('cancel'),
        ),
      );
      return taps;
    }

    testWidgets('shows the site, and saves the choice only when signing',
        (tester) async {
      final taps = await show(tester, EventKind.TEXT_NOTE);
      expect(find.text('app.example.com'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      await tester.tap(find.byType(TextButton).first);
      expect(taps, ['cancel']);
      expect(localDatabaseRepository.getAutomaticSigning(), isFalse);

      await tester.tap(find.byType(TextButton).last);
      await tester.pump();
      expect(taps, ['cancel', 'sign']);
      expect(localDatabaseRepository.getAutomaticSigning(), isTrue);
    });

    testWidgets('has no automatic option for a profile change', (tester) async {
      await show(tester, EventKind.METADATA);
      expect(find.byType(Checkbox), findsNothing);
    });
  });
}
