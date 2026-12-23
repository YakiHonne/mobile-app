part of 'community_threads_cubit.dart';

class CommunityThreadsState extends Equatable {
  const CommunityThreadsState({
    this.threads = const [],
    this.replyCounts = const {},
    this.oldest,
    this.isLoading = true,
    this.hasFailed = false,
    this.isLoadingOlder = false,
    this.hasOlder = false,
    this.hasOlderFailed = false,
  });

  final List<CommunityMessage> threads;
  final Map<String, int> replyCounts;
  final int? oldest;
  final bool isLoading;
  final bool hasFailed;
  final bool isLoadingOlder;
  final bool hasOlder;
  final bool hasOlderFailed;

  CommunityThreadsState copyWith({
    List<CommunityMessage>? threads,
    Map<String, int>? replyCounts,
    int? oldest,
    bool? isLoading,
    bool? hasFailed,
    bool? isLoadingOlder,
    bool? hasOlder,
    bool? hasOlderFailed,
  }) =>
      CommunityThreadsState(
        threads: threads ?? this.threads,
        replyCounts: replyCounts ?? this.replyCounts,
        oldest: oldest ?? this.oldest,
        isLoading: isLoading ?? this.isLoading,
        hasFailed: hasFailed ?? this.hasFailed,
        isLoadingOlder: isLoadingOlder ?? this.isLoadingOlder,
        hasOlder: hasOlder ?? this.hasOlder,
        hasOlderFailed: hasOlderFailed ?? this.hasOlderFailed,
      );

  @override
  List<Object?> get props => [
        threads,
        replyCounts,
        oldest,
        isLoading,
        hasFailed,
        isLoadingOlder,
        hasOlder,
        hasOlderFailed,
      ];
}
