import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/nostr_core.dart';
import 'package:nostr_core_enhanced/services/group_move_service.dart';
import 'package:nostr_core_enhanced/services/group_relay_service.dart';
import 'package:nostr_core_enhanced/services/groups_list_service.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../logic/discover_communities_cubit/discover_ranking.dart';
import '../models/community_settings.dart';
import '../utils/utils.dart';
import 'known_communities.dart';
import 'nostr_functions_repository.dart';

enum CommunityJoinStatus {
  joined,
  joinedListNotSaved,
  badInvite,
  removed,
  signInNeeded,
  noAnswer,
  notSigned,
  refused,
}

enum CommunityLeaveStatus {
  left,
  leftListNotSaved,
  refused,
  signInNeeded,
  noAnswer,
  notSigned,
}

enum CommunitySwitchStatus { switched, switchedNotSaved, notThere }

class CommunityPreview {
  const CommunityPreview({required this.info, this.membersCount});

  final GroupInfo info;
  final int? membersCount;
}

class CommunityInvite extends Equatable {
  const CommunityInvite({required this.code, required this.createdAt});

  final String code;
  final int createdAt;

  DateTime get date => DateTime.fromMillisecondsSinceEpoch(createdAt * 1000);

  @override
  List<Object?> get props => [code, createdAt];
}

enum CommunityRelayStatus { found, badAddress, unreachable, noGroups }

class CommunityRelayCheck {
  const CommunityRelayCheck(this.status, {this.relay, this.names = const []});

  final CommunityRelayStatus status;
  final String? relay;
  final List<String> names;
}

class CommunitiesRepository {
  CommunitiesRepository({
    this.retryDelays = const [
      Duration(seconds: 15),
      Duration(minutes: 1),
      Duration(minutes: 5),
      Duration(minutes: 15),
    ],
    GroupMoveService? moves,
    List<String> Function()? followed,
  })  : _givenMoves = moves,
        _followed = followed ?? (() => contactListCubit.contacts);

  static const Duration _documentMaxAge = Duration(days: 1);
  static const int _relayPreviewLimit = 20;
  static const int _relayPreviewNames = 3;
  static const int _invitesLimit = 100;

  static const Duration _moveCheckAge = Duration(days: 1);

  final List<Duration> retryDelays;
  final GroupMoveService? _givenMoves;
  final List<String> Function() _followed;
  Timer? _retryTimer;
  int _retries = 0;

  final StreamController<GroupsList?> _listChanges =
      StreamController.broadcast();
  final StreamController<CommunitySettings> _settingsChanges =
      StreamController.broadcast();
  final Map<String, CommunitySettings> _settings = {};
  final Set<String> _declinedSignIn = {};
  Map<String, GroupRelayDocument>? _documents;
  GroupsList? _groupsList;
  String? _groupsListOwner;

  Stream<GroupsList?> get listChanges => _listChanges.stream;

  Stream<CommunitySettings> get settingsChanges => _settingsChanges.stream;

  late final GroupRelayService relays = GroupRelayService(
    createCore: () => NostrCore(db: nc.db, loadRemoteCache: false),
    signer: () => currentSigner,
    autoSignIn: isAutoSignIn,
    isOwnRelay: isOwnRelay,
    loadDocument: _loadDocument,
  );

  late final GroupsListService _lists = GroupsListService(
    fetch: GroupsListService.coreFetch(
      nc,
      () => currentUserRelayList.urls.toList(),
    ),
    cached: _cachedList,
    save: nc.db.saveEvent,
    publish: (event) => NostrFunctionsRepository.sendEvent(
      event: event,
      setProgress: false,
      relays: currentUserRelayList.writes,
      relyOnUnsentEvents: false,
    ),
  );

  late final GroupMoveService _moves = _givenMoves ??
      GroupMoveService(
        fetch: GroupMoveService.coreFetch(
          nc,
          () => {
            ...currentUserRelayList.urls,
            ...DEFAULT_BOOTSTRAP_RELAYS,
          }.toList(),
          excludedRelays: communityRelays,
        ),
      );

