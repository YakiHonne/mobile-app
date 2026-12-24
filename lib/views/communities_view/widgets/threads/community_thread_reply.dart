import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../../../models/community_models.dart';
import '../../../../utils/utils.dart';
import '../../../widgets/data_providers.dart';
import '../../../widgets/profile_picture.dart';
import '../community_common.dart';
import 'community_thread_reactions.dart';
import 'community_thread_text.dart';

class CommunityThreadReply extends StatelessWidget {
  const CommunityThreadReply({
    super.key,
    required this.reply,
    required this.me,
    required this.onHold,
    this.onReact,
  });

  static const double _avatarSize = 32;
  static const double _gap = kDefaultPadding / 2.5;

  final CommunityMessage reply;
  final String? me;
  final VoidCallback onHold;
  final ValueChanged<CommunityReaction>? onReact;

  @override
  Widget build(BuildContext context) {
    final isMine = reply.event.pubkey == me;

    return LayoutBuilder(
      builder: (context, constraints) => Align(
        alignment: isMine
            ? AlignmentDirectional.centerEnd
            : AlignmentDirectional.centerStart,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.88),
          child: isMine ? _own(context) : _other(context),
        ),
      ),
    );
  }

  Widget _own(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: kDefaultPadding / 4,
        children: [
          _time(context),
          _bubble(context, isMine: true),
          if (reply.reactions.isNotEmpty) _reactions(),
        ],
      );

  Widget _other(BuildContext context) {
    final theme = Theme.of(context);
    final pubkey = reply.event.pubkey;
    const indent = EdgeInsetsDirectional.only(start: _avatarSize + _gap);

    return MetadataProvider(
      key: ValueKey(pubkey),
      pubkey: pubkey,
      child: (metadata, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: kDefaultPadding / 4,
        children: [
          Padding(
            padding: indent,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: kDefaultPadding / 3,
              children: [
                Flexible(
                  child: Text(
                    metadata.getName(),
                    style: theme.textTheme.labelLarge!.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                _time(context),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: _gap,
            children: [
              ProfilePicture2(
                size: _avatarSize,
                image: metadata.picture,
                pubkey: pubkey,
                padding: 0,
                strokeWidth: 0,
                strokeColor: kTransparent,
                onClicked: () => openProfileFastAccess(
                  context: context,
                  pubkey: pubkey,
                ),
              ),
              Flexible(child: _bubble(context, isMine: false)),
            ],
          ),
          if (reply.reactions.isNotEmpty)
            Padding(padding: indent, child: _reactions()),
        ],
      ),
    );
  }

  Widget _time(BuildContext context) => Text(
        StringUtil.formatTimeDifference(reply.date),
        style: Theme.of(context).textTheme.labelMedium!.copyWith(
              color: Theme.of(context).highlightColor,
            ),
      );

  Widget _reactions() => CommunityThreadReactions(
        reactions: reply.reactions,
        me: me,
        onReact: onReact,
      );

  Widget _bubble(BuildContext context, {required bool isMine}) {
    return CommunityRightClick(
      onRightClick: onHold,
      child: RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        gestures: {
          LongPressGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
            () => LongPressGestureRecognizer(
              duration: const Duration(milliseconds: 350),
            ),
            (recognizer) => recognizer.onLongPress = onHold,
          ),
        },
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: kDefaultPadding / 1.5,
            vertical: kDefaultPadding / 2,
          ),
          decoration: communityBubbleDecoration(context, isMine: isMine),
          child: CommunityThreadText(event: reply.event, isInBubble: true),
        ),
      ),
    );
  }
}
