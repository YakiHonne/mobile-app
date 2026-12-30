// ignore_for_file: depend_on_referenced_packages

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:nostr_core_enhanced/core/nostr_core_repository.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/common/tracker/umami_tracker.dart';
import 'package:yakihonne/logic/theme_cubit/theme_cubit.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
import 'package:yakihonne/utils/utils.dart';
import 'package:yakihonne/views/logify_view/logify_view.dart';
import 'package:yakihonne/views/logify_view/signup_direct_view/signup_direct_view.dart';
import 'package:yakihonne/views/widgets/keyboard_shift.dart';

class _Analytics implements UmamiAnalytics {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

class _ThemeCubit extends Cubit<ThemeState> implements ThemeCubit {
  _ThemeCubit()
      : super(ThemeState(
          textScaleFactor: 1,
          mode: AppThemeMode.graphite,
          isFluid: true,
          fluidCards: false,
          glassQuality: GlassQuality.minimal,
          theme: ThemeData.light(),
          primaryColor: Colors.orange,
        ));

  @override
  bool get isDark => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _keyboard = 336.0;

void _phone(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.view.viewPadding = const FakeViewPadding(top: 50, bottom: 34);
  tester.view.padding = const FakeViewPadding(top: 50, bottom: 34);
  addTearDown(tester.view.reset);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _setKeyboard(WidgetTester tester, {required bool open}) async {
  tester.view.viewInsets = FakeViewPadding(bottom: open ? _keyboard : 0);
  tester.view.padding = FakeViewPadding(top: 50, bottom: open ? 0 : 34);
  await _settle(tester);
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    localDatabaseRepository = LocalDatabaseRepository();
    themeCubit = _ThemeCubit();
    nc = NostrCore(loadRemoteCache: false);
    nostrRepository = NostrDataRepository();
    umamiAnalytics = _Analytics();
    isExternalSignerInstalled = false;
    currentSigner = null;
  });

  Future<void> pumpField(WidgetTester tester, Alignment alignment) {
    _phone(tester, const Size(390, 844));
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          resizeToAvoidBottomInset: false,
          body: KeyboardShift(
            child: Align(alignment: alignment, child: const TextField()),
          ),
        ),
      ),
    );
  }

  Rect field(WidgetTester tester) => tester.getRect(find.byType(TextField));

  testWidgets('a field above the keyboard does not move', (tester) async {
    await pumpField(tester, Alignment.center);
    final before = field(tester);
    await tester.tap(find.byType(TextField));
    await _setKeyboard(tester, open: true);

    expect(field(tester), before);
  });

  testWidgets('a covered field moves just above the keyboard, then back',
      (tester) async {
    await pumpField(tester, Alignment.bottomCenter);
    final before = field(tester);
    await tester.tap(find.byType(TextField));
    await _setKeyboard(tester, open: true);
    expect(field(tester).bottom, closeTo(844 - _keyboard - 10, 1));

    await _setKeyboard(tester, open: false);
    expect(field(tester), before);
  });

  testWidgets('lifted content is cut at the top, not drawn above it',
      (tester) async {
    await pumpField(tester, Alignment.bottomCenter);
    ClipRect clip() => tester.widget<ClipRect>(
          find
              .descendant(
                of: find.byType(KeyboardShift),
                matching: find.byType(ClipRect),
              )
              .first,
        );
    expect(clip().clipBehavior, Clip.none);

    await tester.tap(find.byType(TextField));
    await _setKeyboard(tester, open: true);
    expect(clip().clipBehavior, Clip.hardEdge);
    expect(clip().clipper!.getClip(const Size(390, 844)).top, 0);

    await _setKeyboard(tester, open: false);
    expect(clip().clipBehavior, Clip.none);
  });

  testWidgets('nothing moves when the focused field is elsewhere',
      (tester) async {
    await pumpField(tester, Alignment.bottomCenter);
    final before = field(tester);
    await _setKeyboard(tester, open: true);

    expect(field(tester), before);
  });

  Future<void> pumpPage(WidgetTester tester, Size size, Widget page) async {
    _phone(tester, size);
    await tester.pumpWidget(
      TranslationProvider(
        child: BlocProvider<ThemeCubit>.value(
          value: themeCubit,
          child: Sizer(
            builder: (_, __, ___) => MaterialApp(
              builder: (_, child) => ResponsiveBreakpoints.builder(
                breakpoints: const [
                  Breakpoint(start: 0, end: 720, name: MOBILE),
                ],
                child: child!,
              ),
              home: Material(child: page),
            ),
          ),
        ),
      ),
    );
    await _settle(tester);
  }

  for (final size in const [Size(390, 844), Size(375, 667)]) {
    Future<void> check(WidgetTester tester) async {
      await tester.ensureVisible(find.byType(TextField));
      await _setKeyboard(tester, open: false);
      final before = field(tester);
      await tester.tap(find.byType(TextField));
      await _setKeyboard(tester, open: true);
      final after = field(tester);
      final limit = size.height - _keyboard;

      if (before.bottom + 10 <= limit) {
        expect(after, before);
      } else {
        expect(after.bottom, closeTo(limit - 10, 1));
      }
      expect(tester.takeException(), isNull);
    }

    testWidgets('login with a key follows the rule at $size', (tester) async {
      await pumpPage(tester, size, LogifyView());
      await tester.tap(find.text(t.keys));
      await _settle(tester);
      await check(tester);
    });

    testWidgets('the sign up name follows the rule at $size', (tester) async {
      await pumpPage(tester, size, LogifyView());
      await tester.tap(find.text(t.createAccount.capitalizeFirst()).first);
      await _settle(tester);
      await check(tester);
    });

    testWidgets('the direct login follows the rule at $size', (tester) async {
      await pumpPage(tester, size, const LogifyDirectView());
      await check(tester);
    });
  }
}
