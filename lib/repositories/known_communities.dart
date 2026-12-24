import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../logic/community_room_cubit/community_timeline.dart';

class KnownCommunity {
  GroupInfo? info;
  GroupAdmins? admins;
  GroupMembers? members;
}

class KnownCommunities {
  static const int _maxCommunities = 150;
  static const int _maxTimelines = 10;

  final Map<GroupId, KnownCommunity> _known = {};
  final Map<GroupId, CommunityTimeline> _timelines = {};

  KnownCommunity? operator [](GroupId groupId) => _known[groupId];

  void addAll(Iterable<Event> events, String relay) {
    for (final event in events) {
      add(event, relay);
    }
  }

  void add(Event event, String relay) {
    switch (event.kind) {
      case EventKind.GROUP_METADATA:
        final info = GroupInfo.fromEvent(event, relay);
        if (info != null) {
          final known = _of(info.groupId);
          if (info.createdAt >= (known.info?.createdAt ?? 0)) {
            known.info = info;
          }
        }
      case EventKind.GROUP_ADMINS:
        final admins = GroupAdmins.fromEvent(event, relay);
        if (admins != null) {
          final known = _of(admins.groupId);
          if (admins.createdAt >= (known.admins?.createdAt ?? 0)) {
            known.admins = admins;
          }
        }
      case EventKind.GROUP_MEMBERS:
        final members = GroupMembers.fromEvent(event, relay);
        if (members != null) {
          final known = _of(members.groupId);
          if (members.createdAt >= (known.members?.createdAt ?? 0)) {
            known.members = members;
          }
        }
    }
  }

  KnownCommunity _of(GroupId groupId) {
    final known = _known.remove(groupId) ?? KnownCommunity();
    _known[groupId] = known;
    if (_known.length > _maxCommunities) {
      _known.remove(_known.keys.first);
    }
    return known;
  }

  CommunityTimeline? takeTimeline(GroupId groupId) =>
      _timelines.remove(groupId);

  void keepTimeline(GroupId groupId, CommunityTimeline timeline) {
    if (timeline.isEmpty) {
      return;
    }
    _timelines
      ..remove(groupId)
      ..[groupId] = timeline;
    if (_timelines.length > _maxTimelines) {
      _timelines.remove(_timelines.keys.first);
    }
  }

  void forget(GroupId groupId) {
    _known.remove(groupId);
    _timelines.remove(groupId);
  }

  void clear() {
    _known.clear();
    _timelines.clear();
  }
}
