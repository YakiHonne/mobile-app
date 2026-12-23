import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/services/group_relay_service.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../models/app_models/diverse_functions.dart';
import '../../models/community_models.dart';
import '../../repositories/communities_repository.dart';
import '../../utils/utils.dart';
import '../communities_cubit/communities_cubit.dart';
import 'community_timeline.dart';

part 'community_room_state.dart';

class CommunityRoomCubit extends Cubit<CommunityRoomState> {
  CommunityRoomCubit({
    required GroupId groupId,
    CommunitiesRepository? repository,
    CommunitiesCubit? communities,
  })  : _repository = repository ?? communitiesRepository,
        _communities = communities ?? communitiesCubit,
        super(
          _initialState(
            groupId,
            repository ?? communitiesRepository,
            communities ?? communitiesCubit,
          ),
        ) {
    _openRooms[groupId] = (_openRooms[groupId] ?? 0) + 1;
    _changes = _relays.changes.listen(_onRelayChanged);
    _mutes = nostrRepository.mutesStream.listen((_) => _emitMessages());
    _signer = nostrRepository.currentSignerStream.listen((_) => unawaited(open()));
    unawaited(open());
  }

  static const int pageSize = 50;
  static const int _deletionsLimit = 100;
  static final Map<GroupId, int> _openRooms = {};

  final CommunitiesRepository _repository;
  final CommunitiesCubit _communities;
  final CommunityTimeline _timeline = CommunityTimeline();
  final List<GroupSubscription> _subscriptions = [];

  late final StreamSubscription<String> _changes;
  late final StreamSubscription<Object?> _mutes;
  late final StreamSubscription<Object?> _signer;

  int _generation = 0;
  int _nextLocalId = 0;
  int _pinsRequest = 0;
  bool _messagesStarted = false;
  bool _isOpening = false;

  GroupId get groupId => state.groupId;

  GroupRelayService get _relays => _repository.relays;

  String? get _me => currentSigner?.getPublicKey();

  static CommunityRoomState _initialState(
    GroupId groupId,
    CommunitiesRepository repository,
    CommunitiesCubit communities,
  ) {
    final entry = communities.entryOf(groupId);
    return CommunityRoomState(
      groupId: groupId,
      savedName: entry?.savedName ?? '',
      info: entry?.info,
      lastReadAtOpen: repository.isInList(groupId)
          ? repository.settings.lastReadOf(groupId)
          : null,
      isMuted: repository.settings.isMuted(groupId),
    );
  }

  Future<void> open() async {
    final generation = ++_generation;
    _isOpening = true;
    _messagesStarted = false;
    _cancelSubscriptions();
    if (state.status != CommunityRoomStatus.ready) {
      emit(state.copyWith(status: CommunityRoomStatus.loading));
    }

    await _relays.open(groupId);
    final result = await _relays.query(groupId, [
      Filter(kinds: communityInfoKinds),
    ]);
    if (isClosed || generation != _generation) {
      return;
    }
    _isOpening = false;

    result.events.forEach(_applyInfo);
    if (state.info?.event == null) {
      final isGone = result.isComplete || result.isLocked;
      emit(
        state.copyWith(
          status: isGone
              ? CommunityRoomStatus.notFound
              : CommunityRoomStatus.unreachable,
          isLoadingMessages: false,
        ),
      );
      return;
    }

    _subscriptions.add(
      _relays.subscribe(
        groupId,
        [Filter(kinds: communityInfoKinds)],
        onEvent: (event) {
          if (!isClosed && generation == _generation && _applyInfo(event)) {
            _refreshAccess();
          }
        },
      ),
    );
    _refreshAccess();
  }

  bool _applyInfo(Event event) {
    final relay = groupId.relay;
    switch (event.kind) {
      case EventKind.GROUP_METADATA:
        final info = GroupInfo.fromEvent(event, relay);
        if (info == null || info.createdAt < (state.info?.createdAt ?? 0)) {
          return false;
        }
        emit(state.copyWith(info: info));
      case EventKind.GROUP_ADMINS:
        final admins = GroupAdmins.fromEvent(event, relay);
        if (admins == null ||
            admins.createdAt < (state.admins?.createdAt ?? 0)) {
          return false;
        }
        emit(state.copyWith(admins: admins));
      case EventKind.GROUP_MEMBERS:
        final members = GroupMembers.fromEvent(event, relay);
        if (members == null ||
            members.createdAt < (state.members?.createdAt ?? 0)) {
          return false;
        }
        emit(state.copyWith(members: members));
      case EventKind.GROUP_PINS:
        final pins = GroupPins.fromEvent(event, relay);
        if (pins == null || pins.createdAt < _pinsCreatedAt) {
          return false;
        }
        _pinsCreatedAt = pins.createdAt;
        emit(state.copyWith(pins: pins.pins));
        unawaited(_loadPinned());
      default:
        return false;
    }
    return true;
  }

