part of 'community_events_cubit.dart';

class CommunityEventsState extends Equatable {
  const CommunityEventsState({
    this.events = const [],
    this.isLoading = true,
    this.hasFailed = false,
  });

  final List<CommunityMessage> events;
  final bool isLoading;
  final bool hasFailed;

  List<CommunityMessage> upcoming(DateTime now) =>
      events.where((e) => !isCommunityEventOver(e.event, now)).toList()
        ..sort(_compareStart);

  List<CommunityMessage> past(DateTime now) =>
      events.where((e) => isCommunityEventOver(e.event, now)).toList()
        ..sort((a, b) => _compareStart(b, a));

  static int _compareStart(CommunityMessage a, CommunityMessage b) =>
      communityEventStart(a.event)!.compareTo(communityEventStart(b.event)!);

  CommunityEventsState copyWith({
    List<CommunityMessage>? events,
    bool? isLoading,
    bool? hasFailed,
  }) =>
      CommunityEventsState(
        events: events ?? this.events,
        isLoading: isLoading ?? this.isLoading,
        hasFailed: hasFailed ?? this.hasFailed,
      );

  @override
  List<Object?> get props => [events, isLoading, hasFailed];
}
