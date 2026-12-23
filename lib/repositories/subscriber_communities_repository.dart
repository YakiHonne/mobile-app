import 'dart:math' as math;

import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../models/creator_plans.dart';
import '../utils/utils.dart';
import 'communities_repository.dart';
import 'nostr_functions_repository.dart';
import 'subscriber_communities_api.dart';

class CreatorPlansFetchResult {
  const CreatorPlansFetchResult({
    required this.events,
    required this.asked,
    required this.answered,
  });

  final List<Event> events;
  final int asked;
  final int answered;

  bool get isReliable => answered > 0 && answered * 2 >= asked;
}

enum OwnPlansStatus { loaded, none, notLoaded }

enum AddToPlansStatus { added, noPlans, notLoaded, notSigned, notSent }

enum UseCodeStatus { joined, codeRefused, signInNeeded, tryAgain }

final subscriberCommunities = SubscriberCommunitiesRepository();

class SubscriberCommunitiesRepository {
  SubscriberCommunitiesRepository({
    SubscriberCommunitiesApi? api,
    CommunitiesRepository? communities,
    Future<CreatorPlansFetchResult> Function(List<String> creators)? fetchPlans,
    Future<bool> Function(Event event)? publishPlans,
  })  : api = api ?? SubscriberCommunitiesApi(),
        _communities = communities,
        _fetchPlans = fetchPlans ?? _fetchFromRelays,
        _publishPlans = publishPlans ?? _publishToRelays;

  static const int _timeOut = 4;
  static const Duration _lookupTimeOut = Duration(seconds: 6);

  final SubscriberCommunitiesApi api;
  final CommunitiesRepository? _communities;
  final Future<CreatorPlansFetchResult> Function(List<String> creators)
      _fetchPlans;
  final Future<bool> Function(Event event) _publishPlans;
  final Map<GroupId, String> _creators = {};
  final Map<GroupId, Future<GroupInfo?>> _infos = {};

  CommunitiesRepository get communities =>
      _communities ?? communitiesRepository;

  Future<CreatorPlans?> plansOf(
    GroupId groupId, {
    List<String> admins = const [],
  }) async {
    var candidates = admins;
    if (candidates.isEmpty) {
      final waitingFor = communities.settings.waitingCreatorOf(groupId);
      final creator = (await _creatorsOf([groupId]))[groupId] ?? waitingFor;
      candidates = [if (creator != null) creator];
    }
    if (candidates.isEmpty) {
      return null;
    }
    final plans = await _load(candidates);
    return candidates
        .expand((c) => plans.where((p) => p.creator == c.toLowerCase()))
        .where((p) => p.lists(groupId))
        .firstOrNull;
  }

  Future<Set<GroupId>> subscriberOnesOf(Iterable<GroupId> groups) async {
    final creators = await _creatorsOf(groups);
    if (creators.isEmpty) {
      return const {};
    }
    final plans = await _load(creators.values.toSet().toList());
    return {
      for (final entry in creators.entries)
        if (plans.any((p) => p.creator == entry.value && p.lists(entry.key)))
          entry.key,
    };
  }

  Future<Map<GroupId, String>> _creatorsOf(Iterable<GroupId> groups) async {
    final asked = groups.toSet();
    final unknown = asked.where((g) => !_creators.containsKey(g)).toList();
    if (unknown.isNotEmpty) {
      _creators.addAll(
        await api
            .creatorsOf(unknown)
            .timeout(_lookupTimeOut, onTimeout: () => const {}),
      );
    }
    return {
      for (final group in asked)
        if (_creators[group] case final creator?) group: creator,
    };
  }

  Future<List<CreatorPlans>> _load(List<String> creators) async {
    try {
      final result = await _fetchPlans(creators);
      return CreatorPlans.newestOf(result.events, creators: creators);
    } catch (e) {
      lg.i('loading creator plans failed: $e');
      return const [];
    }
  }

  Future<({OwnPlansStatus status, CreatorPlans? plans})> ownPlans() async {
    final me = currentSigner?.getPublicKey();
    if (me == null) {
      return (status: OwnPlansStatus.none, plans: null);
    }
    try {
      final result = await _fetchPlans([me]);
      if (!result.isReliable) {
        return (status: OwnPlansStatus.notLoaded, plans: null);
      }
      final plans =
          CreatorPlans.newestOf(result.events, creators: [me]).firstOrNull;
      return (
        status: plans == null ? OwnPlansStatus.none : OwnPlansStatus.loaded,
        plans: plans,
      );
    } catch (e) {
      lg.i('loading own plans failed: $e');
      return (status: OwnPlansStatus.notLoaded, plans: null);
    }
  }

