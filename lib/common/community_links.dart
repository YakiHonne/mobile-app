import 'package:nostr_core_enhanced/nostr/nostr.dart';

GroupLink? parseCommunityLink(String input) {
  var value = input.trim().replaceAll(RegExp('[‘’]'), "'");
  final uri = Uri.tryParse(value);
  if (uri != null &&
      (uri.scheme == 'http' || uri.scheme == 'https') &&
      uri.pathSegments.isNotEmpty) {
    final last = uri.pathSegments.lastWhere(
      (s) => s.isNotEmpty,
      orElse: () => '',
    );
    if (!last.toLowerCase().startsWith('naddr1') && !last.contains("'")) {
      return null;
    }
    value = uri.hasQuery ? '$last?${uri.query}' : last;
  }
  return GroupLink.parse(value);
}

String communityWebLink(String naddr) =>
    'https://yakihonne.com/communities/$naddr';