  int _pinsCreatedAt = 0;

  void _refreshAccess() {
    final membership = communityMembershipOf(
      pubkey: _me,
      info: state.info,
      admins: state.admins,
      members: state.members,
      isInList: _repository.isInList(groupId),
    );
    final isPrivate = state.info?.isPrivate ?? false;
    final canRead = !isPrivate || membership == CommunityMembership.member;

    emit(
      state.copyWith(
        membership: membership,
        status: canRead ? CommunityRoomStatus.ready : CommunityRoomStatus.locked,
        askToSignIn: isPrivate && _repository.shouldAskToSignIn(groupId.relay),
        isLoadingMessages: canRead && (!_messagesStarted || state.isLoadingMessages),
      ),
    );

    if (canRead && !_messagesStarted) {
      _messagesStarted = true;
      unawaited(_loadMessages(_generation));
      unawaited(_loadPinned());
    }
  }

  Future<void> _loadMessages(int generation) async {
    final result = await _relays.query(groupId, [
      Filter(kinds: communityMessageKinds, limit: pageSize),
      Filter(kinds: [EventKind.GROUP_DELETE_EVENT], limit: _deletionsLimit),
    ]);
    if (isClosed || generation != _generation) {
      return;
    }

    if (result.isLocked) {
      _messagesStarted = false;
      emit(
        state.copyWith(
          status: CommunityRoomStatus.locked,
          askToSignIn: _repository.shouldAskToSignIn(groupId.relay),
          isLoadingMessages: false,
        ),
      );
      return;
    }

    result.events.forEach(_timeline.add);
    final loaded = result.events
        .where((e) => communityMessageKinds.contains(e.kind))
        .length;
    emit(
      state.copyWith(
        isLoadingMessages: false,
        hasOlder: loaded >= pageSize || !result.isComplete,
      ),
    );
    _emitMessages();

    final since = _timeline.newest?.createdAt;
    _subscriptions
      ..add(
        _relays.subscribe(
          groupId,
          [
            Filter(
              kinds: communityMessageKinds,
              since: since,
              limit: since == null ? pageSize : null,
            ),
            Filter(
              kinds: [EventKind.GROUP_DELETE_EVENT],
              limit: _deletionsLimit,
            ),
          ],
          onEvent: (event) => _onLive(generation, event),
        ),
      )
      ..add(
        _relays.subscribe(
          groupId,
          [
            Filter(
              kinds: communityResponseKinds,
              since: _timeline.oldest ?? _now(),
            ),
          ],
          onEvent: (event) => _onLive(generation, event),
        ),
      );
  }

  void _onLive(int generation, Event event) {
    if (!isClosed && generation == _generation && _timeline.add(event)) {
      _scheduleEmit();
    }
  }

  Timer? _emitTimer;

  void _scheduleEmit() {
    _emitTimer ??= Timer(const Duration(milliseconds: 40), () {
      _emitTimer = null;
      _emitMessages();
    });
  }

