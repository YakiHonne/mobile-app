import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/services/group_relay_service.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../models/app_models/diverse_functions.dart';
import '../../models/community_models.dart';
import '../../models/community_settings.dart';
import '../../repositories/communities_repository.dart';
import '../../utils/utils.dart';

part 'communities_state.dart';

class CommunitiesCubit extends Cubit<CommunitiesState> {
  CommunitiesCubit({CommunitiesRepository? repository})
      : _repository = repository ?? communitiesRepository,
        super(const CommunitiesState()) {
    _list = _repository.listChanges.listen(
      _onList,
      onError: (_) {
        if (!isClosed) {
          emit(state.copyWith(isLoading: false));
        }
      },
    );
    _settings = _repository.settingsChanges.listen(_onSettings);
    final current = _repository.groupsList;
    if (current != null) {
      _onList(current);
    }
  }

  static const int _communitiesPerRequest = 20;

  final CommunitiesRepository _repository;
  final Map<GroupId, CommunityEntry> _entries = {};
  final Map<String, GroupSubscription> _live = {};
  final Map<String, Set<GroupId>> _liveGroups = {};

  late final StreamSubscription<GroupsList?> _list;
  late final StreamSubscription<CommunitySettings> _settings;

  int _generation = 0;

  String? get _me => currentSigner?.getPublicKey();

  CommunityEntry? entryOf(GroupId groupId) => _entries[groupId];

  void _onList(GroupsList? list) {
    if (isClosed) {
      return;
    }
    if (list == null) {
      _generation++;
      _entries.clear();
      _stopLive();
      emit(CommunitiesState(isLoading: canSign()));
      return;
    }

    final saved = {for (final g in list.groups) g.groupId: g.name};
    final added = saved.keys.where((id) => !_entries.containsKey(id)).toList();
    _entries.removeWhere((id, _) => !saved.containsKey(id));
    for (final item in saved.entries) {
      _entries[item.key] =
          (_entries[item.key] ?? CommunityEntry(groupId: item.key)).copyWith(
        savedName: item.value,
        isMuted: _repository.settings.isMuted(item.key),
        lastRead: _repository.settings.lastReadOf(item.key),
      );
    }

    _markFirstVisit(added);
    emit(
      state.copyWith(
        isListLoaded: true,
        isLoading: added.isNotEmpty && state.isLoading,
      ),
    );
    _emitEntries();
    unawaited(_load(added));
  }

  void _markFirstVisit(List<GroupId> ids) {
    final fresh = ids
        .where((id) => _repository.settings.lastReadOf(id) == null)
        .toList();
    if (fresh.isEmpty) {
      return;
    }
    final now = _now();
    for (final id in fresh) {
      _entries[id] = _entries[id]!.copyWith(lastRead: now);
    }
    unawaited(
      _repository.updateSettings(
        (s) => s.withLastRead({for (final id in fresh) id: now}),
      ),
    );
  }

  Future<void> refresh() async {
    if (!canSign()) {
      return;
    }
    if (!state.isListLoaded) {
      emit(state.copyWith(isLoading: true));
    }
    await _repository.loadGroupsList();
    if (_entries.isNotEmpty) {
      await _load(_entries.keys.toList());
    } else if (!isClosed) {
      emit(state.copyWith(isLoading: false));
    }
  }

  Future<void> _load(List<GroupId> ids) async {
    final generation = _generation;
    final byRelay = <String, List<GroupId>>{};
    for (final id in ids) {
      byRelay.putIfAbsent(id.relay, () => []).add(id);
    }
    await Future.wait([
      for (final entry in byRelay.entries)
        _loadRelay(generation, entry.key, entry.value),
    ]);
    if (!isClosed && generation == _generation) {
      emit(state.copyWith(isLoading: false));
    }
  }

  Future<void> _loadRelay(
    int generation,
    String relay,
    List<GroupId> ids,
  ) async {
    for (var i = 0; i < ids.length; i += _communitiesPerRequest) {
      final chunk = ids.skip(i).take(_communitiesPerRequest).toList();
      final result = await _repository.relays.queryRelay(relay, [
        Filter(
          kinds: const [
            EventKind.GROUP_METADATA,
            EventKind.GROUP_ADMINS,
            EventKind.GROUP_MEMBERS,
          ],
          d: chunk.map((e) => e.id).toList(),
        ),
        for (final id in chunk)
          Filter(kinds: communityMessageKinds, h: [id.id], limit: 1),
      ]);
      if (isClosed || generation != _generation) {
        return;
      }
      final isReachable = result.status != GroupQueryStatus.unreachable &&
          (result.status != GroupQueryStatus.timeout ||
              result.events.isNotEmpty);
      for (final id in chunk) {
        _update(id, (e) => e.copyWith(isReachable: isReachable));
      }
      _repository.known.addAll(result.events, relay);
      final admins = <GroupId, List<String>>{};
      for (final event in result.events.reversed) {
        _apply(relay, event);
        final found = GroupAdmins.fromEvent(event, relay);
        if (found != null) {
          admins[found.groupId] = found.pubkeys;
        }
      }
      unawaited(_repository.rememberAdmins(admins));
      _emitEntries();
    }
    _followRelay(relay);
  }

