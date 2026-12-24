// ignore_for_file: public_member_api_docs, sort_constructors_first
part of 'update_relays_cubit.dart';

class UpdateRelaysState extends Equatable {
  final Map<String, ReadWriteMarker> relays;
  final Map<String, ReadWriteMarker> savedRelays;
  final List<String> dmRelays;
  final List<String> searchRelays;
  final List<String> activeSearchRelays;
  final Set<String> checkedSearchRelays;
  final List<String> activeRelays;
  final Set<String> toBeDeleted;
  final Map<String, ReadWriteMarker> pendingRelays;
  final List<String> onlineRelays;
  final bool isLoadingOnlineRelays;
  final bool isSameRelays;

  const UpdateRelaysState({
    required this.relays,
    required this.savedRelays,
    required this.activeRelays,
    required this.toBeDeleted,
    required this.pendingRelays,
    required this.onlineRelays,
    required this.isSameRelays,
    required this.dmRelays,
    required this.searchRelays,
    required this.activeSearchRelays,
    this.checkedSearchRelays = const {},
    this.isLoadingOnlineRelays = false,
  });

  int get unsavedCount => {
        ...toBeDeleted,
        for (final relay in relays.entries)
          if (savedRelays[relay.key] != relay.value) relay.key,
      }.length;

  @override
  List<Object> get props => [
        activeRelays,
        relays,
        savedRelays,
        isSameRelays,
        onlineRelays,
        isLoadingOnlineRelays,
        pendingRelays,
        toBeDeleted,
        dmRelays,
        searchRelays,
        activeSearchRelays,
        checkedSearchRelays,
      ];

  UpdateRelaysState copyWith({
    Map<String, ReadWriteMarker>? relays,
    Map<String, ReadWriteMarker>? savedRelays,
    List<String>? dmRelays,
    List<String>? activeRelays,
    Set<String>? toBeDeleted,
    Map<String, ReadWriteMarker>? pendingRelays,
    List<String>? onlineRelays,
    bool? isLoadingOnlineRelays,
    bool? isSameRelays,
    List<String>? searchRelays,
    List<String>? activeSearchRelays,
    Set<String>? checkedSearchRelays,
  }) {
    return UpdateRelaysState(
      relays: relays ?? this.relays,
      savedRelays: savedRelays ?? this.savedRelays,
      dmRelays: dmRelays ?? this.dmRelays,
      activeRelays: activeRelays ?? this.activeRelays,
      toBeDeleted: toBeDeleted ?? this.toBeDeleted,
      pendingRelays: pendingRelays ?? this.pendingRelays,
      onlineRelays: onlineRelays ?? this.onlineRelays,
      isLoadingOnlineRelays:
          isLoadingOnlineRelays ?? this.isLoadingOnlineRelays,
      searchRelays: searchRelays ?? this.searchRelays,
      activeSearchRelays: activeSearchRelays ?? this.activeSearchRelays,
      checkedSearchRelays: checkedSearchRelays ?? this.checkedSearchRelays,
      isSameRelays: isSameRelays ?? this.isSameRelays,
    );
  }
}
