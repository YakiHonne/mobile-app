import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../../../common/nostr_features/custom_emojis.dart';
import '../../../../logic/metadata_cubit/metadata_cubit.dart';
import '../../../../models/community_models.dart';
import '../../../../utils/utils.dart';
import '../../../widgets/custom_emoji_text.dart';

final _mention = RegExp(
  r'nostr:((?:npub1|nprofile1)[0-9a-z]+)',
  caseSensitive: false,
);

final _imageLink = RegExp(
  r'https?://\S+\.(?:jpe?g|png|gif|webp|heic|heif|avif)(?:\?\S*)?(?=\s|$)',
  caseSensitive: false,
);

final _videoLink = RegExp(
  r'https?://\S+\.(?:mp4|mov|webm|mkv|m4v|3gp)(?:\?\S*)?(?=\s|$)',
  caseSensitive: false,
);

String communityMediaAsWords(BuildContext context, String text) => text
    .replaceAll(_imageLink, context.t.image.capitalizeFirst())
    .replaceAll(_videoLink, context.t.video.capitalizeFirst());

String? communityMentionPubkey(String code) {
  final value = code.toLowerCase();
  try {
    final pubkey = value.startsWith('npub1')
        ? Nip19.decodePubkey(value)
        : Nip19.decodeShareableEntity(value)['special'] as String? ?? '';
    return pubkey.length == 64 ? pubkey : null;
  } catch (_) {
    return null;
  }
}

String communityTitleOf(Event event, {String? text}) => switch (event.kind) {
      EventKind.THREAD ||
      EventKind.CALENDAR_DATE_EVENT ||
      EventKind.CALENDAR_TIME_EVENT =>
        communityTagValue(event, 'title') ??
            communityTagValue(event, 'name') ??
            event.content,
      _ => text ?? event.content,
    }
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

class CommunityPreviewText extends HookWidget {
  const CommunityPreviewText({
    super.key,
    required this.text,
    this.tags = const [],
    this.style,
    this.maxLines = 1,
    this.loadPeople = true,
  });

  CommunityPreviewText.ofMessage(
    CommunityMessage message, {
    super.key,
    this.style,
    this.maxLines = 1,
    this.loadPeople = true,
  })  : text = communityTitleOf(message.event, text: message.text),
        tags = message.event.tags;

  final String text;
  final List<List<String>> tags;
  final TextStyle? style;
  final int maxLines;
  final bool loadPeople;

  @override
  Widget build(BuildContext context) {
    final text = communityMediaAsWords(context, this.text);
    final emojis = useMemoized(() => CustomEmoji.fromTags(tags), [tags]);
    final people = useMemoized(
      () => {
        for (final match in _mention.allMatches(text))
          match.group(0)!: communityMentionPubkey(match.group(1)!),
      },
      [text],
    );

    useEffect(
      () {
        if (loadPeople) {
          people.values.nonNulls.forEach(metadataCubit.requestMetadata);
        }
        return null;
      },
      [people],
    );

    if (people.isEmpty) {
      return CustomEmojiText(text,
          emojis: emojis, style: style, maxLines: maxLines);
    }

    return BlocSelector<MetadataCubit, MetadataState, String>(
      selector: (state) => text.replaceAllMapped(_mention, (match) {
        final pubkey = people[match.group(0)];
        final name = pubkey == null
            ? null
            : (state.metadataCache[pubkey] ?? Metadata.empty(pubkey: pubkey))
                .getName();
        return name == null ? match.group(0)! : '@$name';
      }),
      builder: (context, value) => CustomEmojiText(
        value,
        emojis: emojis,
        style: style,
        maxLines: maxLines,
      ),
    );
  }
}
