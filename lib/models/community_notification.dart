import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

enum CommunityNotificationType { reply, mention, message }

class CommunityNotification {
  const CommunityNotification({
    required this.event,
    required this.groupId,
    required this.name,
  });

  static const kinds = [EventKind.CHAT_MESSAGE, EventKind.COMMENT];

  static CommunityNotification? fromJson(Map<String, dynamic> json) {
    try {
      return CommunityNotification(
        event: Event.fromJson(json['event'] as Map<String, dynamic>),
        groupId: GroupId(json['group'] as String, json['relay'] as String),
        name: json['name'] as String? ?? '',
      );
    } catch (_) {
      return null;
    }
  }

  static bool isFromCommunity(Event event) =>
      kinds.contains(event.kind) && Nip29.groupIdOf(event) != null;

  static CommunityNotificationType typeOf(Event event, String pubkey) {
    final parentTag = event.kind == EventKind.COMMENT ? 'e' : 'q';
    final parent = event.tags
        .where((t) => t.length > 1 && t[0] == parentTag)
        .firstOrNull;
    final parentPubkey = parent != null && parent.length > 3 ? parent[3] : '';

    if (parentPubkey == pubkey) {
      return CommunityNotificationType.reply;
    }
    if (!event.pTags.contains(pubkey)) {
      return CommunityNotificationType.message;
    }
    return parent == null ||
            parentPubkey.isNotEmpty ||
            _mentions(event.content, pubkey)
        ? CommunityNotificationType.mention
        : CommunityNotificationType.reply;
  }

  static final RegExp _people = RegExp(
    'nostr:((?:npub1|nprofile1)[0-9a-z]+)',
    caseSensitive: false,
  );

  static bool _mentions(String content, String pubkey) =>
      _people.allMatches(content).any((match) {
        final code = match.group(1)!.toLowerCase();
        try {
          return (code.startsWith('npub1')
                  ? Nip19.decodePubkey(code)
                  : Nip19.decodeShareableEntity(code)['special']) ==
              pubkey;
        } catch (_) {
          return false;
        }
      });

  final Event event;
  final GroupId groupId;
  final String name;

  Map<String, dynamic> toJson() => {
        'event': event.toJson(),
        'group': groupId.id,
        'relay': groupId.relay,
        'name': name,
      };
}
