import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:yakihonne/common/tracker/umami_tracker.dart';
import 'package:yakihonne/logic/smart_widget_search_cubit/smart_widget_search_cubit.dart';
import 'package:yakihonne/logic/theme_cubit/theme_cubit.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
import 'package:yakihonne/utils/utils.dart';
import 'package:yakihonne/views/smart_widgets_view/smart_widgets_search.dart';
import 'package:yakihonne/views/smart_widgets_view/widgets/smart_widget_search_container.dart';
import 'package:yakihonne/views/smart_widgets_view/widgets/smart_widgets_list.dart';
import 'package:yakihonne/views/widgets/buttons_containers_widgets.dart';
import 'package:yakihonne/views/widgets/custom_icon_buttons.dart';

import 'support/fake_api_server.dart';

class _Cubit extends SmartWidgetSearchCubit {
  @override
  Future<void> init() async {
    emit(state.copyWith(isSmartWidgetLoading: false));
  }
}

class _Analytics extends Fake implements UmamiAnalytics {
  @override
  Future<void> trackEvent({String? screenName}) async {}
}

class _Theme extends Fake implements ThemeCubit {
  _Theme({this.isFluidTheme = false});

  final bool isFluidTheme;

  @override
  bool get isDark => false;

  @override
  ThemeState get state => ThemeState(
        textScaleFactor: 1,
        mode: AppThemeMode.graphite,
        isFluid: isFluidTheme,
        fluidCards: false,
        glassQuality: GlassQuality.minimal,
        theme: ThemeData.light(),
        primaryColor: Colors.orange,
      );

  @override
  Stream<ThemeState> get stream => const Stream.empty();
}

class _Routes extends NavigatorObserver {
  final pushed = <Route<dynamic>>[];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute != null) {
      pushed.add(route);
      scheduleMicrotask(() => navigator!.removeRoute(route));
    }
  }
}

class _Screen extends HookWidget {
  const _Screen({required this.isSearch});

  final bool isSearch;

  @override
  Widget build(BuildContext context) {
    final text = useTextEditingController();
    final isSearchEnabled = useState(isSearch);
    final scroll = useScrollController();
    return Scaffold(
      body: Column(
        children: [
          SmartWidgetSearchContainer(
            searchController: text,
            isSearchEnabled: isSearchEnabled,
          ),
          Expanded(
            child: isSearch
                ? const CustomScrollView(slivers: [SmartWidgetsList()])
                : GetInspired(scrollController: scroll),
          ),
        ],
      ),
    );
  }
}

void main() {
  final user = Keychain.generate();
  final checker = Keychain.generate();

  late FakeApiServer server;
  late SmartWidgetSearchCubit cubit;
  late _Routes routes;

  Future<void> show(WidgetTester tester, {required bool isSearch}) async {
    server = (await tester.runAsync(() => FakeApiServer.start(user, checker)))!;
    nostrRepository = NostrDataRepository();
    themeCubit = _Theme();
    umamiAnalytics = _Analytics();
    cubit = _Cubit();
    addTearDown(cubit.close);
    routes = _Routes();
    await tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          navigatorObservers: [routes],
          builder: (_, child) => ResponsiveBreakpoints.builder(
            breakpoints: const [Breakpoint(start: 0, end: 900, name: MOBILE)],
            child: child!,
          ),
          home: BlocProvider<SmartWidgetSearchCubit>.value(
            value: cubit,
            child: _Screen(isSearch: isSearch),
          ),
        ),
      ),
    );
  }

  Future<void> send(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextFormField), text);
    await tester.pump();
    await tester.tap(find.byType(AppIconButton));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 1));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
    }
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  String fieldText(WidgetTester tester) =>
      tester.widget<TextFormField>(find.byType(TextFormField)).controller!.text;

  for (final isSearch in [true, false]) {
    final name = isSearch ? 'a search' : 'a question';

    testWidgets('$name from a guest opens the login page and keeps the text',
        (tester) async {
      await show(tester, isSearch: isSearch);
      currentSigner = null;
      await send(tester, 'weather');

      expect(routes.pushed.single.settings.name, 'LogifyView');
      expect(fieldText(tester), 'weather');
      expect(server.requests, isEmpty);
      expect(cubit.state.dvmSearch, isEmpty);
    });

    testWidgets('$name that is empty is not sent', (tester) async {
      await show(tester, isSearch: isSearch);
      currentSigner = null;
      await tester.enterText(find.byType(TextFormField), '  ');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(routes.pushed, isEmpty);
      expect(server.requests, isEmpty);
    });
  }

  testWidgets('a failed search says why instead of "no tools"', (tester) async {
    await show(tester, isSearch: true);
    server.failure = DioExceptionType.connectionError;
    await send(tester, 'weather');

    expect(find.text(t.widgetApiOffline), findsOneWidget);
    expect(fieldText(tester), isEmpty);
    cubit.clearSearch();
    await tester.pump();
    expect(find.text(t.widgetApiOffline), findsNothing);
  });

  testWidgets('the message stays above the input box over the bottom bar',
      (tester) async {
    await show(tester, isSearch: false);
    themeCubit = _Theme(isFluidTheme: true);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(800, 600),
              padding: EdgeInsets.only(bottom: 34),
            ),
            child: Scaffold(
              body: BlocProvider<SmartWidgetSearchCubit>.value(
                value: cubit,
                child: GetInspired(scrollController: scroll),
              ),
            ),
          ),
        ),
      ),
    );
    await cubit.sendSmartWidgetChatMessage(
      search: 'a' * 4001,
      onSent: () {},
    );
    await tester.pumpAndSettle();
    const boxTop = 600 - 34 - kBottomNavigationBarHeight - 120;
    expect(
      tester.getBottomLeft(find.text(t.widgetAiTooLong)).dy,
      lessThanOrEqualTo(boxTop),
    );
  });

  testWidgets('a long question keeps its text and the message can be closed',
      (tester) async {
    await show(tester, isSearch: false);
    await send(tester, 'a' * 4001);

    expect(find.text(t.widgetAiTooLong), findsOneWidget);
    expect(fieldText(tester), hasLength(4001));
    expect(server.requests, isEmpty);

    await tester.tap(find.byType(CustomIconButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(t.widgetAiTooLong), findsNothing);
  });
}
