import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/nostr_core.dart';
import 'package:nostr_core_enhanced/services/group_relay_service.dart';
import 'package:nostr_core_enhanced/services/groups_list_service.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../utils/utils.dart';
import 'nostr_functions_repository.dart';

class CommunitiesRepository {
  CommunitiesRepository() {
    _autoSignInRelays = localDatabaseRepository.getCommunityAutoSignIn();
  }

  late Map<String, List<String>> _autoSignInRelays;
  GroupsList? _groupsList;
  String? _groupsListOwner;

  late final GroupRelayService relays = GroupRelayService(
    createCore: () => NostrCore(db: nc.db, loadRemoteCache: false),
    signer: () => currentSigner,
    autoSignIn: isAutoSignIn,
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

  GroupsList? get groupsList =>
      _groupsListOwner == currentSigner?.getPublicKey() ? _groupsList : null;

  Future<GroupsList?> loadGroupsList() async {
    final pubkey = currentSigner?.getPublicKey();
    if (pubkey == null) {
      return null;
    }

    try {
      final list =
          await _lists.load(pubkey) ?? await _lists.loadCached(pubkey);
      _setGroupsList(pubkey, list);
    } catch (e) {
      lg.e('loading communities list failed: $e');
    }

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

  bool isAutoSignIn(String relay) =>
      _autoSignInRelays[currentSigner?.getPublicKey()]
          ?.contains(GroupId.normalizeRelay(relay)) ??
      false;

  Future<void> setAutoSignIn(String relay, {required bool enabled}) async {
    final pubkey = currentSigner?.getPublicKey();
    if (pubkey == null) {
      return;
    }

    final updated = {...?_autoSignInRelays[pubkey]};
    final normalized = GroupId.normalizeRelay(relay);
    if (enabled) {
      updated.add(normalized);
    } else {
      updated.remove(normalized);
    }

    _autoSignInRelays = {..._autoSignInRelays, pubkey: updated.toList()};
    await localDatabaseRepository.setCommunityAutoSignIn(_autoSignInRelays);
  }

  Future<void> onSignerChanged() async {
    _groupsList = null;
    _groupsListOwner = null;
    await relays.reset();
  }

  void _setGroupsList(String pubkey, GroupsList? list) {
    if (list != null && currentSigner?.getPublicKey() == pubkey) {
      _groupsList = list;
      _groupsListOwner = pubkey;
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
