import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/services/group_relay_service.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../models/app_models/diverse_functions.dart';
import '../models/community_notification.dart';
import '../models/community_settings.dart';
import '../utils/utils.dart';
import 'communities_repository.dart';

typedef CommunityNotificationDelivery = Future<bool> Function(
  Event event,
  String pubkey,
);

class CommunityNotifications {
  CommunityNotifications({
    required this.deliver,
    CommunitiesRepository? repository,
    String? Function(GroupId groupId)? nameOf,
    int? startedAt,
    bool Function()? isInFront,
  })  : _repository = repository ?? communitiesRepository,
        _isInFront = isInFront ??
            (() =>
                WidgetsBinding.instance.lifecycleState ==
                AppLifecycleState.resumed),
        _nameOf = nameOf ?? ((id) => communitiesCubit.entryOf(id)?.name),
        _startedAt = startedAt ?? _now() {
    _list = _repository.listChanges.listen(
      (list) => list == null ? _stop() : _sync(),
      onError: (_) {},
    );
    _settings = _repository.settingsChanges.listen((_) => _sync());
    _sync();
  }

  static const int _maxSaved = 200;
  static const int _maxSeen = 2000;
  static const int _overlap = 60;
  static const int _catchUpMessages = 50;
  static const Duration _longestCatchUp = Duration(days: 7);
  static const Duration _saveDelay = Duration(seconds: 1);

  final CommunityNotificationDelivery deliver;
  final CommunitiesRepository _repository;
  final String? Function(GroupId groupId) _nameOf;
  final bool Function() _isInFront;

  late final StreamSubscription<GroupsList?> _list;
  late final StreamSubscription<CommunitySettings> _settings;

  final Map<String, Map<String, CommunityNotification>> _saved = {};
  final Set<String> _seen = {};
  final Map<GroupId, int> _watchedSince = {};
  final Map<String, int> _newest = {};
  final Map<String, GroupSubscription> _live = {};
  final Map<String, Set<GroupId>> _liveGroups = {};

  Map<String, int> _until = {};
  int _startedAt;
  String? _owner;
  CommunityNotificationsMode? _mode;
  Timer? _saveTimer;

  static int _now() => DateTime.now().millisecondsSinceEpoch ~/ 1000;

  Map<String, CommunityNotification> _savedOf(String pubkey) =>
      _saved.putIfAbsent(
        pubkey,
        () => {
          for (final json
              in localDatabaseRepository.getCommunityNotifications(pubkey))
            if (CommunityNotification.fromJson(json) case final item?)
              item.event.id: item,
        },
      );

  List<Event> eventsOf(String pubkey) => [
        for (final item in _savedOf(pubkey).values)
          if (!isUserMuted(item.event.pubkey)) item.event,
      ];

  CommunityNotification? of(Event event) {
    final pubkey = currentSigner?.getPublicKey();
    final id = Nip29.groupIdOf(event);
    if (pubkey == null || id == null) {
      return null;
    }
    final saved = _savedOf(pubkey)[event.id];
    if (saved != null) {
      return saved;
    }
    final entry = _repository.groupsList?.groups
        .where((g) => g.groupId.id == id)
        .firstOrNull;
    return entry == null
        ? null
        : CommunityNotification(
            event: event,
            groupId: entry.groupId,
            name: _nameOf(entry.groupId) ?? entry.name,
          );
  }

  void _sync() {
    final list = _repository.groupsList;
    final signer = currentSigner;
    if (list == null || signer == null || !signer.canSign()) {
      _stop();
      return;
    }

    final pubkey = signer.getPublicKey();
    if (_owner != pubkey) {
      _stop();
      _owner = pubkey;
      _until = localDatabaseRepository.getCommunityNotificationsUntil(pubkey);
      _seen.addAll(_savedOf(pubkey).keys);
    }

    final settings = _repository.settings;
    final isFirst = _mode == null;
    if (_mode != settings.notifications) {
      _mode = settings.notifications;
      _liveGroups.clear();
      _watchedSince.clear();
      _newest.clear();
    }

    final watched = _mode == CommunityNotificationsMode.off
        ? <GroupId>{}
        : {
            for (final group in list.groups)
              if (!settings.isMuted(group.groupId)) group.groupId,
          };
    final now = _now();
    int resumeFrom(String relay) => math.max(
          _until.putIfAbsent(relay, () => _startedAt),
          now - _longestCatchUp.inSeconds,
        );
    _watchedSince.removeWhere((id, _) => !watched.contains(id));
    final byRelay = <String, Set<GroupId>>{};
    for (final id in watched) {
      _watchedSince.putIfAbsent(
        id,
        () => isFirst ? resumeFrom(id.relay) : now,
      );
      byRelay.putIfAbsent(id.relay, () => {}).add(id);
    }

    for (final relay in _live.keys.toList()) {
      if (!byRelay.containsKey(relay)) {
        _live.remove(relay)?.cancel();
        _liveGroups.remove(relay);
      }
    }
    for (final entry in byRelay.entries) {
      _follow(entry.key, entry.value, pubkey);
    }
  }

