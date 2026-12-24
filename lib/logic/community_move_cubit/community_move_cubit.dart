import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/services/group_move_service.dart';

import '../../repositories/communities_repository.dart';
import '../../utils/utils.dart';
import '../community_room_cubit/community_room_cubit.dart';

part 'community_move_state.dart';

class CommunityMoveCubit extends Cubit<CommunityMoveState> {
  CommunityMoveCubit({
    required CommunityRoomCubit room,
    CommunitiesRepository? repository,
  })  : _room = room,
        _repository = repository ?? communitiesRepository,
        super(const CommunityMoveState()) {
    _rooms = _room.stream.listen(_onRoom);
    _list = _repository.listChanges.listen(_onList, onError: (_) {});
    _onRoom(_room.state);
  }

  final CommunityRoomCubit _room;
  final CommunitiesRepository _repository;

  late final StreamSubscription<CommunityRoomState> _rooms;
  late final StreamSubscription<GroupsList?> _list;

  (CommunityRoomStatus, bool)? _checked;
  int _generation = 0;

  void _onRoom(CommunityRoomState room) {
    if (isClosed || state.isSwitching) {
      return;
    }
    if (room.status == CommunityRoomStatus.loading) {
      _checked = null;
      return;
    }
    final current = (room.status, room.isRelayDown);
    if (_checked == current) {
      return;
    }
    _checked = current;
    unawaited(_check());
  }

  void _onList(GroupsList? list) {
    final move = state.move;
    if (isClosed || state.isSwitching || move == null) {
      return;
    }
    if (list == null || list.contains(move.to) || !list.contains(move.from)) {
      _generation++;
      emit(const CommunityMoveState());
    }
  }

  Future<void> _check() async {
    final generation = ++_generation;
    final room = _room.state;
    final move = await _repository.findMove(
      room.groupId,
      isRelayDown: room.isRelayDown,
      isGone: room.status == CommunityRoomStatus.notFound,
    );
    if (!isClosed && generation == _generation && !state.isSwitching) {
      emit(CommunityMoveState(move: move));
    }
  }

  Future<void> ignore() async {
    final move = state.move;
    if (move == null) {
      return;
    }
    await _repository.ignoreMove(move);
    if (!isClosed) {
      emit(const CommunityMoveState());
      await _check();
    }
  }

  Future<CommunitySwitchStatus?> switchTo(GroupMove move) async {
    if (state.isSwitching) {
      return null;
    }
    _generation++;
    emit(CommunityMoveState(move: move, isSwitching: true));
    final status = await _repository.switchTo(move);
    if (!isClosed) {
      emit(
        status == CommunitySwitchStatus.notThere
            ? CommunityMoveState(move: move)
            : const CommunityMoveState(),
      );
    }
    return status;
  }

  @override
  Future<void> close() {
    _generation++;
    unawaited(_rooms.cancel());
    unawaited(_list.cancel());
    return super.close();
  }
}
