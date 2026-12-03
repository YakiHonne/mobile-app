import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../common/nostr_features/custom_emojis.dart';
import '../../common/nostr_features/event_queries.dart';
import 'custom_emoji_text.dart';

class MetadataEmojiText extends HookWidget {
  const MetadataEmojiText({
    super.key,
    required this.pubkey,
    required this.text,
    required this.style,
    this.version,
    this.maxLines,
  });

  final String pubkey;
  final String text;
  final TextStyle? style;
  final int? version;
  final int? maxLines;

  static final _lookups = <(String, int?), Future<Map<String, CustomEmoji>>>{};

  static Future<Map<String, CustomEmoji>> _load(String pubkey) async {
    try {
      final result = await loadLatestEvent(
        kind: EventKind.METADATA,
        pubkey: pubkey,
      );
      return CustomEmoji.fromTags(result.event?.tags ?? const []);
    } catch (_) {
      return const {};
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasCustomEmoji =
        pubkey.isNotEmpty && CustomEmoji.pattern.hasMatch(text);
    final future = useMemoized(
      () {
        if (!hasCustomEmoji) {
          return null;
        }
        if (_lookups.length >= 512) {
          _lookups.remove(_lookups.keys.first);
        }
        return _lookups.putIfAbsent((pubkey, version), () => _load(pubkey));
      },
      [pubkey, version, hasCustomEmoji],
    );
    final emojis = useFuture(future, preserveState: false).data;
    return CustomEmojiText(
      text,
      emojis: emojis ?? const {},
      style: style,
      maxLines: maxLines,
    );
  }
}
