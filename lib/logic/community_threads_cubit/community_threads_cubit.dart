import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/services/group_relay_service.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../models/app_models/diverse_functions.dart';
import '../../models/community_models.dart';
import '../../utils/utils.dart';
import '../community_room_cubit/community_timeline.dart';

part 'community_threads_state.dart';

class CommunityThreadsCubit extends Cubit<CommunityThreadsState> {
  CommunityThreadsCubit({
    required this.groupId,
    GroupRelayService? relays,
    Stream<Object?>? mutes,
    Stream<Object?>? signers,
    bool Function(String pubkey)? isMuted,
  })  : _relays = relays ?? communitiesRepository.relays,
        _isMuted = isMuted ?? isUserMuted,
        super(const CommunityThreadsState()) {
    _mutes = (mutes ?? nostrRepository.mutesStream).listen(
      (_) => _emitThreads(),
    );
    _signers = (signers ?? nostrRepository.currentSignerStream).listen(
      (_) => unawaited(load()),
    );
    unawaited(load());
  }

  static const int pageSize = 50;
  static const int maxCounts = 4;
  static const int _deletionsLimit = 100;

  final GroupId groupId;
  final GroupRelayService _relays;
  final bool Function(String pubkey) _isMuted;
  final CommunityTimeline _timeline = CommunityTimeline();
  final Set<String> _asked = {};
  final List<String> _countQueue = [];

  late final StreamSubscription<Object?> _mutes;
  late final StreamSubscription<Object?> _signers;

  GroupSubscription? _subscription;
  Timer? _emitTimer;
  int _generation = 0;
  int _activeCounts = 0;

  static List<List<String>> threadTags(String title, String text) => [
        ['title', title],
        ...CommunityTimeline.mentionTags(text),
      ];

  Future<void> load() async {
    final generation = ++_generation;
    _subscription?.cancel();
    _subscription = null;
    emit(
      state.copyWith(
        isLoading: true,
        hasFailed: false,
        isLoadingOlder: false,
        hasOlderFailed: false,
      ),
    );

    final result = await _relays.query(groupId, [
      Filter(kinds: [EventKind.THREAD], limit: pageSize),
      Filter(kinds: [EventKind.GROUP_DELETE_EVENT], limit: _deletionsLimit),
    ]);
    if (isClosed || generation != _generation) {
      return;
    }

    final hadThreads = !_timeline.isEmpty;
    result.events.forEach(_timeline.add);
    final loaded =
        result.events.where((e) => e.kind == EventKind.THREAD).length;
    emit(
      state.copyWith(
        isLoading: false,
        hasFailed: !result.isComplete && _timeline.isEmpty,
        hasOlder: hadThreads
            ? state.hasOlder || loaded >= pageSize
            : loaded >= pageSize || (!result.isComplete && loaded > 0),
      ),
    );
    _emitThreads();
    _subscribe(generation);

    final asked = _asked.toList();
    _asked.clear();
    asked.forEach(requestCount);
  }

  void _subscribe(int generation) {
    final since = _timeline.newest?.createdAt;
    _subscription = _relays.subscribe(
      groupId,
      [
        Filter(
          kinds: [EventKind.THREAD],
          since: since,
          limit: since == null ? pageSize : null,
        ),
        Filter(kinds: [EventKind.GROUP_DELETE_EVENT], limit: _deletionsLimit),
      ],
      onEvent: (event) {
        if (!isClosed && generation == _generation && _timeline.add(event)) {
          _emitTimer ??= Timer(const Duration(milliseconds: 40), () {
            _emitTimer = null;
            _emitThreads();
          });
        }
      },
    );
  }

  Future<void> loadOlder() async {
    final oldest = _timeline.oldest;
    if (state.isLoading ||
        state.isLoadingOlder ||
        !state.hasOlder ||
        oldest == null) {
      return;
    }

    final generation = _generation;
    emit(state.copyWith(isLoadingOlder: true, hasOlderFailed: false));
    final result = await _relays.query(groupId, [
      Filter(kinds: [EventKind.THREAD], until: oldest, limit: pageSize),
    ]);
    if (isClosed || generation != _generation) {
      return;
    }

    final added = result.events.where(_timeline.add).length;
    emit(
      state.copyWith(
        isLoadingOlder: false,
        hasOlderFailed: !result.isComplete,
        hasOlder: result.isComplete
            ? added > 0 && result.events.length >= pageSize
            : state.hasOlder,
      ),
    );
    _emitThreads();
  }

  void _emitThreads() {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        threads: _timeline.messages(hide: (e) => _isMuted(e.pubkey)),
        oldest: _timeline.oldest,
      ),
    );
  }

  Future<GroupSendResult> post({
    required String title,
    required String text,
  }) async {
    final content = text.trim();
    final result = await _relays.publish(
      groupId,
      kind: EventKind.THREAD,
      content: content,
      tags: threadTags(title.trim(), content),
    );
    if (result.isAccepted && !isClosed) {
      _timeline.add(result.event!);
      _emitThreads();
    }
    return result;
  }

  void removeThread(String id) {
    if (_timeline.delete([id])) {
      _emitThreads();
    }
  }

  void requestCount(String id) {
    if (_asked.add(id)) {
      _countQueue.add(id);
      _runCounts();
    }
  }

  void refreshCount(String id) {
    _asked.remove(id);
    _countQueue.remove(id);
    requestCount(id);
  }

  void _runCounts() {
    while (_activeCounts < maxCounts && _countQueue.isNotEmpty) {
      _activeCounts++;
      unawaited(_loadCount(_countQueue.removeAt(0)));
    }
  }

  Future<void> _loadCount(String id) async {
    try {
      final count = await _relays.count(groupId, [
        Filter(kinds: [EventKind.COMMENT], capitalE: [id]),
      ]);
      if (count != null && !isClosed) {
        emit(state.copyWith(replyCounts: {...state.replyCounts, id: count}));
      }
    } catch (e) {
      lg.e('counting thread replies failed: $e');
    } finally {
      _activeCounts--;
      if (!isClosed) {
        _runCounts();
      }
    }
  }

  @override
  Future<void> close() {
    _generation++;
    _emitTimer?.cancel();
    _subscription?.cancel();
    _countQueue.clear();
    unawaited(_mutes.cancel());
    unawaited(_signers.cancel());
    return super.close();
  }
}
