import 'package:flutter/material.dart';

import '../../../../common/nostr_features/custom_emojis.dart';
import '../../../../models/community_models.dart';
import '../../../../utils/utils.dart';
import '../../../widgets/custom_emoji_text.dart';

class CommunityThreadReactions extends StatelessWidget {
  const CommunityThreadReactions({
    super.key,
    required this.reactions,
    required this.me,
    this.onReact,
  });

  final List<CommunityReaction> reactions;
  final String? me;
  final ValueChanged<CommunityReaction>? onReact;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: kDefaultPadding / 4,
        runSpacing: kDefaultPadding / 4,
        children: [
          for (final reaction in reactions) _chip(context, reaction),
        ],
      );

  Widget _chip(BuildContext context, CommunityReaction reaction) {
    final theme = Theme.of(context);
    final isMine = reaction.pubkeys.contains(me);
    final emoji = _customEmoji(reaction);

    return Material(
      color: isMine
          ? theme.primaryColor.withValues(alpha: 0.18)
          : theme.cardColor,
      shape: StadiumBorder(
        side: BorderSide(
          color: isMine ? theme.primaryColor : theme.dividerColor,
          width: 0.5,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap:
            onReact == null || isMine ? null : () => onReact!.call(reaction),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: kDefaultPadding / 2,
            vertical: kDefaultPadding / 5,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: kDefaultPadding / 4,
            children: [
              if (emoji != null)
                CustomEmojiImage(emoji, size: 16)
              else
                ConstrainedBox(
                  constraints:
                      const BoxConstraints(maxWidth: kDefaultPadding * 5),
                  child: Text(
                    reaction.emoji,
                    style: theme.textTheme.labelLarge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              Text('${reaction.count}', style: theme.textTheme.labelMedium),
            ],
          ),
        ),
      ),
    );
  }

  static CustomEmoji? _customEmoji(CommunityReaction reaction) {
    final url = reaction.url;
    return url == null
        ? null
        : CustomEmoji.fromTags([
            ['emoji', reaction.emoji.replaceAll(':', ''), url],
          ]).values.firstOrNull;
  }
}
