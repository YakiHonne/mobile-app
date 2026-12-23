import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';

import '../../../../models/app_models/diverse_functions.dart';
import '../../../../utils/utils.dart';

class CommunityThreadText extends HookWidget {
  const CommunityThreadText({
    super.key,
    required this.event,
    this.isInBubble = false,
  });

  final Event event;
  final bool isInBubble;

  @override
  Widget build(BuildContext context) {
    final emojis = useMemoized(() => parseEmojiTags(event.tags), [event.id]);
    return ParsedText(
      text: event.content,
      pubkey: event.pubkey,
      emojis: emojis,
      enableTruncation: false,
      inverseNoteColor: isInBubble ? true : null,
      style: isInBubble ? Theme.of(context).textTheme.bodyMedium : null,
    );
  }
}