  void _followRelay(String relay) {
    final ids = _entries.keys.where((id) => id.relay == relay).toSet();
    final followed = _liveGroups[relay];
    if (followed != null &&
        followed.length == ids.length &&
        followed.containsAll(ids)) {
      return;
    }
    _live.remove(relay)?.cancel();
    _liveGroups.remove(relay);
    if (ids.isEmpty) {
      return;
    }
    final names = ids.map((e) => e.id).toList();
    _liveGroups[relay] = ids;
    _live[relay] = _repository.relays.subscribeRelay(
      relay,
      [
        Filter(
          kinds: const [
            ...communityMessageKinds,
            EventKind.GROUP_DELETE_EVENT,
          ],
          h: names,
          since: _now(),
        ),
        Filter(kinds: const [EventKind.GROUP_METADATA], d: names),
      ],
      onEvent: (event) {
        if (!isClosed && _apply(relay, event)) {
          _emitEntries();
        }
      },
    );
  }

  bool _apply(String relay, Event event) {
    final name = Nip29.groupIdOf(event);
    if (name == null) {
      return false;
    }
    final id = GroupId(name, relay);
    final entry = _entries[id];
    if (entry == null) {
      return false;
    }
    switch (event.kind) {
      case EventKind.GROUP_METADATA:
        final info = GroupInfo.fromEvent(event, relay);
        if (info != null && info.createdAt >= (entry.info?.createdAt ?? 0)) {
          _entries[id] = entry.copyWith(info: info, isReachable: true);
        }
      case EventKind.GROUP_MEMBERS:
        _entries[id] = entry.copyWith(
          membersCount: GroupMembers.fromEvent(event, relay)?.count,
        );
      case EventKind.GROUP_DELETE_EVENT:
        final last = entry.lastMessage?.id;
        if (event.tags.any((t) => t.length > 1 && t[0] == 'e' && t[1] == last)) {
          _entries[id] = entry.copyWith(clearLastMessage: true);
          unawaited(_loadRelay(_generation, relay, [id]));
        }
      default:
        if (!communityMessageKinds.contains(event.kind) ||
            isUserMuted(event.pubkey) ||
            event.createdAt < (entry.lastMessage?.createdAt ?? 0)) {
          return false;
        }
        _entries[id] = entry.copyWith(lastMessage: event);
    }
    return true;
  }

  void _update(GroupId id, CommunityEntry Function(CommunityEntry entry) change) {
    final entry = _entries[id];
    if (entry != null) {
      _entries[id] = change(entry);
    }
  }

  void markRead(GroupId groupId, Event? newest) {
    final entry = _entries[groupId];
    if (entry == null || newest == null) {
      return;
    }
    final now = _now();
    final readUntil = newest.createdAt > now ? now : newest.createdAt;
    if (readUntil <= (entry.lastRead ?? 0)) {
      return;
    }
    _entries[groupId] = entry.copyWith(lastRead: readUntil);
    _emitEntries();
    unawaited(
      _repository.updateSettings((s) => s.withLastRead({groupId: readUntil})),
    );
  }

  void _onSettings(CommunitySettings settings) {
    var changed = false;
    for (final id in _entries.keys.toList()) {
      final isMuted = settings.isMuted(id);
      if (_entries[id]!.isMuted != isMuted) {
        changed = true;
        _entries[id] = _entries[id]!.copyWith(isMuted: isMuted);
      }
    }
    if (changed && !isClosed) {
      _emitEntries();
    }
  }

  void _emitEntries() {
    if (isClosed) {
      return;
    }
    final me = _me;
    for (final id in _entries.keys.toList()) {
      final entry = _entries[id]!;
      final last = entry.lastMessage;
      _entries[id] = entry.copyWith(
        isUnread: last != null &&
            !entry.isMuted &&
            last.pubkey != me &&
            last.createdAt > (entry.lastRead ?? 0),
      );
    }
    final sorted = _entries.values.toList()
      ..sort((a, b) {
        final byDate = (b.lastMessage?.createdAt ?? 0)
            .compareTo(a.lastMessage?.createdAt ?? 0);
        return byDate != 0
            ? byDate
            : a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
    emit(state.copyWith(communities: sorted));
  }

  static int _now() => DateTime.now().millisecondsSinceEpoch ~/ 1000;

  void _stopLive() {
    for (final subscription in _live.values) {
      subscription.cancel();
    }
    _live.clear();
    _liveGroups.clear();
  }

  @override
  Future<void> close() {
    _generation++;
    _stopLive();
    unawaited(_list.cancel());
    unawaited(_settings.cancel());
    return super.close();
  }
}
