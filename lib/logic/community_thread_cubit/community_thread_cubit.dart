import 'dart:async';
import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/services/group_relay_service.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../common/notifications/notification_topics.dart';
import '../../models/app_models/diverse_functions.dart';
import '../../models/community_models.dart';
import '../../utils/utils.dart';
import '../community_room_cubit/community_timeline.dart';

part 'community_thread_state.dart';

class CommunityThreadCubit extends Cubit<CommunityThreadState> {
  CommunityThreadCubit({
    required this.groupId,
    required this.thread,
    GroupRelayService? relays,
    Stream<Object?>? mutes,
    Stream<Object?>? signers,
    bool Function(String pubkey)? isMuted,
    String? Function()? me,
  })  : _relays = relays ?? communitiesRepository.relays,
        _isMuted = isMuted ?? isUserMuted,
        _me = me ?? (() => currentSigner?.getPublicKey()),
        super(CommunityThreadState(thread: CommunityMessage(event: thread))) {
    _timeline.add(thread);
    _mutes = (mutes ?? nostrRepository.mutesStream).listen(
      (_) => _emitThread(),
    );
    _signers = (signers ?? nostrRepository.currentSignerStream).listen(
      (_) => unawaited(load()),
    );
    unawaited(load());
  }

  static const int pageSize = 100;
  static const int _maxPages = 10;
  static const int _deletionsLimit = 100;
  static const int _clockSlack = 60;

  final GroupId groupId;
  final Event thread;
  final GroupRelayService _relays;
  final bool Function(String pubkey) _isMuted;
  final String? Function() _me;
  final CommunityTimeline _timeline = CommunityTimeline();
  final Set<String> _reacting = {};

  late final StreamSubscription<Object?> _mutes;
  late final StreamSubscription<Object?> _signers;

  GroupSubscription? _subscription;
  Timer? _emitTimer;
  int _generation = 0;

  Future<void> load() async {
    final generation = ++_generation;
    final startedAt = currentUnixTimestampSeconds();
    _subscription?.cancel();
    _subscription = null;
    emit(state.copyWith(isLoading: true, hasFailed: false));

    int? until;
    for (var page = 0; page < _maxPages; page++) {
      final result = await _relays.query(groupId, [
        Filter(
          kinds: [EventKind.COMMENT],
          capitalE: [thread.id],
          until: until,
          limit: pageSize,
        ),
        if (page == 0)
          Filter(
            kinds: [EventKind.GROUP_DELETE_EVENT],
            limit: _deletionsLimit,
          ),
      ]);
      if (_isStale(generation)) {
        return;
      }

      result.events.forEach(_timeline.add);
      final replies =
          result.events.where((e) => e.kind == EventKind.COMMENT).toList();
      if (page == 0) {
        emit(state.copyWith(isLoading: false, hasFailed: !result.isComplete));
        _subscribe(generation, startedAt, replies);
      } else if (!result.isComplete) {
        emit(state.copyWith(hasFailed: true));
      }
      _emitThread();

      await _loadReactions([
        if (page == 0) thread.id,
        for (final reply in replies) reply.id,
      ]);
      if (_isStale(generation) ||
          !result.isComplete ||
          replies.length < pageSize) {
        return;
      }

      final oldest = replies.map((e) => e.createdAt).reduce(math.min);
      if (oldest == until) {
        return;
      }
      until = oldest;
    }
  }

  bool _isStale(int generation) => isClosed || generation != _generation;

  void _subscribe(int generation, int startedAt, List<Event> replies) {
    final newest = replies.isEmpty
        ? null
        : replies.map((e) => e.createdAt).reduce(math.max);
    _subscription = _relays.subscribe(
      groupId,
      [
        Filter(
          kinds: [EventKind.COMMENT],
          capitalE: [thread.id],
          since: newest,
          limit: newest == null ? pageSize : null,
        ),
        Filter(
          kinds: [EventKind.REACTION],
          since: startedAt - _clockSlack,
        ),
        Filter(kinds: [EventKind.GROUP_DELETE_EVENT], limit: _deletionsLimit),
      ],
      onEvent: (event) {
        if (!_isStale(generation) && _timeline.add(event)) {
          _emitTimer ??= Timer(const Duration(milliseconds: 40), () {
            _emitTimer = null;
            _emitThread();
          });
        }
      },
    );
  }

  Future<void> _loadReactions(List<String> ids) async {
    if (ids.isEmpty) {
      return;
    }
    final result = await _relays.query(groupId, [
      Filter(kinds: [EventKind.REACTION], e: ids),
    ]);
    if (!isClosed) {
      result.events.forEach(_timeline.add);
      _emitThread();
    }
  }

  void _emitThread() {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        thread: _timeline.messageOf(thread),
        replies: _timeline
            .messages(hide: (e) => _isMuted(e.pubkey))
            .where((m) => m.event.kind == EventKind.COMMENT)
            .toList()
            .reversed
            .toList(),
        isDeleted: _timeline.isDeleted(thread.id),
      ),
    );
  }

  Future<GroupSendResult> reply(
    String text, {
    List<List<String>> extraTags = const [],
  }) async {
    final content = text.trim();
    final result = _show(
      await _relays.publish(
        groupId,
        kind: EventKind.COMMENT,
        content: content,
        tags: [
          ...CommunityTimeline.threadReplyTags(groupId, thread, content),
          ...extraTags,
        ],
      ),
    );
    if (result.isAccepted) {
      NotificationTopics.askLater();
    }
    return result;
  }

  Future<GroupSendResult?> react(
    Event target,
    String emoji, {
    String? emojiCode,
    String? emojiUrl,
  }) async {
    final mine = _me();
    final shown = CommunityTimeline.emojiOf(emoji);
    final key = '${target.id} $shown';
    final already = _timeline
        .reactionsOf(target.id)
        .any((r) => r.emoji == shown && r.pubkeys.contains(mine));
    if (already || !_reacting.add(key)) {
      return null;
    }

    try {
      return _show(
        await _relays.publish(
          groupId,
          kind: EventKind.REACTION,
          content: emoji,
          tags: CommunityTimeline.reactionTags(
            groupId,
            target,
            emojiCode: emojiCode,
            emojiUrl: emojiUrl,
          ),
        ),
      );
    } finally {
      _reacting.remove(key);
    }
  }

  GroupSendResult _show(GroupSendResult result) {
    if (result.isAccepted && !isClosed) {
      _timeline.add(result.event!);
      _emitThread();
    }
    return result;
  }

  Future<GroupSendResult> delete(Event event) async {
    final result = await _relays.send(
      Nip29Builder.deleteEvents(groupId, [event.id], tracker: _relays.tracker),
    );
    if (result.isAccepted) {
      _relays.tracker.remove(groupId, event.id);
      if (!isClosed) {
        _timeline.delete([event.id]);
        _emitThread();
      }
    }
    return result;
  }

  @override
  Future<void> close() {
    _generation++;
    _emitTimer?.cancel();
    _subscription?.cancel();
    unawaited(_mutes.cancel());
    unawaited(_signers.cancel());
    return super.close();
  }
}
