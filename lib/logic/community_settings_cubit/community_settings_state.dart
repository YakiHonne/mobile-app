part of 'community_settings_cubit.dart';

enum AddRelayResult {
  added,
  alreadyAdded,
  badAddress,
  unreachable,
  noGroups,
  notSaved,
}

class CommunityRelayRow extends Equatable {
  const CommunityRelayRow({
    required this.relay,
    this.names = const [],
    this.isLoading = false,
    this.isReachable = true,
    this.isRemoving = false,
  });

  final String relay;
  final List<String> names;
  final bool isLoading;
  final bool isReachable;
  final bool isRemoving;

  String get host => GroupId('', relay).host;

  @override
  List<Object?> get props => [relay, names, isLoading, isReachable, isRemoving];
}

class CommunitySettingsState extends Equatable {
  const CommunitySettingsState({
    this.settings = const CommunitySettings(),
    this.added = const [],
    this.own = const [],
    this.isAdding = false,
  });

  final CommunitySettings settings;
  final List<CommunityRelayRow> added;
  final List<CommunityRelayRow> own;
  final bool isAdding;

  List<String> get createRelays => {
        CommunitySettings.defaultNewCommunitiesRelay,
        settings.createRelay,
        for (final row in own) row.relay,
        for (final row in added) row.relay,
      }.toList();

  bool isOwn(String relay) => own.any((r) => r.relay == relay);

  CommunitySettingsState copyWith({
    CommunitySettings? settings,
    List<CommunityRelayRow>? added,
    List<CommunityRelayRow>? own,
    bool? isAdding,
  }) =>
      CommunitySettingsState(
        settings: settings ?? this.settings,
        added: added ?? this.added,
        own: own ?? this.own,
        isAdding: isAdding ?? this.isAdding,
      );

  @override
  List<Object?> get props => [settings, added, own, isAdding];
}
