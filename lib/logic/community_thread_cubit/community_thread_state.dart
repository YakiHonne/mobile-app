part of 'community_thread_cubit.dart';

class CommunityThreadState extends Equatable {
  const CommunityThreadState({
    required this.thread,
    this.replies = const [],
    this.isLoading = true,
    this.hasFailed = false,
    this.isDeleted = false,
  });

  final CommunityMessage thread;
  final List<CommunityMessage> replies;
  final bool isLoading;
  final bool hasFailed;
  final bool isDeleted;

  CommunityThreadState copyWith({
    CommunityMessage? thread,
    List<CommunityMessage>? replies,
    bool? isLoading,
    bool? hasFailed,
    bool? isDeleted,
  }) =>
      CommunityThreadState(
        thread: thread ?? this.thread,
        replies: replies ?? this.replies,
        isLoading: isLoading ?? this.isLoading,
        hasFailed: hasFailed ?? this.hasFailed,
        isDeleted: isDeleted ?? this.isDeleted,
      );

  @override
  List<Object?> get props =>
      [thread, replies, isLoading, hasFailed, isDeleted];
}
