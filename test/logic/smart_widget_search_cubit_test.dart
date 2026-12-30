import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/db/nostr_cache_manager.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/nostr_core.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:yakihonne/logic/settings_cubit/settings_cubit.dart';
import 'package:yakihonne/logic/smart_widget_search_cubit/smart_widget_search_cubit.dart';
import 'package:yakihonne/repositories/http_functions_repository.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
import 'package:yakihonne/utils/utils.dart';

import '../support/fake_api_server.dart';

class _Cubit extends SmartWidgetSearchCubit {
  @override
  Future<void> init() async {
    emit(state.copyWith(isSmartWidgetLoading: false));
  }
}

class _Relays extends Fake implements NostrCore {
  final gate = Completer<void>();

  @override
  final NostrDB db = _Db();

  @override
  List<String> missingRelays(List<String> currentRelays) => [];

  @override
  Future<String> doQuery(
    List<Filter> filters,
    List<String> relays, {
    int timeOut = 5,
    bool includeExpired = true,
    EventsSource source = EventsSource.cacheFirst,
    void Function()? onFinished,
    void Function(Event, String)? eventCallBack,
    void Function(String, OKEvent, String, List<String>)? eoseCallBack,
    int? startingTimeout,
    Duration? connectTimeout,
  }) async {
    await gate.future;
    return '';
  }
}

class _Db extends Fake implements NostrDB {
  @override
  Future<void> saveEvents(List<Event> events) async {}
}

class _Settings extends Fake implements SettingsCubit {
  @override
  bool? get gossip => true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final user = Keychain.generate();
  final checker = Keychain.generate();

  late FakeApiServer server;
  late SmartWidgetSearchCubit cubit;

  setUp(() async {
    server = await FakeApiServer.start(user, checker);
    nostrRepository = NostrDataRepository();
    cubit = _Cubit();
  });

  tearDown(() => cubit.close());

  Future<int> ask(String question) async {
    var sent = 0;
    await cubit.sendSmartWidgetChatMessage(
      search: question,
      onSent: () => sent++,
    );
    return sent;
  }

  group('a question', () {
    test('shows the loading, then the answer', () async {
      final gate = Completer<FakeAnswer>();
      server.respond = (_) => gate.future;

      final asked = ask(' hi ');
      expect(cubit.state.isAiLoading, isTrue);
      expect(cubit.state.messages.single.content, 'hi');
      gate.complete(answerOf(200, {'message': 'Hello'}));

      expect(await asked, 1);
      expect(cubit.state.isAiLoading, isFalse);
      expect(cubit.state.aiErrorMessage, isEmpty);
      expect(cubit.state.messages.map((m) => m.content), ['hi', 'Hello']);
      expect(cubit.state.messages.last.isCurrentUser, isFalse);
    });

    test('each failure ends the loading and says why', () async {
      Future<String> failWith(FakeAnswer answer) async {
        server.respond = (_) => answer;
        await ask('hi');
        expect(cubit.state.isAiLoading, isFalse);
        return cubit.state.aiErrorMessage;
      }

      expect(await failWith(answerOf(429, {})), t.widgetAiQuota);
      expect(
        await failWith(
          answerOf(
            429,
            {},
            headers: {'ratelimit-remaining': '0', 'ratelimit-reset': '9'},
          ),
        ),
        t.widgetApiBusy,
      );
      expect(await failWith(answerOf(500, {})), t.widgetApiServer);
      expect(await failWith(answerOf(200, {})), t.widgetApiServer);

      server.failure = DioExceptionType.connectionError;
      await ask('hi');
      expect(cubit.state.aiErrorMessage, t.widgetApiOffline);
      server
        ..failure = null
        ..acceptsLogin = false
        ..expire();
      await ask('hi');
      expect(cubit.state.isAiLoading, isFalse);
      expect(cubit.state.aiErrorMessage, t.widgetApiLoggedOut);
    });

    test('a new question clears the last error', () async {
      server.respond = (_) => answerOf(500, {});
      await ask('hi');
      server.respond = (_) => answerOf(200, {'message': 'Hello'});
      final asked = ask('again');
      expect(cubit.state.aiErrorMessage, isEmpty);
      await asked;
      expect(cubit.state.aiErrorMessage, isEmpty);
    });

    test('too long is refused before it is sent', () async {
      expect(await ask('a' * 4001), 0);
      expect(cubit.state.aiErrorMessage, t.widgetAiTooLong);
      expect(cubit.state.messages, isEmpty);
      expect(cubit.state.isAiLoading, isFalse);
      expect(server.requests, isEmpty);
    });

    test('a second one waits for the first answer', () async {
      final gate = Completer<FakeAnswer>();
      server.respond = (_) => gate.future;
      final asked = ask('hi');
      expect(await ask('again'), 0);
      expect(cubit.state.messages, hasLength(1));
      gate.complete(answerOf(200, {'message': 'Hello'}));
      await asked;
      expect(server.requests.where((r) => r.uri.path.endsWith('/ai')).length,
          lessThanOrEqualTo(2));
      expect(cubit.state.messages.map((m) => m.content), ['hi', 'Hello']);
    });

    test('an empty one is not sent', () async {
      expect(await ask('  '), 0);
      expect(cubit.state.messages, isEmpty);
      expect(server.requests, isEmpty);
    });
  });

