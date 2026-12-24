import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:pull_down_button/pull_down_button.dart';

import '../../../../common/nostr_features/custom_emojis.dart';
import '../../../../common/nostr_features/event_queries.dart';
import '../../../../logic/community_room_cubit/community_room_cubit.dart';
import '../../../../models/community_models.dart';
import '../../../../utils/bot_toast_util.dart';
import '../../../../utils/utils.dart';
import '../../../widgets/custom_emoji_text.dart';
import '../../../widgets/data_providers.dart';
import '../../../widgets/fluid_pull_down_button.dart';
import '../../../widgets/profile_picture.dart';
import '../community_common.dart';
import 'community_event_card.dart';
import 'community_preview_text.dart';

const double communityAvatarSize = 32;
const double communityAvatarIndent =
    communityAvatarSize + kDefaultPadding / 2.5;
const Duration _holdDuration = Duration(milliseconds: 350);

double communityBubbleMaxWidth(BuildContext context) =>
    (MediaQuery.sizeOf(context).width * 0.78 - communityAvatarIndent / 2)
        .clamp(0, 560);

class CommunityMessageActions {
  const CommunityMessageActions({
    required this.loadParent,
    required this.onOpenParent,
    required this.onHold,
    required this.onReaction,
  });

  final Future<CommunityMessage?> Function(String id) loadParent;
  final ValueChanged<String> onOpenParent;
  final void Function(CommunityMessage message, Rect anchor) onHold;
  final void Function(CommunityMessage message, CommunityReaction reaction)
      onReaction;
}

class CommunityMessageTile extends StatelessWidget {
  const CommunityMessageTile({
    super.key,
    required this.message,
    required this.me,
    required this.isMine,
    required this.isFirst,
    required this.isLast,
    required this.actions,
  });

  final CommunityMessage message;
  final String? me;
  final bool isMine;
  final bool isFirst;
  final bool isLast;
  final CommunityMessageActions actions;

  @override
  Widget build(BuildContext context) =>
      BlocSelector<CommunityRoomCubit, CommunityRoomState, bool>(
        selector: (state) => state.isPinned(message.event),
        builder: (context, isPinned) => CommunityMessageBody(
          message: message,
          me: me,
          isMine: isMine,
          isFirst: isFirst,
          isLast: isLast,
          isPinned: isPinned,
          actions: actions,
        ),
      );
}

class CommunityMessageBody extends StatelessWidget {
  const CommunityMessageBody({
    super.key,
    required this.message,
    required this.me,
    required this.isMine,
    required this.isPinned,
    required this.actions,
    this.isFirst = true,
    this.isLast = true,
    this.maxBubbleHeight,
  });

  final CommunityMessage message;
  final String? me;
  final bool isMine;
  final bool isPinned;
  final bool isFirst;
  final bool isLast;
  final double? maxBubbleHeight;
  final CommunityMessageActions actions;

