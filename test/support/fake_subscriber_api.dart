import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:yakihonne/globals.dart';
import 'package:yakihonne/models/app_models/diverse_functions.dart';
import 'package:yakihonne/repositories/api_session.dart';
import 'package:yakihonne/repositories/subscriber_communities_api.dart';
import 'package:yakihonne/repositories/subscriber_communities_repository.dart';

typedef ApiAnswer = ({int status, Object body});

class FakeSubscriberApi implements HttpClientAdapter {
  final Map<String, List<ApiAnswer>> answers = {};
  final List<({String path, Map<String, dynamic> body})> calls = [];
  int logIns = 0;
  bool canLogIn = true;

  late final SubscriberCommunitiesApi api =
      SubscriberCommunitiesApi(dio: () async => _dio);

  late final Dio _dio = _createDio();

  Dio _createDio() {
    final dio = Dio()..httpClientAdapter = this;
    final session = ApiSession(
      account: () => canSign() ? currentSigner!.getPublicKey() : null,
      buildMessage: () async => {},
      sendMessage: (_) async {
        logIns++;
        return canLogIn ? {} : null;
      },
      forgetCookies: () async {},
    );
    return dio..interceptors.insert(0, ApiSessionInterceptor(dio, session));
  }

  static const String creators = 'community-creators';
  static const String subscriptions = 'subscriber/subscriptions';
  static const String join = 'subscriber/community-join';
  static const String failed = 'subscriber/community-join/failed';

  void answer(String path, Object body, {int status = 200}) =>
      answers[path] = [(status: status, body: body)];

  void answerInOrder(String path, List<ApiAnswer> list) =>
      answers[path] = [...list];

  void setSubscription(
    String creator,
    String displayStatus, {
    int cancelAt = 0,
    int next = 0,
  }) =>
      answer(subscriptions, {
        'subscriptions': [
          {
            'creator_pubkey': creator,
            'display_status': displayStatus,
            'cancel_at': cancelAt,
            'next_subscription': next,
          },
        ],
        'payments': <Object>[],
      });

  int countOf(String path) => calls.where((c) => c.path == path).length;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.path.split('/api/v1/').last;
    calls.add((
      path: path,
      body: options.data is Map
          ? Map<String, dynamic>.from(options.data as Map)
          : const {},
    ));
    final list = answers[path];
    if (list == null) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    final answer = list.length > 1 ? list.removeAt(0) : list.first;
    return ResponseBody.fromString(
      jsonEncode(answer.body),
      answer.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class FakePlansRelay {
  final List<Event> events = [];
  final List<Event> published = [];
  final List<List<String>> asked = [];
  int answered = 5;
  bool accepts = true;

  Future<CreatorPlansFetchResult> fetch(List<String> creators) async {
    asked.add(creators);
    return CreatorPlansFetchResult(
      events: events.where((e) => creators.contains(e.pubkey)).toList(),
      asked: 5,
      answered: answered,
    );
  }

  Future<bool> publish(Event event) async {
    if (accepts) {
      published.add(event);
      events.add(event);
    }
    return accepts;
  }
}

Event plansEvent(
  String creator, {
  String gateway = 'gateway',
  int createdAt = 100,
  String content = '',
  bool hasPrices = true,
  List<List<String>> extra = const [],
}) =>
    Event.withoutSignature(
      kind: 30164,
      pubkey: creator,
      createdAt: createdAt,
      content: content,
      tags: [
        ['d', gateway],
        ['u', 'https://pay.yakihonne.com/$creator'],
        ['gateway', gateway],
        ['method', 'lightning', 'Lightning', 'lightning'],
        if (hasPrices)
          ['price', 'lightning', 'p1', 'Monthly', '21000', 'month'],
        ['currency', 'lightning', 'SATS'],
        ...extra,
      ],
    );
