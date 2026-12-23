part of 'communities_cubit.dart';

class CommunitiesState extends Equatable {
  const CommunitiesState({
    this.communities = const [],
    this.isLoading = true,
    this.isListLoaded = false,
  });

  final List<CommunityEntry> communities;
  final bool isLoading;
  final bool isListLoaded;

  bool get hasUnread => communities.any((c) => c.isUnread);

  CommunitiesState copyWith({
    List<CommunityEntry>? communities,
    bool? isLoading,
    bool? isListLoaded,
  }) =>
      CommunitiesState(
        communities: communities ?? this.communities,
        isLoading: isLoading ?? this.isLoading,
        isListLoaded: isListLoaded ?? this.isListLoaded,
      );

  @override
  List<Object?> get props => [communities, isLoading, isListLoaded];
}