  Future<AddToPlansStatus> addToPlans(GroupId groupId) async {
    final signer = currentSigner;
    if (signer == null || !signer.canSign()) {
      return AddToPlansStatus.notSigned;
    }
    final (:status, :plans) = await ownPlans();
    if (plans == null) {
      return status == OwnPlansStatus.none
          ? AddToPlansStatus.noPlans
          : AddToPlansStatus.notLoaded;
    }
    if (plans.creator != signer.getPublicKey()) {
      return AddToPlansStatus.notLoaded;
    }
    if (plans.lists(groupId)) {
      return AddToPlansStatus.added;
    }

    final event = plans.withCommunity(
      groupId,
      createdAt: math.max(
        currentUnixTimestampSeconds(),
        plans.event.createdAt + 1,
      ),
    );
    try {
      await signer.sign(event);
    } catch (_) {
      return AddToPlansStatus.notSigned;
    }
    if (event.sig.isEmpty) {
      return AddToPlansStatus.notSigned;
    }
    try {
      return await _publishPlans(event)
          ? AddToPlansStatus.added
          : AddToPlansStatus.notSent;
    } catch (e) {
      lg.i('publishing plans failed: $e');
      return AddToPlansStatus.notSent;
    }
  }

  Future<({UseCodeStatus status, String reason})> useCode(
    GroupId groupId, {
    required String code,
    required String name,
  }) async {
    final relays = communities.relays;
    final result = await communities.sendWhileOpen(
      groupId,
      () => Nip29Builder.joinRequest(
        groupId,
        code: code,
        tracker: relays.tracker,
      ),
    );
    final reason = result.message;
    if (result.isAccepted ||
        result.refusal?.code == GroupRefusalCode.duplicate) {
      await communities.addToList(groupId, name: name);
      return (status: UseCodeStatus.joined, reason: reason);
    }
    if (result.refusal?.code == GroupRefusalCode.authRequired) {
      return (status: UseCodeStatus.signInNeeded, reason: reason);
    }
    final answer = reason.trim().toLowerCase();
    final isCodeRefused = result.status == GroupSendStatus.refused &&
        ['restricted:', 'blocked:', 'invalid'].any(answer.startsWith);
    return (
      status:
          isCodeRefused ? UseCodeStatus.codeRefused : UseCodeStatus.tryAgain,
      reason: reason,
    );
  }

  Future<GroupInfo?> infoOf(GroupId groupId) {
    final known = _infos[groupId];
    if (known != null) {
      return known;
    }
    final loading = _loadInfo(groupId);
    _infos[groupId] = loading;
    loading.then((info) {
      if (info == null) {
        _infos.remove(groupId);
      }
    });
    return loading;
  }

  Future<GroupInfo?> _loadInfo(GroupId groupId) async {
    try {
      final result = await communities.relays.query(groupId, [
        Filter(kinds: [EventKind.GROUP_METADATA]),
      ]);
      GroupInfo? newest;
      for (final event in result.events) {
        final info = GroupInfo.fromEvent(event, groupId.relay);
        if (info != null && info.createdAt >= (newest?.createdAt ?? 0)) {
          newest = info;
        }
      }
      return newest;
    } catch (e) {
      lg.i('loading community info failed: $e');
      return null;
    }
  }

  static Future<CreatorPlansFetchResult> _fetchFromRelays(
    List<String> creators,
  ) async {
    final core = nc;
    final asked = {...constantRelays, ...currentUserRelayList.urls};
    final filter = Filter(kinds: [CreatorPlans.kind], authors: creators);
    final events = <String, Event>{
      for (final event in await core.db.loadEvents(f: filter)) event.id: event,
    };
    final answered = <String>{};
    await core.doQuery(
      [filter],
      asked.toList(),
      timeOut: _timeOut,
      source: EventsSource.relays,
      eventCallBack: (event, _) => events[event.id] = event,
      eoseCallBack: (_, __, relay, ___) => answered.add(relay),
    );
    return CreatorPlansFetchResult(
      events: events.values.toList(),
      asked: asked.length,
      answered: answered.length,
    );
  }

  static Future<bool> _publishToRelays(Event event) async {
    final isSent = await NostrFunctionsRepository.sendEvent(
      event: event,
      setProgress: false,
      relays: {...constantRelays, ...currentUserRelayList.writes}.toList(),
      relyOnUnsentEvents: false,
    );
    if (isSent) {
      await nc.db.saveEvent(event);
    }
    return isSent;
  }
}
