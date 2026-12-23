import 'package:equatable/equatable.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

class DiscoverCommunity extends Equatable {
  const DiscoverCommunity({
    required this.info,
    this.membersCount,
    this.followers = const [],
  });

  final GroupInfo info;
  final int? membersCount;
  final List<String> followers;

  GroupId get groupId => info.groupId;

  String get name => info.name.trim();

  @override
  List<Object?> get props =>
      [groupId, info.createdAt, info.event?.id, membersCount, followers];
}

class FollowsCommunities {
  const FollowsCommunities({this.followers = const {}, this.relays = const []});

  factory FollowsCommunities.fromLists(
    Iterable<Event> lists,
    Iterable<String> follows,
  ) {
    final allowed = follows.toSet();
    final newest = <String, Event>{};
    for (final event in lists) {
      if (event.kind != EventKind.GROUPS_LIST ||
          !allowed.contains(event.pubkey)) {
        continue;
      }
      final current = newest[event.pubkey];
      if (current == null ||
          event.createdAt > current.createdAt ||
          (event.createdAt == current.createdAt &&
              event.id.compareTo(current.id) < 0)) {
        newest[event.pubkey] = event;
      }
    }

    final followers = <GroupId, Set<String>>{};
    final relayUsers = <String, Set<String>>{};
    for (final entry in newest.entries) {
      for (final id in _groupsOf(entry.value)) {
        followers.putIfAbsent(id, () => {}).add(entry.key);
        relayUsers.putIfAbsent(id.relay, () => {}).add(entry.key);
      }
    }

    final relays = relayUsers.keys.toList()
      ..sort((a, b) {
        final byUsers = relayUsers[b]!.length.compareTo(relayUsers[a]!.length);
        return byUsers != 0 ? byUsers : a.compareTo(b);
      });

    return FollowsCommunities(
      followers: {
        for (final entry in followers.entries)
          entry.key: entry.value.toList()..sort(),
      },
      relays: relays,
    );
  }

  final Map<GroupId, List<String>> followers;
  final List<String> relays;

  List<String> idsOn(String relay) {
    final ids = followers.keys.where((id) => id.relay == relay).toList()
      ..sort((a, b) {
        final byFollowers =
            followers[b]!.length.compareTo(followers[a]!.length);
        return byFollowers != 0 ? byFollowers : a.id.compareTo(b.id);
      });
    return [for (final id in ids) id.id];
  }

  static Set<GroupId> _groupsOf(Event event) {
    try {
      final list = GroupsList.fromEvent(event);
      return {
        for (final group in list?.groups ?? const <GroupsListEntry>[])
          if (group.groupId.relay.startsWith('wss://') &&
              Relay.clean(group.groupId.relay) != null)
            group.groupId,
      };
    } catch (_) {
      return const {};
    }
  }
}

List<String> discoverRelays({
  required Iterable<String> own,
  required String defaultRelay,
  required Iterable<String> follows,
  int limit = 8,
}) =>
    {
      ...own.map(GroupId.normalizeRelay),
      GroupId.normalizeRelay(defaultRelay),
      ...follows,
    }.take(limit).toList();

bool isListedInDiscover(GroupInfo info) {
  final name = info.name.trim().toLowerCase();
  return !info.isHidden && name.isNotEmpty && name != '[deleted]';
}

({List<DiscoverCommunity> followed, List<DiscoverCommunity> newest})
    rankCommunities({
  required Iterable<GroupInfo> infos,
  required Map<GroupId, int> membersCounts,
  required Map<GroupId, List<String>> followers,
}) {
  final latest = <GroupId, GroupInfo>{};
  for (final info in infos) {
    final current = latest[info.groupId];
    if (current == null || info.createdAt > current.createdAt) {
      latest[info.groupId] = info;
    }
  }

  final followed = <DiscoverCommunity>[];
  final newest = <DiscoverCommunity>[];
  for (final info in latest.values) {
    if (!isListedInDiscover(info)) {
      continue;
    }
    final people = followers[info.groupId] ?? const <String>[];
    final community = DiscoverCommunity(
      info: info,
      membersCount: membersCounts[info.groupId],
      followers: people,
    );
    (people.isNotEmpty ? followed : newest).add(community);
  }

  int byDate(DiscoverCommunity a, DiscoverCommunity b) {
    final date = b.info.createdAt.compareTo(a.info.createdAt);
    return date != 0
        ? date
        : a.groupId.toString().compareTo(b.groupId.toString());
  }

  followed.sort((a, b) {
    final byFollowers = b.followers.length.compareTo(a.followers.length);
    return byFollowers != 0 ? byFollowers : byDate(a, b);
  });
  newest.sort(byDate);

  return (followed: followed, newest: newest);
}