  GroupsList? get groupsList {
    final saved =
        _groupsListOwner == currentSigner?.getPublicKey() ? _groupsList : null;
    final unsaved = settings.unsavedChanges;
    return unsaved.isEmpty
        ? saved
        : CommunitySettings.applyChanges(saved ?? const GroupsList(), unsaved);
  }

  Future<bool> saveUnsavedChanges() async {
    final changes = settings.unsavedChanges;
    if (changes.isEmpty) {
      return true;
    }

    final pubkey = currentSigner?.getPublicKey();
    final result = await editGroupsList(
      (list) => CommunitySettings.applyChanges(list, changes),
    );
    if (currentSigner?.getPublicKey() != pubkey) {
      return result.isSuccess;
    }

    if (result.isSuccess) {
      await updateSettings((s) => s.withSaved(changes));
      if (settings.unsavedChanges.isEmpty) {
        _retryTimer?.cancel();
        _retries = 0;
      }
    } else {
      _retryLater();
    }
    return result.isSuccess;
  }

  Future<bool> _changeList(
    CommunitySettings Function(CommunitySettings settings) change,
  ) async {
    await updateSettings(change);
    _listChanges.add(groupsList);
    return saveUnsavedChanges();
  }

  void _retryLater() {
    if (_retries >= retryDelays.length) {
      return;
    }
    _retryTimer?.cancel();
    _retryTimer = Timer(
      retryDelays[_retries++],
      () => unawaited(saveUnsavedChanges()),
    );
  }

  void retryUnsavedChanges() {
    if (settings.unsavedChanges.isNotEmpty) {
      _retries = 0;
      unawaited(saveUnsavedChanges());
    }
  }

  Future<GroupsList?> loadGroupsList() async {
    final pubkey = currentSigner?.getPublicKey();
    if (pubkey == null) {
      return null;
    }
    if (_groupsList == null) {
      _listChanges.add(groupsList);
    }

    try {
      final list =
          await _lists.load(pubkey) ?? await _lists.loadCached(pubkey);
      _setGroupsList(pubkey, list);
    } catch (e) {
      lg.e('loading communities list failed: $e');
    }

    if (groupsList == null && currentSigner?.getPublicKey() == pubkey) {
      _listChanges.addError(StateError('communities list not loaded'));
    }
    retryUnsavedChanges();

    return groupsList;
  }

  Future<GroupsListEditResult> editGroupsList(
    GroupsList Function(GroupsList list) change,
  ) async {
    final signer = currentSigner;
    if (signer == null || !signer.canSign()) {
      return const GroupsListEditResult(GroupsListEditStatus.signFailed);
    }

    final result = await _lists.edit(signer, change);
    if (result.isSuccess) {
      _setGroupsList(signer.getPublicKey(), result.list);
    }

    return result;
  }

  Future<Set<String>> communityRelays() async {
    final pubkey = currentSigner?.getPublicKey();
    if (pubkey == null) {
      return {};
    }

    final list = groupsList ?? await _lists.loadCached(pubkey);

    return {...?list?.groupRelays, ...?list?.relays};
  }

  CommunitySettings get settings {
    final pubkey = currentSigner?.getPublicKey();
    return pubkey == null
        ? const CommunitySettings()
        : _settings.putIfAbsent(
            pubkey,
            () => localDatabaseRepository.getCommunitySettings(pubkey),
          );
  }

  Future<void> updateSettings(
    CommunitySettings Function(CommunitySettings settings) change,
  ) async {
    final pubkey = currentSigner?.getPublicKey();
    if (pubkey == null) {
      return;
    }

    final updated = change(settings);
    if (updated == settings) {
      return;
    }

    _settings[pubkey] = updated;
    _settingsChanges.add(updated);
    await localDatabaseRepository.setCommunitySettings(pubkey, updated);
  }

  bool isOwnRelay(String relay) =>
      groupsList?.groupRelays.contains(GroupId.normalizeRelay(relay)) ?? false;

  bool isInList(GroupId groupId) => groupsList?.contains(groupId) ?? false;

  bool isAutoSignIn(String relay) => settings.signsInTo(relay);

