part of 'discover_communities_cubit.dart';

class DiscoverCommunitiesState extends Equatable {
  const DiscoverCommunitiesState({
    this.followed = const [],
    this.newest = const [],
    this.isLoading = true,
  });

  final List<DiscoverCommunity> followed;
  final List<DiscoverCommunity> newest;
  final bool isLoading;

  bool get isEmpty => followed.isEmpty && newest.isEmpty;

  DiscoverCommunitiesState copyWith({
    List<DiscoverCommunity>? followed,
    List<DiscoverCommunity>? newest,
    bool? isLoading,
  }) =>
      DiscoverCommunitiesState(
        followed: followed ?? this.followed,
        newest: newest ?? this.newest,
        isLoading: isLoading ?? this.isLoading,
      );

  @override
  List<Object?> get props => [followed, newest, isLoading];
}
