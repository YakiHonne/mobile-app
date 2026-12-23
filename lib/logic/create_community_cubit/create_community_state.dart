part of 'create_community_cubit.dart';

enum CreateCommunityStep { basics, access, relay, review }

enum CreateRelayAccess {
  checking,
  allowed,
  asksOnCreate,
  needsInvite,
  needsPlan,
  noGroups,
  noSubscriptions,
  unreachable,
}

enum CreateCommunityResult {
  created,
  refused,
  signInNeeded,
  notSigned,
  plansNotUpdated,
  stopped,
}

class CreateRelayOption extends Equatable {
  const CreateRelayOption({
    required this.relay,
    this.access = CreateRelayAccess.checking,
    this.supportsPrivate = false,
    this.isFromCommunity = false,
    this.worksWithSubscriptions = false,
  });

  final bool worksWithSubscriptions;
  final bool isFromCommunity;
  final String relay;
  final CreateRelayAccess access;
  final bool supportsPrivate;

  String get host => GroupId('', relay).host;

  bool get isDefault => relay == CreateCommunityCubit.defaultRelay;

  bool get canSelect =>
      access == CreateRelayAccess.allowed ||
      access == CreateRelayAccess.asksOnCreate;

  CreateRelayOption get forSubscribers {
    final isSuitable = (worksWithSubscriptions && supportsPrivate) ||
        access == CreateRelayAccess.checking ||
        access == CreateRelayAccess.unreachable;
    return isSuitable
        ? this
        : CreateRelayOption(
            relay: relay,
            access: CreateRelayAccess.noSubscriptions,
            supportsPrivate: supportsPrivate,
            isFromCommunity: isFromCommunity,
            worksWithSubscriptions: worksWithSubscriptions,
          );
  }

  @override
  List<Object?> get props => [
        relay,
        access,
        supportsPrivate,
        isFromCommunity,
        worksWithSubscriptions,
      ];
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
    this.isForSubscribers = false,
    this.ownPlans,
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
  final bool isForSubscribers;
  final OwnPlansStatus? ownPlans;

  bool get hasStarted => groupId != null;

  List<CreateRelayOption> get relayOptions => isForSubscribers
      ? [for (final relay in relays) relay.forSubscribers]
      : relays;

  bool get canGoOn => switch (step) {
        CreateCommunityStep.basics => name.trim().isNotEmpty,
        CreateCommunityStep.access => true,
        CreateCommunityStep.relay || CreateCommunityStep.review =>
          hasStarted ||
              relayOptions
                  .any((r) => r.relay == selectedRelay && r.canSelect),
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
    bool? isForSubscribers,
    OwnPlansStatus? ownPlans,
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
        isForSubscribers: isForSubscribers ?? this.isForSubscribers,
        ownPlans: ownPlans ?? this.ownPlans,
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
        isForSubscribers,
        ownPlans,
      ];
}
