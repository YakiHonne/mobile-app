part of 'community_room_cubit.dart';

enum CommunityRoomStatus { loading, ready, locked, unreachable, notFound }

class CommunityRoomState extends Equatable {
  const CommunityRoomState({
    required this.groupId,
    this.status = CommunityRoomStatus.loading,
    this.savedName = '',
    this.info,
    this.admins,
    this.members,
    this.membership = CommunityMembership.unknown,
    this.messages = const [],
    this.pending = const [],
    this.pins = const [],
    this.pinnedEvents = const {},
    this.isLoadingMessages = true,
    this.isLoadingOlder = false,
    this.hasOlder = true,
    this.lastReadAtOpen,
    this.askToSignIn = false,
    this.isJoining = false,
    this.isMuted = false,
    this.isRelayDown = false,
  });

  final GroupId groupId;
  final CommunityRoomStatus status;
  final String savedName;
  final GroupInfo? info;
  final GroupAdmins? admins;
  final GroupMembers? members;
  final CommunityMembership membership;
  final List<CommunityMessage> messages;
  final List<CommunityPendingMessage> pending;
  final List<GroupPin> pins;
  final Map<GroupPin, Event> pinnedEvents;
  final bool isLoadingMessages;
  final bool isLoadingOlder;
  final bool hasOlder;
  final int? lastReadAtOpen;
  final bool askToSignIn;
  final bool isJoining;
  final bool isMuted;
  final bool isRelayDown;

  String get name {
    final current = info?.name.trim() ?? '';
    if (current.isNotEmpty) {
      return current;
    }
    return savedName.isNotEmpty ? savedName : groupId.id;
  }

  bool get isMember => membership == CommunityMembership.member;

  bool get isVisitor => membership == CommunityMembership.visitor;

  bool get canRead => status == CommunityRoomStatus.ready;

  bool get needsInvite => info?.isClosed ?? false;

  List<String> rolesOf(String pubkey) => admins?.rolesOf(pubkey) ?? const [];

  bool isListed(String? pubkey) =>
      pubkey != null &&
      ((members?.contains(pubkey) ?? false) || isModerator(pubkey));

  bool isModerator(String? pubkey) =>
      pubkey != null && (admins?.isAdmin(pubkey) ?? false);

  bool isAdmin(String? pubkey) =>
      isModerator(pubkey) && !_isOnlyModerator(rolesOf(pubkey!));

  static bool _isOnlyModerator(List<String> roles) =>
      roles.isNotEmpty && roles.every((r) => r == 'moderator');

  bool canPost(int kind) => isMember && (info?.allowsKind(kind) ?? true);

  bool canPin(String? pubkey) => isAdmin(pubkey);

  bool canSetRoles(String? pubkey, String target) =>
      isAdmin(pubkey) && target != pubkey;

  bool canRemove(String? pubkey, String target) =>
      target != pubkey &&
      (isAdmin(pubkey) || (isModerator(pubkey) && !isModerator(target)));

  List<String> get people {
    final listed = admins?.admins ?? const <GroupAdmin>[];
    return {
      ...listed.where((a) => isAdmin(a.pubkey)).map((a) => a.pubkey),
      ...listed.map((a) => a.pubkey),
      ...?members?.pubkeys,
    }.toList();
  }

  bool canDelete(String? pubkey, Event event) =>
      isAdmin(pubkey) || (isModerator(pubkey) && !isAdmin(event.pubkey));

  bool isPinned(Event event) => pins.contains(pinOf(event));

  List<Event> activePins(DateTime now) => [
        for (final pin in pins)
          if (pinnedEvents[pin] case final event?)
            if (communityGoalClosesAt(event)?.isAfter(now) ?? true) event,
      ];

  static GroupPin pinOf(Event event) {
    final isAddressable = event.kind >= 30000 && event.kind < 40000;
    return isAddressable
        ? GroupPin(
            'a',
            '${event.kind}:${event.pubkey}:'
                '${communityTagValue(event, 'd') ?? ''}',
          )
        : GroupPin('e', event.id);
  }

  CommunityRoomState copyWith({
    CommunityRoomStatus? status,
    GroupInfo? info,
    GroupAdmins? admins,
    GroupMembers? members,
    CommunityMembership? membership,
    List<CommunityMessage>? messages,
    List<CommunityPendingMessage>? pending,
    List<GroupPin>? pins,
    Map<GroupPin, Event>? pinnedEvents,
    bool? isLoadingMessages,
    bool? isLoadingOlder,
    bool? hasOlder,
    int? lastReadAtOpen,
    bool? askToSignIn,
    bool? isJoining,
    bool? isMuted,
    bool? isRelayDown,
  }) =>
      CommunityRoomState(
        groupId: groupId,
        savedName: savedName,
        status: status ?? this.status,
        info: info ?? this.info,
        admins: admins ?? this.admins,
        members: members ?? this.members,
        membership: membership ?? this.membership,
        messages: messages ?? this.messages,
        pending: pending ?? this.pending,
        pins: pins ?? this.pins,
        pinnedEvents: pinnedEvents ?? this.pinnedEvents,
        isLoadingMessages: isLoadingMessages ?? this.isLoadingMessages,
        isLoadingOlder: isLoadingOlder ?? this.isLoadingOlder,
        hasOlder: hasOlder ?? this.hasOlder,
        lastReadAtOpen: lastReadAtOpen ?? this.lastReadAtOpen,
        askToSignIn: askToSignIn ?? this.askToSignIn,
        isJoining: isJoining ?? this.isJoining,
        isMuted: isMuted ?? this.isMuted,
        isRelayDown: isRelayDown ?? this.isRelayDown,
      );

  @override
  List<Object?> get props => [
        groupId,
        status,
        savedName,
        info?.event?.id,
        admins,
        members,
        membership,
        messages,
        pending,
        pins,
        pinnedEvents,
        isLoadingMessages,
        isLoadingOlder,
        hasOlder,
        lastReadAtOpen,
        askToSignIn,
        isJoining,
        isMuted,
        isRelayDown,
      ];
}
