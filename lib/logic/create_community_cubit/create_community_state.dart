part of 'create_community_cubit.dart';

enum CreateCommunityStep { basics, access, relay, review }

enum CreateRelayAccess {
  checking,
  allowed,
  asksOnCreate,
  needsInvite,
  needsPlan,
  noGroups,
  unreachable,
}

enum CreateCommunityResult {
  created,
  refused,
  signInNeeded,
  notSigned,
  stopped,
}

class CreateRelayOption extends Equatable {
  const CreateRelayOption({
    required this.relay,
    this.access = CreateRelayAccess.checking,
    this.supportsPrivate = false,
    this.isFromCommunity = false,
  });

  final bool isFromCommunity;
  final String relay;
  final CreateRelayAccess access;
  final bool supportsPrivate;

  String get host => GroupId('', relay).host;

  bool get isDefault => relay == CreateCommunityCubit.defaultRelay;

  bool get canSelect =>
      access == CreateRelayAccess.allowed ||
      access == CreateRelayAccess.asksOnCreate;

  @override
  List<Object?> get props => [relay, access, supportsPrivate, isFromCommunity];
}

class CreateCommunityState extends Equatable {
  const CreateCommunityState({
    this.step = CreateCommunityStep.basics,
    this.name = '',
    this.about = '',
    this.picture = '',
    this.banner = '',
    this.isInviteOnly = false,
    this.relays = const [],
    this.selectedRelay,
    this.isCreating = false,
    this.groupId,
    this.isEdited = false,
  });

  final CreateCommunityStep step;
  final String name;
  final String about;
  final String picture;
  final String banner;
  final bool isInviteOnly;
  final List<CreateRelayOption> relays;
  final String? selectedRelay;
  final bool isCreating;
  final GroupId? groupId;
  final bool isEdited;

  bool get hasStarted => groupId != null;

  bool get canGoOn => switch (step) {
        CreateCommunityStep.basics => name.trim().isNotEmpty,
        CreateCommunityStep.access => true,
        CreateCommunityStep.relay || CreateCommunityStep.review =>
          hasStarted ||
              relays.any((r) => r.relay == selectedRelay && r.canSelect),
      };

  CreateCommunityState copyWith({
    CreateCommunityStep? step,
    String? name,
    String? about,
    String? picture,
    String? banner,
    bool? isInviteOnly,
    List<CreateRelayOption>? relays,
    String? selectedRelay,
    bool? isCreating,
    GroupId? groupId,
    bool? isEdited,
  }) =>
      CreateCommunityState(
        step: step ?? this.step,
        name: name ?? this.name,
        about: about ?? this.about,
        picture: picture ?? this.picture,
        banner: banner ?? this.banner,
        isInviteOnly: isInviteOnly ?? this.isInviteOnly,
        relays: relays ?? this.relays,
        selectedRelay: selectedRelay ?? this.selectedRelay,
        isCreating: isCreating ?? this.isCreating,
        groupId: groupId ?? this.groupId,
        isEdited: isEdited ?? this.isEdited,
      );

  @override
  List<Object?> get props => [
        step,
        name,
        about,
        picture,
        banner,
        isInviteOnly,
        relays,
        selectedRelay,
        isCreating,
        groupId,
        isEdited,
      ];
}
