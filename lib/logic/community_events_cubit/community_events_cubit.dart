import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/services/group_relay_service.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../models/app_models/diverse_functions.dart';
import '../../models/community_models.dart';
import '../../models/community_posts.dart';
import '../../utils/utils.dart';
import '../community_room_cubit/community_timeline.dart';

part 'community_events_state.dart';

class CommunityEventsCubit extends Cubit<CommunityEventsState> {
  CommunityEventsCubit({
    required this.groupId,
    GroupRelayService? relays,
    Stream<Object?>? mutes,
    Stream<Object?>? signers,
    bool Function(String pubkey)? isMuted,
  })  : _relays = relays ?? communitiesRepository.relays,
        _isMuted = isMuted ?? isUserMuted,
        super(const CommunityEventsState()) {
    _mutes = (mutes ?? nostrRepository.mutesStream).listen(
      (_) => _emitEvents(),
    );
    _signers = (signers ?? nostrRepository.currentSignerStream).listen(
      (_) => unawaited(load()),
    );
    unawaited(load());
  }

  static const int maxEvents = 200;
  static const int _deletionsLimit = 100;

  final GroupId groupId;
  final GroupRelayService _relays;
  final bool Function(String pubkey) _isMuted;
  final CommunityTimeline _timeline = CommunityTimeline();

  late final StreamSubscription<Object?> _mutes;
  late final StreamSubscription<Object?> _signers;

  GroupSubscription? _subscription;
  Timer? _emitTimer;
  int _generation = 0;

  Future<void> load() async {
    final generation = ++_generation;
    _subscription?.cancel();
    _subscription = null;
    emit(state.copyWith(isLoading: true, hasFailed: false));

    final startedAt = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final result = await _relays.query(groupId, [
      Filter(kinds: communityCalendarKinds, limit: maxEvents),
      Filter(kinds: [EventKind.GROUP_DELETE_EVENT], limit: _deletionsLimit),
    ]);
    if (isClosed || generation != _generation) {
      return;
    }
    result.events.forEach(_timeline.add);
    _emitEvents();
    emit(
      state.copyWith(
        isLoading: false,
        hasFailed: !result.isComplete && _timeline.isEmpty,
      ),
    );
    _subscribe(generation, startedAt);

    final filters = CommunityTimeline.responseFilters(
      _timeline.messages().map((m) => m.event),
    );
    if (filters.isEmpty) {
      return;
    }
    final answers = await _relays.query(groupId, filters);
    if (!isClosed && generation == _generation) {
      answers.events.forEach(_timeline.add);
      _emitEvents();
    }
  }

  void _subscribe(int generation, int since) {
    _subscription = _relays.subscribe(
      groupId,
      [
        Filter(
          kinds: [...communityCalendarKinds, EventKind.CALENDAR_RSVP],
          since: since,
        ),
        Filter(kinds: [EventKind.GROUP_DELETE_EVENT], limit: _deletionsLimit),
      ],
      onEvent: (event) {
        if (!isClosed && generation == _generation && _timeline.add(event)) {
          _emitTimer ??= Timer(const Duration(milliseconds: 40), () {
            _emitTimer = null;
            _emitEvents();
          });
        }
      },
    );
  }

  void add(Event? event) {
    if (event != null && _timeline.add(event)) {
      _emitEvents();
    }
  }

  void _emitEvents() {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        events: _timeline.messages(
          hide: (e) =>
              _isMuted(e.pubkey) || communityEventStart(e) == null,
        ),
      ),
    );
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
