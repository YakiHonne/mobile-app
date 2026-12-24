part of 'community_move_cubit.dart';

class CommunityMoveState extends Equatable {
  const CommunityMoveState({this.move, this.isSwitching = false});

  final GroupMove? move;
  final bool isSwitching;

  @override
  List<Object?> get props => [move, isSwitching];
}