  @override
  Widget build(BuildContext context) {
    final bubble = _HoldDetector(
      onHold: (anchor) => actions.onHold(message, anchor),
      child: _limited(_content(context)),
    );
    final reactions = message.reactions.isEmpty
        ? null
        : CommunityReactions(
            reactions: message.reactions,
            me: me,
            isMine: isMine,
            onTap: (reaction) => actions.onReaction(message, reaction),
          );

    if (isMine) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          bubble,
          if (reactions != null) reactions,
          if (isLast || isPinned)
            Padding(
              padding: const EdgeInsets.only(top: kDefaultPadding / 5),
              child: _TimeAndPin(date: message.date, isPinned: isPinned),
            ),
        ],
      );
    }

    final pubkey = message.event.pubkey;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isFirst || isPinned)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: communityAvatarIndent + 2,
              bottom: kDefaultPadding / 5,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: kDefaultPadding / 3,
              children: [
                if (isFirst)
                  Flexible(child: CommunityAuthorName(pubkey: pubkey)),
                _TimeAndPin(date: message.date, isPinned: isPinned),
              ],
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: communityAvatarIndent,
              child: isLast
                  ? Align(
                      alignment: AlignmentDirectional.bottomStart,
                      heightFactor: 1,
                      child: CommunityMessageAvatar(pubkey: pubkey),
                    )
                  : null,
            ),
            Flexible(child: bubble),
          ],
        ),
        if (reactions != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: communityAvatarIndent,
            ),
            child: reactions,
          ),
      ],
    );
  }

  Widget _limited(Widget child) => maxBubbleHeight == null
      ? child
      : ClipRRect(
          borderRadius: BorderRadius.circular(kDefaultPadding / 1.25),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxBubbleHeight!),
            child: SingleChildScrollView(child: child),
          ),
        );

  Widget _content(BuildContext context) {
    final constraints = BoxConstraints(
      maxWidth: communityBubbleMaxWidth(context),
    );
    if (message.event.kind != EventKind.CHAT_MESSAGE) {
      return ConstrainedBox(
        constraints: constraints,
        child: CommunityEventCard(message: message),
      );
    }
    return CommunityBubble(
      text: message.text,
      tags: message.event.tags,
      pubkey: message.event.pubkey,
      isMine: isMine,
      isFirst: isFirst,
      isLast: isLast,
      quote: message.parentId == null
          ? null
          : _LoadedQuote(
              key: ValueKey(message.parentId),
              parentId: message.parentId!,
              parentPubkey: message.parentPubkey,
              actions: actions,
            ),
    );
  }
}

class CommunityBubble extends HookWidget {
  const CommunityBubble({
    super.key,
    required this.text,
    required this.tags,
    required this.isMine,
    this.isFirst = true,
    this.isLast = true,
    this.pubkey,
    this.quote,
  });

  final String text;
  final List<List<String>> tags;
  final bool isMine;
  final bool isFirst;
  final bool isLast;
  final String? pubkey;
  final Widget? quote;

  @override
  Widget build(BuildContext context) {
    final emojis = useMemoized(
      () => {
        for (final emoji in CustomEmoji.fromTags(tags).values)
          emoji.shortcode: emoji.image,
      },
      [tags],
    );

    return Container(
      constraints: BoxConstraints(maxWidth: communityBubbleMaxWidth(context)),
      padding: const EdgeInsets.symmetric(
        horizontal: kDefaultPadding / 1.5,
        vertical: kDefaultPadding / 2,
      ),
      decoration: communityBubbleDecoration(
        context,
        isMine: isMine,
        isFirst: isFirst,
        isLast: isLast,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: kDefaultPadding / 3,
        children: [
          if (quote != null) quote!,
          ParsedText(
            text: text,
            pubkey: pubkey,
            emojis: emojis,
            enableTruncation: false,
            enableHidingMedia: true,
            inverseNoteColor: true,
            useDetailedNote: true,
            isDm: true,
          ),
        ],
      ),
    );
  }
}

class _LoadedQuote extends HookWidget {
  const _LoadedQuote({
    super.key,
    required this.parentId,
    required this.parentPubkey,
    required this.actions,
  });

  final String parentId;
  final String? parentPubkey;
  final CommunityMessageActions actions;

  @override
  Widget build(BuildContext context) {
    final future = useMemoized(() => actions.loadParent(parentId), [parentId]);
    final snapshot = useFuture(future);
    final parent = snapshot.data;
    final isLoading = snapshot.connectionState != ConnectionState.done;

    return CommunityQuote(
      parent: parent,
      pubkey: parent?.event.pubkey ?? parentPubkey,
      isLoading: isLoading,
      onTap: parent == null ? null : () => actions.onOpenParent(parentId),
    );
  }
}

class CommunityQuote extends StatelessWidget {
  const CommunityQuote({
    super.key,
    required this.parent,
    this.pubkey,
    this.isLoading = false,
    this.onTap,
  });

