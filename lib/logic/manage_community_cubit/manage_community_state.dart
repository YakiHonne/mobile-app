part of 'manage_community_cubit.dart';

enum ManageResult {
  done,
  refused,
  signInNeeded,
  notSigned,
  noAnswer,
  notAllowed,
  alreadyMember,
}

enum ManageTask { info, access, addMember, member, invite, pin, delete }

enum InvitesStatus { loading, ready, failed }

enum CommunityPostType {
  polls([EventKind.NIP88_POLL, EventKind.NIP88_POLL_RESPONSE]),
  events([
    EventKind.CALENDAR_TIME_EVENT,
    EventKind.CALENDAR_DATE_EVENT,
    EventKind.CALENDAR_RSVP,
  ]),
  zapGoals([EventKind.ZAP_GOAL]),
  reactions([EventKind.REACTION]);

  const CommunityPostType(this.kinds);

  final List<int> kinds;

  bool isAllowedBy(GroupInfo? info) => info?.allowsKind(kinds.first) ?? true;
}

class ManageCommunityState extends Equatable {
  const ManageCommunityState({
    this.name,
    this.about,
    this.picture,
    this.banner,
    this.isInviteOnly,
    this.posts = const {},
    this.task,
    this.target,
    this.invites = const [],
    this.invitesStatus = InvitesStatus.loading,
  });

  final String? name;
  final String? about;
  final String? picture;
  final String? banner;
  final bool? isInviteOnly;
  final Map<CommunityPostType, bool> posts;
  final ManageTask? task;
  final String? target;
  final List<CommunityInvite> invites;
  final InvitesStatus invitesStatus;

  bool get isBusy => task != null;

  bool isAllowed(CommunityPostType type, GroupInfo? info) =>
      posts[type] ?? type.isAllowedBy(info);

  bool hasInfoChanges(GroupInfo? info) =>
      info != null &&
      (_differs(name?.trim(), info.name) ||
          _differs(about?.trim(), info.about) ||
          _differs(picture, info.picture) ||
          _differs(banner, info.banner));

  bool canSaveInfo(GroupInfo? info) =>
      !isBusy &&
      hasInfoChanges(info) &&
      (name ?? info!.name).trim().isNotEmpty;

  bool canSaveAccess(GroupInfo? info) =>
      !isBusy &&
      info != null &&
      (_differs(isInviteOnly, info.type != CommunityType.public) ||
          posts.entries.any((e) => e.key.isAllowedBy(info) != e.value));

  static bool _differs(Object? edited, Object current) =>
      edited != null && edited != current;

  ManageCommunityState copyWith({
    String? name,
    String? about,
    String? picture,
    String? banner,
    bool? isInviteOnly,
    Map<CommunityPostType, bool>? posts,
    List<CommunityInvite>? invites,
    InvitesStatus? invitesStatus,
  }) =>
      ManageCommunityState(
        name: name ?? this.name,
        about: about ?? this.about,
        picture: picture ?? this.picture,
        banner: banner ?? this.banner,
        isInviteOnly: isInviteOnly ?? this.isInviteOnly,
        posts: posts ?? this.posts,
        task: task,
        target: target,
        invites: invites ?? this.invites,
        invitesStatus: invitesStatus ?? this.invitesStatus,
      );

  ManageCommunityState withTask(ManageTask? task, [String? target]) =>
      ManageCommunityState(
        name: name,
        about: about,
        picture: picture,
        banner: banner,
        isInviteOnly: isInviteOnly,
        posts: posts,
        task: task,
        target: target,
        invites: invites,
        invitesStatus: invitesStatus,
      );

  ManageCommunityState withoutInfoChanges() => ManageCommunityState(
        isInviteOnly: isInviteOnly,
        posts: posts,
        task: task,
        target: target,
        invites: invites,
        invitesStatus: invitesStatus,
      );

  ManageCommunityState withoutAccessChanges() => ManageCommunityState(
        name: name,
        about: about,
        picture: picture,
        banner: banner,
        task: task,
        target: target,
        invites: invites,
        invitesStatus: invitesStatus,
      );

  @override
  List<Object?> get props => [
        name,
        about,
        picture,
        banner,
        isInviteOnly,
        posts,
        task,
        target,
        invites,
        invitesStatus,
      ];
}