  group('a search', () {
    test('a failure ends the loading and says why', () async {
      server.respond = (_) => answerOf(429, {});
      final searched = cubit.getSmartWidgetThroughDvm('weather');
      expect(cubit.state.isSmartWidgetLoading, isTrue);
      await searched;
      expect(cubit.state.isSmartWidgetLoading, isFalse);
      expect(cubit.state.dvmErrorMessage, t.widgetSearchQuota);
      expect(cubit.state.dvmWidgets, isEmpty);
    });

    test('the next search clears the error', () async {
      server.respond = (_) => answerOf(500, {});
      await cubit.getSmartWidgetThroughDvm('weather');
      expect(cubit.state.dvmErrorMessage, t.widgetApiServer);

      server.respond = (_) => answerOf(200, <Object>[]);
      await cubit.getSmartWidgetThroughDvm('music');
      expect(cubit.state.dvmErrorMessage, isEmpty);
      expect(cubit.state.dvmSearch, 'music');
    });

    test('closing it stops the loading and drops the late answer', () async {
      final gate = Completer<FakeAnswer>();
      server.respond = (_) => gate.future;
      final searched = cubit.getSmartWidgetThroughDvm('weather');
      cubit.clearSearch();
      expect(cubit.state.isSmartWidgetLoading, isFalse);

      gate.complete(answerOf(500, {}));
      await searched;
      expect(cubit.state.dvmErrorMessage, isEmpty);
    });

    test('the widget list and the search end their own loading', () async {
      final relays = _Relays();
      final gate = Completer<FakeAnswer>();
      nc = relays;
      settingsCubit = _Settings();
      server.respond = (_) => gate.future;

      final listed = cubit.loadSmartWidgets();
      final searched = cubit.getSmartWidgetThroughDvm('weather');
      cubit.clearSearch();
      expect(cubit.state.isSmartWidgetLoading, isTrue);

      final again = cubit.getSmartWidgetThroughDvm('music');
      relays.gate.complete();
      await listed;
      expect(cubit.state.isSmartWidgetLoading, isTrue);

      gate.complete(answerOf(200, <Object>[]));
      await Future.wait([searched, again]);
      expect(cubit.state.isSmartWidgetLoading, isFalse);
    });

    test('the same words again only take the newest answer', () async {
      final gates = [Completer<FakeAnswer>(), Completer<FakeAnswer>()];
      var calls = 0;
      await HttpFunctionsRepository.loginToAppSystem();
      server.respond = (_) => gates[calls++].future;
      final first = cubit.getSmartWidgetThroughDvm('music');
      while (calls < 1) {
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
      cubit.clearSearch();
      final second = cubit.getSmartWidgetThroughDvm('music');
      gates[0].complete(answerOf(500, {}));
      await first;
      expect(cubit.state.isSmartWidgetLoading, isTrue);
      expect(cubit.state.dvmErrorMessage, isEmpty);
      gates[1].complete(answerOf(200, <Object>[]));
      await second;
      expect(cubit.state.isSmartWidgetLoading, isFalse);
    });

    test('a late answer does not end a newer search', () async {
      final gates = {
        for (final q in ['weather', 'music']) q: Completer<FakeAnswer>(),
      };
      server.respond = (r) => gates[(r.data as Map)['message']]!.future;
      final first = cubit.getSmartWidgetThroughDvm('weather');
      final second = cubit.getSmartWidgetThroughDvm('music');

      gates['weather']!.complete(answerOf(500, {}));
      await first;
      expect(cubit.state.isSmartWidgetLoading, isTrue);
      expect(cubit.state.dvmErrorMessage, isEmpty);

      gates['music']!.complete(answerOf(200, <Object>[]));
      await second;
      expect(cubit.state.isSmartWidgetLoading, isFalse);
    });

    test('an empty one is not sent', () async {
      await cubit.getSmartWidgetThroughDvm(' ');
      expect(cubit.state.dvmSearch, isEmpty);
      expect(server.requests, isEmpty);
    });
  });
}