  void _follow(String relay, Set<GroupId> ids, String pubkey) {
    final current = _live[relay];
    final groups = _liveGroups[relay];
    if (current != null &&
        !current.isCancelled &&
        groups != null &&
        groups.length == ids.length &&
        groups.containsAll(ids)) {
      return;
    }

    _liveGroups[relay] = ids;
    _live[relay] = _repository.relays.subscribeRelay(
      relay,
      [
        Filter(
          kinds: CommunityNotification.kinds,
          h: ids.map((e) => e.id).toList(),
          p: _mode == CommunityNotificationsMode.every ? null : [pubkey],
          limit: _mode == CommunityNotificationsMode.every
              ? _catchUpMessages
              : null,
          since: math.max(
            ids.map((id) => _watchedSince[id]!).reduce(math.min),
            (_newest[relay] ?? 0) - _overlap,
          ),
        ),
      ],
      onEvent: (event) => unawaited(_onEvent(relay, event, pubkey)),
    );
    current?.cancel();
  }

  Future<void> _onEvent(String relay, Event event, String pubkey) async {
    final name = Nip29.groupIdOf(event);
    if (_owner != pubkey ||
        name == null ||
        !CommunityNotification.kinds.contains(event.kind)) {
      return;
    }
    final groupId = GroupId(name, relay);
    final since = _watchedSince[groupId];
    if (since == null || event.createdAt < since) {
      return;
    }
    _newest[relay] = math.max(
      _newest[relay] ?? 0,
      math.min(event.createdAt, _now()),
    );

    final isOnlyMessage = CommunityNotification.typeOf(event, pubkey) ==
        CommunityNotificationType.message;
    if (event.pubkey == pubkey ||
        isUserMuted(event.pubkey) ||
        isThreadMutedByEvent(event) ||
        (isOnlyMessage && _mode != CommunityNotificationsMode.every) ||
        !_seen.add(event.id)) {
      return;
    }
    if (_seen.length > _maxSeen) {
      _seen.remove(_seen.first);
    }
    if (event.kind == EventKind.CHAT_MESSAGE &&
        (_isRead(groupId, event) ||
            (_repository.relays.isOpened(groupId) && _isInFront()))) {
      return;
    }

    final saved = _savedOf(pubkey);
    saved[event.id] = CommunityNotification(
      event: event,
      groupId: groupId,
      name: _nameOf(groupId) ?? _listedName(groupId),
    );
    if (!await deliver(event, pubkey)) {
      saved.remove(event.id);
      return;
    }
    if (saved.length > _maxSaved) {
      saved.remove(saved.keys.first);
    }
    _saveTimer ??= Timer(_saveDelay, () => unawaited(_save(pubkey)));
  }

  bool _isRead(GroupId groupId, Event event) =>
      event.createdAt <= (_repository.settings.lastReadOf(groupId) ?? 0);

  Future<void> saveProgress() async {
    final owner = _owner;
    if (owner == null) {
      return;
    }
    final now = _now();
    for (final relay in _live.keys) {
      if (_repository.relays.stateOf(relay).isOnline) {
        _until[relay] = now;
      }
    }
    await localDatabaseRepository.setCommunityNotificationsUntil(owner, _until);
  }

  String _listedName(GroupId groupId) {
    final name = _repository.groupsList?.groups
            .where((g) => g.groupId == groupId)
            .firstOrNull
            ?.name
            .trim() ??
        '';
    return name.isEmpty ? groupId.id : name;
  }

  Future<void> _save(String pubkey) async {
    _saveTimer?.cancel();
    _saveTimer = null;
    await localDatabaseRepository.setCommunityNotifications(
      pubkey,
      [for (final item in _savedOf(pubkey).values) item.toJson()],
    );
  }

  void _cancelAll() {
    for (final subscription in _live.values) {
      subscription.cancel();
    }
    _live.clear();
    _liveGroups.clear();
    _watchedSince.clear();
    _newest.clear();
  }

  void _stop() {
    final owner = _owner;
    if (owner == null) {
      return;
    }
    if (_saveTimer != null) {
      unawaited(_save(owner));
    }
    unawaited(saveProgress());
    _cancelAll();
    _seen.clear();
    _owner = null;
    _mode = null;
    _startedAt = _now();
  }

  Future<void> dispose() async {
    _stop();
    await _list.cancel();
    await _settings.cancel();
  }
}