  void _emitMessages() {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        messages: _timeline.messages(hide: (e) => isUserMuted(e.pubkey)),
      ),
    );
    if (state.canRead) {
      _communities.markRead(groupId, _timeline.newest);
    }
  }

  Future<void> loadOlder() async {
    final oldest = _timeline.oldest;
    if (state.isLoadingOlder ||
        state.isLoadingMessages ||
        !state.hasOlder ||
        oldest == null) {
      return;
    }

    final generation = _generation;
    emit(state.copyWith(isLoadingOlder: true));
    final result = await _relays.query(groupId, [
      Filter(kinds: communityMessageKinds, until: oldest, limit: pageSize),
    ]);
    if (isClosed) {
      return;
    }
    if (generation != _generation) {
      emit(state.copyWith(isLoadingOlder: false));
      return;
    }

    final added = result.events.where(_timeline.add).length;
    emit(
      state.copyWith(
        isLoadingOlder: false,
        hasOlder: result.isComplete
            ? added > 0 && result.events.length >= pageSize
            : state.hasOlder,
      ),
    );
    _emitMessages();

    if (added > 0) {
      final responses = await _relays.query(groupId, [
        Filter(
          kinds: communityResponseKinds,
          since: _timeline.oldest,
          until: oldest,
        ),
      ]);
      responses.events.forEach(_timeline.add);
      _emitMessages();
    }
  }

  Future<CommunityMessage?> loadMessage(String id) async {
    final known = _timeline[id];
    if (known != null) {
      return _timeline.messageOf(known);
    }
    if (_timeline.isDeleted(id)) {
      return null;
    }
    final cached = _parents[id];
    if (cached != null) {
      return cached;
    }
    final result = await _relays.query(groupId, [
      Filter(ids: [id]),
    ]);
    final event = result.events.firstOrNull;
    return event == null
        ? null
        : _parents[id] = _timeline.messageOf(event);
  }

  final Map<String, CommunityMessage> _parents = {};

  Future<void> send(
    String text, {
    CommunityMessage? parent,
    List<List<String>> extraTags = const [],
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return;
    }
    await _sendPending(
      CommunityPendingMessage(
        localId: _nextLocalId++,
        text: trimmed,
        status: CommunityPendingStatus.sending,
        parent: parent,
        extraTags: extraTags,
      ),
    );
  }

  Future<void> retry(CommunityPendingMessage message) =>
      _sendPending(message.withStatus(CommunityPendingStatus.sending));

  void discard(CommunityPendingMessage message) => emit(
        state.copyWith(
          pending: state.pending
              .where((p) => p.localId != message.localId)
              .toList(),
        ),
      );

  Future<void> _sendPending(CommunityPendingMessage message) async {
    _setPending(message);
    final parent = message.parent?.event;
    final reply = parent == null
        ? null
        : CommunityTimeline.reply(
            groupId: groupId,
            parent: parent,
            text: message.text,
          );
    final result = await _relays.publish(
      groupId,
      kind: EventKind.CHAT_MESSAGE,
      content: reply?.content ?? message.text,
      tags: [
        ...reply?.tags ?? CommunityTimeline.mentionTags(message.text),
        ...message.extraTags,
      ],
    );
    if (isClosed) {
      return;
    }
    if (result.isAccepted) {
      _timeline.add(result.event!);
      discard(message);
      _emitMessages();
    } else {
      _setPending(
        message.withStatus(CommunityPendingStatus.failed, result.message),
      );
      _askToSignInAfter(result);
    }
  }

  void _setPending(CommunityPendingMessage message) {
    final exists = state.pending.any((p) => p.localId == message.localId);
    emit(
      state.copyWith(
        pending: exists
            ? [
                for (final p in state.pending)
                  p.localId == message.localId ? message : p,
              ]
            : [...state.pending, message],
      ),
    );
  }

  void _askToSignInAfter(GroupSendResult result) {
    if (result.refusal?.code == GroupRefusalCode.authRequired &&
        _repository.shouldAskToSignIn(groupId.relay)) {
      emit(state.copyWith(askToSignIn: true));
    }
  }

  Future<bool> react(
    Event target,
    String emoji, {
    String? emojiCode,
    String? emojiUrl,
  }) async {
    final mine = _me;
    final shown = CommunityTimeline.emojiOf(emoji);
    final already = _timeline
        .reactionsOf(target.id)
        .any((r) => r.emoji == shown && r.pubkeys.contains(mine));
    if (already) {
      return true;
    }
    return _publishAndShow(
      kind: EventKind.REACTION,
      content: emoji,
      tags: CommunityTimeline.reactionTags(
        groupId,
        target,
        emojiCode: emojiCode,
        emojiUrl: emojiUrl,
      ),
    );
  }

  Future<bool> _publishAndShow({
    required int kind,
    required String content,
    required List<List<String>> tags,
  }) async {
    final result = await _relays.publish(
      groupId,
      kind: kind,
      content: content,
      tags: tags,
    );
    if (isClosed) {
      return result.isAccepted;
    }
    if (result.isAccepted) {
      _timeline.add(result.event!);
      _emitMessages();
    } else {
      _askToSignInAfter(result);
    }
    return result.isAccepted;
  }

  Future<bool> deleteMessage(Event event) async {
    final result = await _relays.send(
      Nip29Builder.deleteEvents(groupId, [event.id], tracker: _relays.tracker),
    );
    if (result.isAccepted && !isClosed) {
      _relays.tracker.remove(groupId, event.id);
      _timeline.delete([event.id]);
      _emitMessages();
    }
    return result.isAccepted;
  }

  Future<bool> setPinned(Event event, {required bool isPinned}) async {
    final latest = await _relays.query(groupId, [
      Filter(kinds: [EventKind.GROUP_PINS]),
    ]);
    if (isClosed || !latest.isComplete) {
      return false;
    }
    latest.events.forEach(_applyInfo);

    final pin = CommunityRoomState.pinOf(event);
    final pins = [...state.pins.where((p) => p != pin), if (isPinned) pin];
    final result = await _relays.send(
      Nip29Builder.updatePins(groupId, pins, tracker: _relays.tracker),
    );
    if (result.isAccepted && !isClosed) {
      emit(state.copyWith(pins: pins));
      await _loadPinned();
    }
    return result.isAccepted;
  }

  Future<void> _loadPinned() async {
    if (!state.canRead) {
      return;
    }
    final request = ++_pinsRequest;
    final missing = <GroupPin>[];
    final found = <GroupPin, Event>{};
    for (final pin in state.pins) {
      final known = state.pinnedEvents[pin] ??
          (pin.isEvent ? _timeline[pin.value] : null);
      if (known == null) {
        missing.add(pin);
      } else {
        found[pin] = known;
      }
    }

    if (missing.isNotEmpty) {
      final ids = missing.where((p) => p.isEvent).map((p) => p.value).toList();
      final result = await _relays.query(groupId, [
        if (ids.isNotEmpty) Filter(ids: ids),
        for (final pin in missing.where((p) => p.isAddress))
          if (_addressFilter(pin.value) case final filter?) filter,
      ]);
      for (final event in result.events) {
        found[CommunityRoomState.pinOf(event)] = event;
      }
    }
    if (!isClosed && request == _pinsRequest) {
      emit(state.copyWith(pinnedEvents: found));
    }
  }

  static Filter? _addressFilter(String address) {
    final parts = address.split(':');
    final kind = int.tryParse(parts.first);
    return kind == null || parts.length < 3
        ? null
        : Filter(
            kinds: [kind],
            authors: [parts[1]],
            d: [parts.sublist(2).join(':')],
            limit: 1,
          );
  }

  Future<CommunityJoinStatus> join({String? code}) async {
    if (state.isJoining) {
      return CommunityJoinStatus.noAnswer;
    }
    emit(state.copyWith(isJoining: true));
    final status = await _repository.join(
      groupId,
      code: code,
      name: state.info?.name,
    );
    if (isClosed) {
      return status;
    }
    if (status == CommunityJoinStatus.joined ||
        status == CommunityJoinStatus.joinedListNotSaved) {
      await _waitUntilListed();
    }
    if (!isClosed) {
      emit(
        state.copyWith(
          isJoining: false,
          askToSignIn: status == CommunityJoinStatus.signInNeeded &&
              _repository.shouldAskToSignIn(groupId.relay),
        ),
      );
    }
    return status;
  }

  Future<void> _waitUntilListed() async {
    for (var attempt = 0; attempt < 3 && !isClosed; attempt++) {
      await open();
      if (isClosed || state.isMember) {
        return;
      }
      await Future<void>.delayed(const Duration(seconds: 1));
    }
  }

  Future<CommunityLeaveStatus> leave() async {
    final status = await _repository.leave(
      groupId,
      isListedByRelay: state.isListed(_me),
    );
    if (!isClosed &&
        (status == CommunityLeaveStatus.left ||
            status == CommunityLeaveStatus.leftListNotSaved)) {
      _refreshAccess();
    }
    return status;
  }

  Future<bool> signIn() async {
    emit(state.copyWith(askToSignIn: false));
    return _relays.signIn(groupId);
  }

  void declineSignIn() {
    _repository.declineSignIn(groupId.relay);
    emit(state.copyWith(askToSignIn: false));
  }

  Future<void> setMuted({required bool isMuted}) async {
    await _repository.updateSettings(
      (s) => s.withMuted(groupId, isMuted: isMuted),
    );
    if (!isClosed) {
      emit(state.copyWith(isMuted: isMuted));
    }
  }

  void _onRelayChanged(String relay) {
    if (isClosed || _isOpening || relay != groupId.relay) {
      return;
    }
    final relayState = _relays.stateOf(relay);
    final isLockedOut = state.status == CommunityRoomStatus.locked;
    final isLost = state.status == CommunityRoomStatus.unreachable;
    if ((relayState.auth == GroupAuthStatus.signedIn && (isLockedOut || isLost)) ||
        (relayState.isOnline && isLost)) {
      unawaited(open());
    }
  }

  static int _now() => DateTime.now().millisecondsSinceEpoch ~/ 1000;

  void _cancelSubscriptions() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _subscriptions.clear();
  }

  @override
  Future<void> close() {
    _generation++;
    _emitTimer?.cancel();
    _cancelSubscriptions();
    unawaited(_changes.cancel());
    unawaited(_mutes.cancel());
    unawaited(_signer.cancel());
    final left = (_openRooms[groupId] ?? 1) - 1;
    if (left > 0) {
      _openRooms[groupId] = left;
    } else {
      _openRooms.remove(groupId);
      unawaited(_relays.close(groupId));
    }
    return super.close();
  }
}