  final CommunityMessage? parent;
  final String? pubkey;
  final bool isLoading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.labelLarge!.copyWith(
      color: theme.highlightColor,
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(kDefaultPadding * 0.4),
        child: Container(
          padding: const EdgeInsetsDirectional.only(
            start: kDefaultPadding / 2.5,
            end: kDefaultPadding / 2,
            top: kDefaultPadding / 4,
            bottom: kDefaultPadding / 4,
          ),
          decoration: BoxDecoration(
            color: theme.primaryColorDark.withValues(alpha: 0.06),
            border: BorderDirectional(
              start: BorderSide(color: theme.primaryColor, width: 2.5),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (pubkey != null) CommunityAuthorName(pubkey: pubkey!),
              if (parent != null)
                CommunityPreviewText.ofMessage(parent!, style: style)
              else
                Text(
                  isLoading ? '' : context.t.cmMessageGone,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: style.copyWith(fontStyle: FontStyle.italic),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class CommunityAuthorName extends StatelessWidget {
  const CommunityAuthorName({super.key, required this.pubkey});

  final String pubkey;

  @override
  Widget build(BuildContext context) => MetadataProvider(
        pubkey: pubkey,
        child: (metadata, _) => Text(
          metadata.getName(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelLarge!.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
      );
}

class CommunityMessageAvatar extends StatelessWidget {
  const CommunityMessageAvatar({super.key, required this.pubkey});

  final String pubkey;

  @override
  Widget build(BuildContext context) => MetadataProvider(
        pubkey: pubkey,
        child: (metadata, _) => ProfilePicture3(
          size: communityAvatarSize,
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
      );
}

class _TimeAndPin extends StatelessWidget {
  const _TimeAndPin({required this.date, required this.isPinned});

  final DateTime date;
  final bool isPinned;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: kDefaultPadding / 4,
      children: [
        Text(
          communityTimeLabel(context, date),
          style: theme.textTheme.labelSmall!.copyWith(
            color: theme.highlightColor,
          ),
        ),
        if (isPinned)
          Icon(LucideIcons.pin, size: 13, color: theme.highlightColor),
      ],
    );
  }
}

class CommunityReactions extends StatelessWidget {
  const CommunityReactions({
    super.key,
    required this.reactions,
    required this.me,
    required this.isMine,
    required this.onTap,
  });

  final List<CommunityReaction> reactions;
  final String? me;
  final bool isMine;
  final ValueChanged<CommunityReaction> onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: kDefaultPadding / 4),
        child: ConstrainedBox(
          constraints:
              BoxConstraints(maxWidth: communityBubbleMaxWidth(context)),
          child: Wrap(
            spacing: kDefaultPadding / 3,
            runSpacing: kDefaultPadding / 4,
            alignment: isMine ? WrapAlignment.end : WrapAlignment.start,
            children: [
              for (final reaction in reactions)
                _ReactionChip(
                  key: ValueKey(reaction.emoji),
                  reaction: reaction,
                  isMine: reaction.pubkeys.contains(me),
                  onTap: () => onTap(reaction),
                ),
            ],
          ),
        ),
      );
}

class _ReactionChip extends StatelessWidget {
  const _ReactionChip({
    super.key,
    required this.reaction,
    required this.isMine,
    required this.onTap,
  });

  final CommunityReaction reaction;
  final bool isMine;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final emoji = reaction.emoji;
    final url = reaction.url;
    final hasImage = url != null && webUri(url) != null;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 24,
        padding: const EdgeInsets.symmetric(horizontal: kDefaultPadding / 2.5),
        decoration: BoxDecoration(
          color: Color.alphaBlend(
            isMine
                ? theme.primaryColor.withValues(alpha: 0.22)
                : theme.cardColor,
            theme.scaffoldBackgroundColor,
          ),
          borderRadius: BorderRadius.circular(300),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: kDefaultPadding / 4,
          children: [
            if (hasImage)
              CustomEmojiImage(
                CustomEmoji(emoji.replaceAll(':', ''), url),
                size: 16,
              )
            else
              ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: kDefaultPadding * 6),
                child: Text(
                  emoji,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium,
                ),
              ),
            Text(
              '${reaction.count}',
              style: theme.textTheme.labelMedium!.copyWith(
                color: isMine ? theme.primaryColor : theme.highlightColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CommunityPendingTile extends StatelessWidget {
  const CommunityPendingTile({
    super.key,
    required this.pending,
    required this.onRetry,
    required this.onDiscard,
  });

  final CommunityPendingMessage pending;
  final VoidCallback onRetry;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isFailed = pending.status == CommunityPendingStatus.failed;
    final parent = pending.parent;
    final bubble = AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: isFailed ? 1 : 0.6,
      child: CommunityBubble(
        text: pending.text,
        tags: pending.extraTags,
        isMine: true,
        quote: parent == null
            ? null
            : CommunityQuote(parent: parent, pubkey: parent.event.pubkey),
      ),
    );

    return Align(
      alignment: AlignmentDirectional.centerEnd,
      heightFactor: 1,
      child: isFailed
          ? FluidPullDownButton(
              routeTheme: PullDownMenuRouteTheme(
                backgroundColor: theme.cardColor,
              ),
              animationBuilder: (context, state, child) => child,
              itemBuilder: _menu,
              buttonBuilder: (context, showMenu) => GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: showMenu,
                child: _withStatus(
                  IgnorePointer(child: bubble),
                  _failed(context),
                ),
              ),
            )
          : _withStatus(
              bubble,
              SizedBox.square(
                dimension: 14,
                child: SpinKitCircle(color: theme.primaryColor, size: 14),
              ),
            ),
    );
  }

  Widget _withStatus(Widget bubble, Widget status) => Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        spacing: kDefaultPadding / 5,
        children: [bubble, status],
      );

  Widget _failed(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        spacing: kDefaultPadding / 5,
        children: [
          const Icon(LucideIcons.circleAlert, size: 13, color: kRed),
          Text(
            context.t.cmNotSent,
            style: Theme.of(context).textTheme.labelMedium!.copyWith(
                  color: kRed,
                ),
          ),
        ],
      );

  List<PullDownMenuEntry> _menu(BuildContext context) {
    final color = Theme.of(context).primaryColorDark;
    final theme = PullDownMenuItemTheme(
      textStyle: Theme.of(context).textTheme.labelLarge,
    );
    return [
      PullDownMenuItem(
        title: context.t.retry.capitalizeFirst(),
        onTap: onRetry,
        itemTheme: theme,
        iconWidget: Icon(LucideIcons.rotateCw, size: 18, color: color),
      ),
      PullDownMenuItem(
        title: context.t.copyText.capitalizeFirst(),
        onTap: () => copyCommunityText(context, pending.text),
        itemTheme: theme,
        iconWidget: Icon(LucideIcons.copy, size: 18, color: color),
      ),
      PullDownMenuItem(
        title: context.t.cmDiscard,
        onTap: onDiscard,
        isDestructive: true,
        itemTheme: theme,
        iconWidget: const Icon(LucideIcons.trash2, size: 18, color: kRed),
      ),
    ];
  }
}

void copyCommunityText(BuildContext context, String text) {
  Clipboard.setData(ClipboardData(text: text));
  BotToastUtils.showSuccess(context.t.textSuccesfulyCopied.capitalizeFirst());
}

class _HoldDetector extends StatelessWidget {
  const _HoldDetector({required this.onHold, required this.child});

  final ValueChanged<Rect> onHold;
  final Widget child;

  void _open(BuildContext context) {
    final box = context.findRenderObject();
    if (box is RenderBox && box.hasSize) {
      HapticFeedback.mediumImpact();
      onHold(box.localToGlobal(Offset.zero) & box.size);
    }
  }

  @override
  Widget build(BuildContext context) => CommunityRightClick(
        onRightClick: () => _open(context),
        child: RawGestureDetector(
          gestures: {
            LongPressGestureRecognizer: GestureRecognizerFactoryWithHandlers<
                LongPressGestureRecognizer>(
              () => LongPressGestureRecognizer(duration: _holdDuration),
              (recognizer) => recognizer.onLongPress = () => _open(context),
            ),
          },
          child: child,
        ),
      );
}