  Future<void> setAutoSignIn(String relay, {required bool enabled}) =>
      updateSettings((s) => s.withSignIn(relay, enabled: enabled));

  String _declineKey(String relay) =>
      '${currentSigner?.getPublicKey()} ${GroupId.normalizeRelay(relay)}';

  void declineSignIn(String relay) => _declinedSignIn.add(_declineKey(relay));

  bool shouldAskToSignIn(String relay) =>
      (currentSigner?.canSign() ?? false) &&
      !isAutoSignIn(relay) &&
      !_declinedSignIn.contains(_declineKey(relay)) &&
      relays.stateOf(relay).auth != GroupAuthStatus.signedIn;

  static String? relayFromAddress(String address) {
    final value = address
        .trim()
        .replaceFirst(RegExp('^https?://', caseSensitive: false), '');
    if (value.isEmpty || value.contains(RegExp(r'\s'))) {
      return null;
    }
    final relay = GroupId.normalizeRelay(value);
    final host = Uri.tryParse(relay)?.host ?? '';
    return host.contains('.') && Relay.clean(relay) != null ? relay : null;
  }

  Future<CommunityRelayCheck> checkRelay(String address) async {
    final relay = relayFromAddress(address);
    if (relay == null) {
      return const CommunityRelayCheck(CommunityRelayStatus.badAddress);
    }
    final document = await relays.documentOf(relay);
    if (document == null) {
      return CommunityRelayCheck(
        CommunityRelayStatus.unreachable,
        relay: relay,
      );
    }
    if (!document.supportsGroups) {
      return CommunityRelayCheck(CommunityRelayStatus.noGroups, relay: relay);
    }
    final result = await relays.queryRelay(relay, [
      Filter(kinds: [EventKind.GROUP_METADATA], limit: _relayPreviewLimit),
    ]);
    final names = <String, String>{};
    for (final event in result.events.reversed) {
      final info = GroupInfo.fromEvent(event, relay);
      if (info == null) {
        continue;
      }
      if (isListedInDiscover(info)) {
        names[info.groupId.id] = info.name.trim();
      } else {
        names.remove(info.groupId.id);
      }
    }
    return CommunityRelayCheck(
      result.status == GroupQueryStatus.unreachable
          ? CommunityRelayStatus.unreachable
          : CommunityRelayStatus.found,
      relay: relay,
      names: names.values.take(_relayPreviewNames).toList(),
    );
  }

  Future<bool> addRelay(String relay) async =>
      (await editGroupsList((list) => list.addRelay(relay))).isSuccess;

  Future<bool> removeRelay(String relay) async {
    final result = await editGroupsList(
      (list) => list.groupRelays.contains(GroupId.normalizeRelay(relay))
          ? list
          : list.removeRelay(relay),
    );
    return result.isSuccess;
  }

  final KnownCommunities known = KnownCommunities();
  final Map<GroupId, Future<CommunityPreview?>> _previews = {};

  Future<CommunityPreview?> previewOf(GroupId groupId) {
    final known = _previews[groupId];
    if (known != null) {
      return known;
    }
    final loading = _loadPreview(groupId);
    _previews[groupId] = loading;
    unawaited(
      loading.then((preview) {
        if (preview == null) {
          unawaited(_previews.remove(groupId));
        }
      }),
    );
    return loading;
  }

  Future<CommunityPreview?> _loadPreview(GroupId groupId) async {
    final result = await relays.query(groupId, [
      Filter(kinds: [EventKind.GROUP_METADATA, EventKind.GROUP_MEMBERS]),
    ]);
    known.addAll(result.events, groupId.relay);
    GroupInfo? info;
    int? membersCount;
    for (final event in result.events.reversed) {
      info = GroupInfo.fromEvent(event, groupId.relay) ?? info;
      membersCount =
          GroupMembers.fromEvent(event, groupId.relay)?.count ?? membersCount;
    }
    return info == null
        ? null
        : CommunityPreview(info: info, membersCount: membersCount);
  }

  Future<String?> linkOf(GroupId groupId) async {
    final self = (await relays.documentOf(groupId.relay))?.self;
    return self == null ? null : GroupLink.build(groupId, self);
  }

