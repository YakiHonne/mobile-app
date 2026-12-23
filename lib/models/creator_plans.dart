import 'package:equatable/equatable.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import 'creator_subscription_models.dart';

class CreatorPlans extends Equatable {
  const CreatorPlans(this.event);

  static const int kind = 30164;
  static const String _host = 'yakihonne.com';

  final Event event;

  static List<CreatorPlans> newestOf(
    Iterable<Event> events, {
    required Iterable<String> creators,
  }) {
    final allowed = creators.map((c) => c.toLowerCase()).toSet();
    final newest = <(String, String), Event>{};
    for (final event in events) {
      if (event.kind != kind || !allowed.contains(event.pubkey)) {
        continue;
      }
      final key = (event.pubkey, _valueOf(event.tags, 'd') ?? '');
      final current = newest[key];
      if (current == null ||
          event.createdAt > current.createdAt ||
          (event.createdAt == current.createdAt &&
              event.id.compareTo(current.id) < 0)) {
        newest[key] = event;
      }
    }
    return [
      for (final event in newest.values)
        if (CreatorPlans(event).isOurs) CreatorPlans(event),
    ]..sort((a, b) => b.event.createdAt.compareTo(a.event.createdAt));
  }

  String get creator => event.pubkey;

  String get gateway =>
      _valueOf(event.tags, 'gateway') ?? _valueOf(event.tags, 'd') ?? '';

  bool get isOurs {
    if (gateway.isEmpty) {
      return false;
    }
    final url = _valueOf(event.tags, 'u');
    if (url == null) {
      return true;
    }
    final host = Uri.tryParse(url)?.host.toLowerCase() ?? '';
    return host == _host || host.endsWith('.$_host');
  }

  List<CreatorMethod> get methods => [
        for (final method
            in CreatorSubscriptionData.fromKind30164Tags(event.tags).methods)
          if (method.plans.isNotEmpty) method,
      ];

  List<GroupId> get communities => communitiesOf(event.tags);

  bool lists(GroupId groupId) => communities.contains(groupId);

  static List<GroupId> communitiesOf(List<List<String>> tags) => {
        for (final tag in tags)
          if (tag.length > 2 &&
              tag[0] == 'group' &&
              tag[1].trim().isNotEmpty &&
              Relay.clean(GroupId.normalizeRelay(tag[2])) != null)
            GroupId(tag[1], tag[2]),
      }.toList();

  Event withCommunity(GroupId groupId, {required int createdAt}) =>
      Event.withoutSignature(
        kind: kind,
        pubkey: event.pubkey,
        content: event.content,
        createdAt: createdAt,
        tags: [
          for (final tag in event.tags) [...tag],
          ['group', groupId.id, groupId.relay],
        ],
      );

  static String? _valueOf(List<List<String>> tags, String name) {
    for (final tag in tags) {
      if (tag.length > 1 && tag[0] == name && tag[1].isNotEmpty) {
        return tag[1];
      }
    }
    return null;
  }

  @override
  List<Object?> get props => [event.id];
}
