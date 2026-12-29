import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:nostr_core_enhanced/models/models.dart';

import '../models/creator_subscription_models.dart';
import '../utils/utils.dart';
import 'api_session.dart';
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
  SubscriberCommunitiesApi({Future<Dio> Function()? dio})
      : _dio = dio ?? HttpFunctionsRepository.getDio;

  static const int _groupsPerRequest = 50;

  final Future<Dio> Function() _dio;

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

  Future<SubscriptionsAnswer> subscriptions() async {
    final response = await _send(
      (dio) => dio.get('${apiUrl}subscriber/subscriptions'),
    );
    if (ApiSession.isLoggedOut(response)) {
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
    );
    if (response == null) {
      return const CommunityCodeAnswer(CommunityCodeStatus.unavailable);
    }
    if (ApiSession.isLoggedOut(response)) {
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
    );
    return response?.statusCode == 200 &&
        _mapOf(response?.data)['status'] == 'waiting';
  }

  Future<Response<dynamic>?> _send(
    Future<Response<dynamic>> Function(Dio dio) request,
  ) async {
    try {
      return await request(await _dio());
    } on DioException catch (e) {
      return e.response;
    } catch (e) {
      lg.i('subscriber communities request failed: $e');
      return null;
    }
  }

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