  Future<CommunityJoinStatus> join(
    GroupId groupId, {
    String? code,
    String? name,
  }) async {
    final result = await sendWhileOpen(
      groupId,
      () => Nip29Builder.joinRequest(
        groupId,
        code: code?.trim(),
        tracker: relays.tracker,
      ),
    );

    final joined = result.isAccepted ||
        result.refusal?.code == GroupRefusalCode.duplicate;
    if (joined) {
      final isSaved = await _changeList(
        (s) => s.withJoined(groupId, name ?? ''),
      );
      return isSaved
          ? CommunityJoinStatus.joined
          : CommunityJoinStatus.joinedListNotSaved;
    }

    return switch (result.status) {
      GroupSendStatus.signFailed => CommunityJoinStatus.notSigned,
      GroupSendStatus.refused => switch (result.refusal?.code) {
          GroupRefusalCode.closed => CommunityJoinStatus.badInvite,
          GroupRefusalCode.removed => CommunityJoinStatus.removed,
          GroupRefusalCode.authRequired => CommunityJoinStatus.signInNeeded,
          _ => CommunityJoinStatus.refused,
        },
      _ => CommunityJoinStatus.noAnswer,
    };
  }

  Future<CommunityLeaveStatus> leave(
    GroupId groupId, {
    bool isListedByRelay = false,
  }) async {
    final result = await sendWhileOpen(
      groupId,
      () => Nip29Builder.leaveRequest(groupId, tracker: relays.tracker),
    );

    if (result.status == GroupSendStatus.signFailed) {
      return CommunityLeaveStatus.notSigned;
    }
    if (result.refusal?.code == GroupRefusalCode.authRequired) {
      return CommunityLeaveStatus.signInNeeded;
    }
    if (result.status == GroupSendStatus.refused && isListedByRelay) {
      return CommunityLeaveStatus.refused;
    }
    if (!result.isAccepted && result.status != GroupSendStatus.refused) {
      return CommunityLeaveStatus.noAnswer;
    }

    return await removeFromList(groupId)
        ? CommunityLeaveStatus.left
        : CommunityLeaveStatus.leftListNotSaved;
  }

  Future<bool> addToList(GroupId groupId, {required String name}) =>
      _changeList((s) => s.withJoined(groupId, name));

  Future<String?> createInviteLink(GroupId groupId) async {
    final self = (await relays.documentOf(groupId.relay))?.self;
    if (self == null) {
      return null;
    }
    final code = generate64RandomHexChars().substring(0, 16);
    final result = await sendWhileOpen(
      groupId,
      () => Nip29Builder.createInvites(
        groupId,
        [code],
        tracker: relays.tracker,
      ),
    );
    return result.isAccepted
        ? GroupLink.build(groupId, self, inviteCode: code)
        : null;
  }

  Future<List<CommunityInvite>?> loadInvites(GroupId groupId) async {
    final result = await relays.query(groupId, [
      Filter(kinds: [EventKind.GROUP_CREATE_INVITE], limit: _invitesLimit),
    ]);
    if (!result.isComplete) {
      return null;
    }
    final events = [...result.events]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return [
      for (final event in events)
        for (final tag in event.tags)
          if (tag.length > 1 && tag[0] == 'code' && tag[1].isNotEmpty)
            CommunityInvite(code: tag[1], createdAt: event.createdAt),
    ];
  }

  Future<String?> inviteLinkOf(GroupId groupId, String code) async {
    final self = (await relays.documentOf(groupId.relay))?.self;
    return self == null
        ? null
        : GroupLink.build(groupId, self, inviteCode: code);
  }

  Future<GroupSendResult> deleteCommunity(GroupId groupId) async {
    final result = await sendWhileOpen(
      groupId,
      () => Nip29Builder.deleteGroup(groupId, tracker: relays.tracker),
    );
    if (result.isAccepted) {
      _previews.remove(groupId);
      known.forget(groupId);
      await removeFromList(groupId);
    }
    return result;
  }

  Future<bool> removeFromList(GroupId groupId) =>
      _changeList((s) => s.withLeft(groupId));

