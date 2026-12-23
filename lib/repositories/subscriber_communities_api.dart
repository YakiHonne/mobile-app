import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:nostr_core_enhanced/models/models.dart';

import '../models/creator_subscription_models.dart';
import '../utils/utils.dart';
import 'http_functions_repository.dart';

enum SubscriptionsStatus { loaded, notConnected, unavailable }

class SubscriptionsAnswer {
  const SubscriptionsAnswer(this.status, [this.subscriptions = const []]);

  final SubscriptionsStatus status;
  final List<SubscriberSubscription> subscriptions;
}

enum CommunityCodeStatus {
  code,
  waiting,
  notSubscribed,
  notSubscriberCommunity,
  notConnected,
  unavailable,
}

class CommunityCodeAnswer {
  const CommunityCodeAnswer(this.status, [this.code = '']);

  final CommunityCodeStatus status;
  final String code;
}

class SubscriberCommunitiesApi {
  SubscriberCommunitiesApi({
    Future<Dio> Function()? dio,
    Future<bool> Function()? logIn,
  })  : _dio = dio ?? HttpFunctionsRepository.getDio,
        _logIn = logIn ??
            (() async =>
                await HttpFunctionsRepository.loginToAppSystem() != null);

  static const int _groupsPerRequest = 50;

  final Future<Dio> Function() _dio;
  final Future<bool> Function() _logIn;

  Future<Map<GroupId, String>> creatorsOf(Iterable<GroupId> groups) async {
    final ids = groups.toSet().toList();
    final creators = <GroupId, String>{};
    for (var i = 0; i < ids.length; i += _groupsPerRequest) {
      final asked = ids.skip(i).take(_groupsPerRequest).toSet();
      final response = await _send(
        (dio) => dio.post(
          '${apiUrl}community-creators',
          data: {
            'groups': [for (final id in asked) _body(id)],
          },
        ),
      );
      if (response?.statusCode != 200) {
        break;
      }
      final found = _mapOf(response!.data)['creators'];
      if (found is! Map) {
        break;
      }
      for (final entry in found.entries) {
        final id = GroupId.tryParse('${entry.key}');
        final creator = '${entry.value}'.toLowerCase();
        if (id != null &&
            asked.contains(id) &&
            RegExp(r'^[0-9a-f]{64}$').hasMatch(creator)) {
          creators[id] = creator;
        }
      }
    }
    return creators;
  }

  Future<SubscriptionsAnswer> subscriptions({bool canLogIn = false}) async {
    final response = await _send(
      (dio) => dio.get('${apiUrl}subscriber/subscriptions'),
      canLogIn: canLogIn,
    );
    if (response != null && _isLoggedOut(response)) {
      return const SubscriptionsAnswer(SubscriptionsStatus.notConnected);
    }
    final list = _mapOf(response?.data)['subscriptions'];
    if (response?.statusCode != 200 || list is! List) {
      return const SubscriptionsAnswer(SubscriptionsStatus.unavailable);
    }
    try {
      return SubscriptionsAnswer(SubscriptionsStatus.loaded, [
        for (final item in list)
          SubscriberSubscription.fromMap(Map<String, dynamic>.from(item as Map)),
      ]);
    } catch (e) {
      lg.i('reading subscriptions failed: $e');
      return const SubscriptionsAnswer(SubscriptionsStatus.unavailable);
    }
  }

  Future<CommunityCodeAnswer> askForCode(GroupId groupId) async {
    final response = await _send(
      (dio) => dio.post(
        '${apiUrl}subscriber/community-join',
        data: _body(groupId),
      ),
      canLogIn: true,
    );
    if (response == null) {
      return const CommunityCodeAnswer(CommunityCodeStatus.unavailable);
    }
    if (_isLoggedOut(response)) {
      return const CommunityCodeAnswer(CommunityCodeStatus.notConnected);
    }
    final data = _mapOf(response.data);
    final code = data['code'];
    if (response.statusCode == 200 && data['status'] == 'waiting') {
      return const CommunityCodeAnswer(CommunityCodeStatus.waiting);
    }
    if (response.statusCode == 200 &&
        data['status'] == 'code' &&
        code is String &&
        code.isNotEmpty) {
      return CommunityCodeAnswer(CommunityCodeStatus.code, code);
    }
    return CommunityCodeAnswer(
      switch (data['error']) {
        'not_subscribed' => CommunityCodeStatus.notSubscribed,
        'not_subscriber_community' =>
          CommunityCodeStatus.notSubscriberCommunity,
        _ => CommunityCodeStatus.unavailable,
      },
    );
  }

  Future<bool> reportRefusedCode(
    GroupId groupId, {
    required String code,
    required String reason,
  }) async {
    final response = await _send(
      (dio) => dio.post(
        '${apiUrl}subscriber/community-join/failed',
        data: {..._body(groupId), 'code': code, 'reason': reason},
      ),
      canLogIn: true,
    );
    return response?.statusCode == 200 &&
        _mapOf(response?.data)['status'] == 'waiting';
  }

  Future<Response<dynamic>?> _send(
    Future<Response<dynamic>> Function(Dio dio) request, {
    bool canLogIn = false,
  }) async {
    try {
      final dio = await _dio();
      final response = await _answerOf(() => request(dio));
      final shouldLogIn = response != null &&
          _isLoggedOut(response) &&
          (canLogIn || _isFaultyToken(response));
      return shouldLogIn && await _logIn()
          ? await _answerOf(() => request(dio))
          : response;
    } catch (e) {
      lg.i('subscriber communities request failed: $e');
      return null;
    }
  }

  static Future<Response<dynamic>?> _answerOf(
    Future<Response<dynamic>> Function() request,
  ) async {
    try {
      return await request();
    } on DioException catch (e) {
      return e.response;
    }
  }

  static bool _isLoggedOut(Response<dynamic> response) =>
      response.statusCode == 401 ||
      (response.statusCode == 403 &&
          _messageOf(response).contains('logged out'));

  static bool _isFaultyToken(Response<dynamic> response) =>
      _messageOf(response).contains('faulty token');

  static String _messageOf(Response<dynamic> response) =>
      '${_mapOf(response.data)['message'] ?? ''}'.toLowerCase();

  static Map<dynamic, dynamic> _mapOf(dynamic data) {
    if (data is Map) {
      return data;
    }
    if (data is String) {
      try {
        final decoded = jsonDecode(data);
        return decoded is Map ? decoded : const {};
      } catch (_) {
        return const {};
      }
    }
    return const {};
  }

  static Map<String, dynamic> _body(GroupId groupId) =>
      {'relay': groupId.relay, 'group_id': groupId.id};
}
