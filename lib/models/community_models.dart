import 'package:equatable/equatable.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import 'community_posts.dart';

enum CommunityMembership { unknown, member, visitor }

const communityMessageKinds = [
  EventKind.CHAT_MESSAGE,
  EventKind.NIP88_POLL,
  EventKind.ZAP_GOAL,
  EventKind.CALENDAR_DATE_EVENT,
  EventKind.CALENDAR_TIME_EVENT,
];

const communityResponseKinds = [
  EventKind.REACTION,
  EventKind.NIP88_POLL_RESPONSE,
  EventKind.CALENDAR_RSVP,
];

const communityInfoKinds = [
  EventKind.GROUP_METADATA,
  EventKind.GROUP_ADMINS,
  EventKind.GROUP_MEMBERS,
  EventKind.GROUP_ROLES,
  EventKind.GROUP_PINS,
];

String? communityTagValue(Event event, String name) {
  for (final tag in event.tags) {
    if (tag.length > 1 && tag[0] == name && tag[1].isNotEmpty) {
      return tag[1];
    }
  }
  return null;
}

class CommunityEntry extends Equatable {
  const CommunityEntry({
    required this.groupId,
    this.savedName = '',
    this.info,
    this.membersCount,
    this.lastMessage,
    this.lastRead,
    this.isMuted = false,
    this.isUnread = false,
    this.isReachable = true,
  });

  final GroupId groupId;
  final String savedName;
  final GroupInfo? info;
  final int? membersCount;
  final Event? lastMessage;
  final int? lastRead;
  final bool isMuted;
  final bool isUnread;
  final bool isReachable;

  String get name {
    final current = info?.name.trim() ?? '';
    if (current.isNotEmpty) {
      return current;
    }
    return savedName.trim().isNotEmpty ? savedName.trim() : groupId.id;
  }

  CommunityEntry copyWith({
    String? savedName,
    GroupInfo? info,
    int? membersCount,
    Event? lastMessage,
    bool clearLastMessage = false,
    int? lastRead,
    bool? isMuted,
    bool? isUnread,
    bool? isReachable,
  }) =>
      CommunityEntry(
        groupId: groupId,
        savedName: savedName ?? this.savedName,
        info: info ?? this.info,
        membersCount: membersCount ?? this.membersCount,
        lastMessage: clearLastMessage ? null : lastMessage ?? this.lastMessage,
        lastRead: lastRead ?? this.lastRead,
        isMuted: isMuted ?? this.isMuted,
        isUnread: isUnread ?? this.isUnread,
        isReachable: isReachable ?? this.isReachable,
      );

  @override
  List<Object?> get props => [
        groupId,
        savedName,
        info?.event?.id,
        membersCount,
        lastMessage?.id,
        lastRead,
        isMuted,
        isUnread,
        isReachable,
      ];
}

class CommunityReaction extends Equatable {
  const CommunityReaction({
    required this.emoji,
    required this.pubkeys,
    this.url,
  });

  final String emoji;
  final String? url;
  final Set<String> pubkeys;

  int get count => pubkeys.length;

  @override
  List<Object?> get props => [emoji, url, pubkeys];
}

class CommunityMessage extends Equatable {
  const CommunityMessage({
    required this.event,
    this.reactions = const [],
    this.votes = const {},
    this.answers = const {},
    this.parentId,
    this.parentPubkey,
    this.text = '',
  });

  final Event event;
  final List<CommunityReaction> reactions;
  final Map<String, Set<String>> votes;
  final Map<String, CommunityRsvp> answers;
  final String? parentId;
  final String? parentPubkey;
  final String text;

  bool get isReply => parentId != null;

  DateTime get date =>
      DateTime.fromMillisecondsSinceEpoch(event.createdAt * 1000);

  @override
  List<Object?> get props =>
      [event.id, reactions, votes, answers, parentId, parentPubkey, text];
}

enum CommunityPendingStatus { sending, failed }

class CommunityPendingMessage extends Equatable {
  const CommunityPendingMessage({
    required this.localId,
    required this.text,
    required this.status,
    this.parent,
    this.extraTags = const [],
    this.reason = '',
  });

  final int localId;
  final String text;
  final CommunityPendingStatus status;
  final CommunityMessage? parent;
  final List<List<String>> extraTags;
  final String reason;

  CommunityPendingMessage withStatus(
    CommunityPendingStatus status, [
    String reason = '',
  ]) =>
      CommunityPendingMessage(
        localId: localId,
        text: text,
        status: status,
        parent: parent,
        extraTags: extraTags,
        reason: reason,
      );

  @override
  List<Object?> get props => [localId, text, status, parent, reason];
}

CommunityMembership communityMembershipOf({
  required String? pubkey,
  required GroupInfo? info,
  required GroupAdmins? admins,
  required GroupMembers? members,
  required bool isInList,
}) {
  if (pubkey == null) {
    return CommunityMembership.visitor;
  }
  if ((admins?.isAdmin(pubkey) ?? false) ||
      (members?.contains(pubkey) ?? false)) {
    return CommunityMembership.member;
  }
  if (members != null) {
    return CommunityMembership.visitor;
  }
  if (info?.type == CommunityType.subscribers && admins == null) {
    return CommunityMembership.visitor;
  }
  return isInList ? CommunityMembership.member : CommunityMembership.visitor;
}