  Future<void> rememberAdmins(Map<GroupId, List<String>> found) async {
    final known = {
      for (final entry in found.entries)
        if (entry.value.isNotEmpty && isInList(entry.key))
          entry.key: entry.value,
    };
    if (known.isNotEmpty) {
      await updateSettings((s) => s.withAdmins(known));
    }
  }

  Future<GroupMove?> findMove(
    GroupId groupId, {
    bool isRelayDown = false,
    bool isGone = false,
  }) async {
    final pubkey = currentSigner?.getPublicKey();
    if (pubkey == null || !isInList(groupId)) {
      return null;
    }
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final isWorking = !isRelayDown && !isGone;
    if (isWorking &&
        now - settings.moveCheckOf(groupId) < _moveCheckAge.inSeconds) {
      return null;
    }

    final moves = await _moves.find(
      groupId: groupId,
      admins: settings.adminsOf(groupId),
      isRelayDown: !isWorking,
      followed: isRelayDown ? _followed() : const [],
      known: {...?groupsList?.groups.map((g) => g.groupId)},
      me: pubkey,
    );
    if (moves == null || currentSigner?.getPublicKey() != pubkey) {
      return null;
    }
    for (final move in moves) {
      if (!settings.isMoveIgnored(groupId, move.to)) {
        return move;
      }
    }
    if (isWorking) {
      await updateSettings((s) => s.withMoveCheck(groupId, now));
    }
    return null;
  }

  Future<void> ignoreMove(GroupMove move) =>
      updateSettings((s) => s.withMoveIgnored(move.from, move.to));

  Future<CommunitySwitchStatus> switchTo(GroupMove move) async {
    final preview = await previewOf(move.to);
    if (preview == null) {
      return CommunitySwitchStatus.notThere;
    }
    final name = preview.info.name.trim();
    final isSaved = await _changeList(
      (s) => s.withMoved(move.from, move.to, name.isEmpty ? move.name : name),
    );
    return isSaved
        ? CommunitySwitchStatus.switched
        : CommunitySwitchStatus.switchedNotSaved;
  }

  Future<bool> approveSignIn(GroupId groupId) async {
    await relays.open(groupId);
    final isSignedIn = await relays.signIn(groupId);
    unawaited(relays.close(groupId));
    return isSignedIn;
  }

  Future<GroupSendResult> sendWhileOpen(
    GroupId groupId,
    GroupEventTemplate Function() template,
  ) async {
    final wasOpen = relays.isOpened(groupId);
    if (!wasOpen) {
      await relays.open(groupId);
    }
    try {
      return await relays.send(template());
    } finally {
      if (!wasOpen) {
        unawaited(relays.close(groupId));
      }
    }
  }

  Future<GroupRelayDocument?> _loadDocument(String relay) async {
    final documents =
        _documents ??= localDatabaseRepository.getCommunityRelayDocuments();
    final saved = documents[relay];
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    if (saved != null && now - saved.loadedAt < _documentMaxAge.inSeconds) {
      return saved;
    }

    final loaded = await GroupRelayDocument.fetch(relay);
    if (loaded == null) {
      return saved;
    }

    documents[relay] = loaded;
    await localDatabaseRepository.setCommunityRelayDocuments(documents);
    return loaded;
  }

  Future<void> onSignerChanged() async {
    _groupsList = null;
    _groupsListOwner = null;
    _retryTimer?.cancel();
    _retries = 0;
    _listChanges.add(null);
    known.clear();
    await relays.reset();
  }

  void _setGroupsList(String pubkey, GroupsList? list) {
    if (list != null && currentSigner?.getPublicKey() == pubkey) {
      _groupsList = list;
      _groupsListOwner = pubkey;
      _listChanges.add(groupsList);
    }
  }

  Future<Event?> _cachedList(String pubkey) async {
    final events = await nc.db.loadEvents(
      f: Filter(
        kinds: [EventKind.GROUPS_LIST],
        authors: [pubkey],
        limit: 1,
      ),
    );

    return events.isEmpty ? null : events.first;
  }
}
