import 'dart:async';
import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../utils/utils.dart';
import 'discover_communities_source.dart';
import 'discover_ranking.dart';

part 'discover_communities_state.dart';

class _DiscoverResults {
  final Map<GroupId, GroupInfo> infos = {};
  final Map<GroupId, int> membersCounts = {};
  FollowsCommunities follows = const FollowsCommunities();
}

class DiscoverCommunitiesCubit extends Cubit<DiscoverCommunitiesState> {
  DiscoverCommunitiesCubit({
    DiscoverCommunitiesSource source = const DiscoverCommunitiesSource(),
    this.findForSubscribers,
  })  : _source = source,
        super(const DiscoverCommunitiesState()) {
    _account = _source.accountChanges.listen((_) => _onAccountChanged());
  }

  static const String defaultRelay = 'wss://premium.yakihonne.com';
  static const Duration _maxAge = Duration(minutes: 10);
  static const int _communitiesPerRelay = 50;

  final Future<Set<GroupId>> Function(Iterable<GroupId> groups)?
      findForSubscribers;
  final DiscoverCommunitiesSource _source;
  late final StreamSubscription<void> _account;

  int _generation = 0;
  Future<void>? _running;
  DateTime? _loadedAt;
  String? _owner;
  bool _hadFollows = false;
  bool _wasShown = false;

  Future<void> ensureLoaded() async {
    _wasShown = true;
    final loadedAt = _loadedAt;
    if (loadedAt != null && DateTime.now().difference(loadedAt) < _maxAge) {
      return;
    }
    await refresh();
  }

  Future<void> refresh() {
    final running = _running;
    if (running != null) {
      return running;
    }
    late final Future<void> current;
    current = _load(++_generation).whenComplete(() {
      if (identical(_running, current)) {
        _running = null;
      }
    });
    return _running = current;
  }

  void _onAccountChanged() {
    if (isClosed || !_wasShown) {
      return;
    }
    final isSameAccount = _source.pubkey == _owner;
    if (isSameAccount && (_hadFollows || _source.cachedFollows.isEmpty)) {
      return;
    }
    _generation++;
    _running = null;
    _loadedAt = null;
    if (!isSameAccount) {
      emit(const DiscoverCommunitiesState());
    }
    unawaited(refresh());
  }

  bool _isStale(int generation) => isClosed || generation != _generation;

  Future<void> _load(int generation) async {
    _owner = _source.pubkey;
    _hadFollows = _source.cachedFollows.isNotEmpty;
    final results = _DiscoverResults();
    final isFirstLoad = state.isEmpty;
    emit(state.copyWith(isLoading: true));

    try {
      final own = await _source.ownRelays();
      if (_isStale(generation)) {
        return;
      }
      results.follows = await _loadFollows(generation);
      if (_isStale(generation)) {
        return;
      }

      final relays = discoverRelays(
        own: own,
        defaultRelay: defaultRelay,
        follows: results.follows.relays,
      );
      await Future.wait([
        for (final relay in relays)
          _loadRelay(generation, relay, results, isFirstLoad),
      ]);
    } catch (e) {
      lg.e('loading discover communities failed: $e');
    }

    if (_isStale(generation)) {
      return;
    }
    if (results.infos.isNotEmpty) {
      _loadedAt = DateTime.now();
      _emitResults(results);
    }
    emit(state.copyWith(isLoading: false));
    unawaited(_findForSubscribers(generation));
  }

  Future<void> _findForSubscribers(int generation) async {
    final private = [
      for (final community in [...state.followed, ...state.newest])
        if (community.info.isPrivate) community.groupId,
    ];
    final find = findForSubscribers;
    if (find == null || private.isEmpty) {
      return;
    }
    try {
      final found = await find(private);
      if (!_isStale(generation)) {
        emit(state.copyWith(forSubscribers: found));
      }
    } catch (e) {
      lg.i('finding subscriber communities failed: $e');
    }
  }

  Future<FollowsCommunities> _loadFollows(int generation) async {
    try {
      final follows = await _source.follows();
      if (follows.isEmpty || _isStale(generation)) {
        return const FollowsCommunities();
      }
      _hadFollows = true;
      return FollowsCommunities.fromLists(
        await _source.listsOf(follows),
        follows,
      );
    } catch (e) {
      lg.e('loading follows for discover failed: $e');
      return const FollowsCommunities();
    }
  }

  Future<void> _loadRelay(
    int generation,
    String relay,
    _DiscoverResults results,
    bool showProgress,
  ) async {
    try {
      final followed =
          results.follows.idsOn(relay).take(_communitiesPerRelay).toList();
      final metadata = await _source.query(relay, [
        Filter(
          kinds: const [EventKind.GROUP_METADATA],
          limit: _communitiesPerRelay,
        ),
        if (followed.isNotEmpty)
          Filter(kinds: const [EventKind.GROUP_METADATA], d: followed),
      ]);
      if (_isStale(generation)) {
        return;
      }

      final found = <String>{};
      for (final event in metadata.events) {
        final info = GroupInfo.fromEvent(event, relay);
        if (info == null) {
          continue;
        }
        final current = results.infos[info.groupId];
        if (current == null || info.createdAt > current.createdAt) {
          results.infos[info.groupId] = info;
        }
        found.add(info.groupId.id);
      }
      found.removeWhere((id) {
        final info = results.infos[GroupId(id, relay)];
        return info == null || !isListedInDiscover(info);
      });
      if (showProgress && found.isNotEmpty) {
        _emitResults(results);
      }

      final ids = found.toList();
      await Future.wait([
        for (var i = 0; i < ids.length; i += _communitiesPerRelay)
          _loadMembers(
            generation,
            relay,
            ids.sublist(i, math.min(i + _communitiesPerRelay, ids.length)),
            results,
          ),
      ]);
      if (showProgress && found.isNotEmpty && !_isStale(generation)) {
        _emitResults(results);
      }
    } catch (e) {
      lg.e('loading communities of $relay failed: $e');
    }
  }

  Future<void> _loadMembers(
    int generation,
    String relay,
    List<String> ids,
    _DiscoverResults results,
  ) async {
    final response = await _source.query(relay, [
      Filter(kinds: const [EventKind.GROUP_MEMBERS], d: ids),
    ]);
    if (_isStale(generation)) {
      return;
    }
    final newest = <GroupId, GroupMembers>{};
    for (final event in response.events) {
      final members = GroupMembers.fromEvent(event, relay);
      if (members != null &&
          members.createdAt >= (newest[members.groupId]?.createdAt ?? 0)) {
        newest[members.groupId] = members;
      }
    }
    for (final members in newest.values) {
      results.membersCounts[members.groupId] = members.count;
    }
  }

  void _emitResults(_DiscoverResults results) {
    final ranked = rankCommunities(
      infos: results.infos.values,
      membersCounts: results.membersCounts,
      followers: results.follows.followers,
    );
    emit(state.copyWith(followed: ranked.followed, newest: ranked.newest));
  }

  @override
  Future<void> close() {
    _generation++;
    unawaited(_account.cancel());
    return super.close();
  }
}
