import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../logic/community_room_cubit/community_room_cubit.dart';
import '../../../../models/community_models.dart';
import '../../../../utils/utils.dart';
import 'community_message_tile.dart';

const communityQuickEmojis = ['❤️', '🔥', '👍', '😂', '🙏'];

enum CommunityMenuAction {
  react,
  moreEmojis,
  reply,
  zap,
  copy,
  pin,
  unpin,
  delete
}

typedef CommunityMenuChoice = ({CommunityMenuAction action, String? emoji});

Future<CommunityMenuChoice?> showCommunityMessageMenu({
  required BuildContext context,
  required CommunityMessage message,
  required Rect anchor,
  required String? me,
  required bool isMine,
  required bool isPinned,
  required bool canReact,
  required List<CommunityMenuAction> actions,
  required Future<CommunityMessage?> Function(String id) loadParent,
}) {
  final room = context.read<CommunityRoomCubit>();
  final contentWidth = MediaQuery.sizeOf(context).width;
  return showGeneralDialog<CommunityMenuChoice>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: kTransparent,
    transitionDuration: const Duration(milliseconds: 180),
    transitionBuilder: (_, animation, __, child) =>
        FadeTransition(opacity: animation, child: child),
    pageBuilder: (context, _, __) => BlocProvider.value(
      value: room,
      child: CommunityMessageMenu(
        message: message,
        anchor: anchor,
        contentWidth: contentWidth,
        me: me,
        isMine: isMine,
        isPinned: isPinned,
        canReact: canReact,
        actions: actions,
        loadParent: loadParent,
      ),
    ),
  );
}

class CommunityMessageMenu extends StatelessWidget {
  const CommunityMessageMenu({
    super.key,
    required this.message,
    required this.anchor,
    required this.contentWidth,
    required this.me,
    required this.isMine,
    required this.isPinned,
    required this.canReact,
    required this.actions,
    required this.loadParent,
  });

  static const double _itemHeight = 46;
  static const double _emojiSize = 42;
  static const double _emojiRowHeight = _emojiSize + kDefaultPadding / 2;
  static const double _gap = kDefaultPadding / 2;
  static const double _labelsHeight = kDefaultPadding * 2.75;
  static const double _minBubbleHeight = 60;

  final CommunityMessage message;
  final Rect anchor;
  final double contentWidth;
  final String? me;
  final bool isMine;
  final bool isPinned;
  final bool canReact;
  final List<CommunityMenuAction> actions;
  final Future<CommunityMessage?> Function(String id) loadParent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);
    final safe = media.viewPadding;
    final top = safe.top + _gap;
    final bottom = math.max(safe.bottom, media.viewInsets.bottom) + _gap;
    final available = math.max(0.0, media.size.height - top - bottom);
    final reserved = (canReact ? _emojiRowHeight + _gap : 0) +
        _labelsHeight +
        _gap +
        actions.length * _itemHeight;
    final bubbleHeight = math.max(
      _minBubbleHeight,
      math.min(available - reserved, media.size.height * 0.4),
    );
    final double avatar = isMine ? 0 : communityAvatarIndent;
    final indent = EdgeInsetsDirectional.only(start: avatar);
    final left = safe.left + kDefaultPadding / 1.5;
    final isEnd = isMine == (Directionality.of(context) == TextDirection.ltr);

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.pop(context),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                child: ColoredBox(
                  color: theme.scaffoldBackgroundColor.withValues(alpha: 0.82),
                ),
              ),
            ),
          ),
          Positioned.fill(
            left: left,
            right: safe.right + kDefaultPadding / 1.5,
            top: top,
            bottom: bottom,
            child: CustomSingleChildLayout(
              delegate: _MenuLayout(
                top: anchor.top -
                    top -
                    (canReact ? _emojiRowHeight + _gap : 0) -
                    (isMine ? 0 : kDefaultPadding),
                edge: isEnd
                    ? anchor.right + avatar - left
                    : anchor.left - avatar - left,
                isEnd: isEnd,
              ),
              child: SingleChildScrollView(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.pop(context),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: isMine
                        ? CrossAxisAlignment.end
                        : CrossAxisAlignment.start,
                    children: [
                      if (canReact)
                        Padding(
                          padding: indent.add(
                            const EdgeInsets.only(bottom: _gap),
                          ),
                          child: _emojis(context, theme),
                        ),
                      IgnorePointer(
                        child: MediaQuery(
                          data: media.copyWith(
                            size: Size(contentWidth, media.size.height),
                          ),
                          child: CommunityMessageBody(
                            message: message,
                            me: me,
                            isMine: isMine,
                            isPinned: isPinned,
                            maxBubbleHeight: bubbleHeight,
                            actions: CommunityMessageActions(
                              loadParent: loadParent,
                              onOpenParent: (_) {},
                              onHold: (_, __) {},
                              onReaction: (_, __) {},
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: indent.add(const EdgeInsets.only(top: _gap)),
                        child: _menu(context, theme),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _surface(ThemeData theme) =>
      Color.alphaBlend(theme.cardColor, theme.scaffoldBackgroundColor);

  Widget _emojis(BuildContext context, ThemeData theme) => FittedBox(
        fit: BoxFit.scaleDown,
        child: Container(
          height: _emojiRowHeight,
          padding:
              const EdgeInsets.symmetric(horizontal: kDefaultPadding / 2.5),
          decoration: BoxDecoration(
            color: _surface(theme),
            borderRadius: BorderRadius.circular(300),
            border: Border.all(color: theme.dividerColor, width: 0.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: kDefaultPadding / 5,
            children: [
              for (final emoji in communityQuickEmojis)
                SizedBox.square(
                  dimension: _emojiSize,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    onPressed: () => Navigator.pop<CommunityMenuChoice>(
                      context,
                      (action: CommunityMenuAction.react, emoji: emoji),
                    ),
                    icon: Text(
                      emoji,
                      textScaler: TextScaler.noScaling,
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                ),
              SizedBox.square(
                dimension: _emojiSize,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  tooltip: context.t.more,
                  style: IconButton.styleFrom(
                    backgroundColor: theme.dividerColor.withValues(alpha: 0.4),
                  ),
                  onPressed: () => Navigator.pop<CommunityMenuChoice>(
                    context,
                    (action: CommunityMenuAction.moreEmojis, emoji: null),
                  ),
                  icon: Icon(
                    LucideIcons.plus,
                    size: 19,
                    color: theme.primaryColorDark,
                  ),
                ),
              ),
            ],
          ),
        ),
      );

  Widget _menu(BuildContext context, ThemeData theme) => Container(
        width: kDefaultPadding * 10.5,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: _surface(theme),
          borderRadius: BorderRadius.circular(kDefaultPadding / 1.1),
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(kDefaultPadding / 1.1),
          border: Border.all(color: theme.dividerColor, width: 0.5),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final action in actions)
              _MenuItem(
                action: action,
                height: _itemHeight,
                hasDivider: action != actions.last,
              ),
          ],
        ),
      );
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.action,
    required this.height,
    required this.hasDivider,
  });

  final CommunityMenuAction action;
  final double height;
  final bool hasDivider;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color =
        action == CommunityMenuAction.delete ? kRed : theme.primaryColorDark;
    final (icon, label) = switch (action) {
      CommunityMenuAction.reply => (LucideIcons.reply, context.t.reply),
      CommunityMenuAction.zap => (LucideIcons.zap, context.t.zap),
      CommunityMenuAction.pin => (LucideIcons.pin, context.t.pin),
      CommunityMenuAction.unpin => (LucideIcons.pinOff, context.t.unpin),
      CommunityMenuAction.delete => (LucideIcons.trash2, context.t.delete),
      _ => (LucideIcons.copy, context.t.copyText),
    };

    return InkWell(
      onTap: () => Navigator.pop<CommunityMenuChoice>(
        context,
        (action: action, emoji: null),
      ),
      child: Container(
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: kDefaultPadding / 1.25),
        decoration: hasDivider
            ? BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: theme.dividerColor, width: 0.5),
                ),
              )
            : null,
        child: Row(
          spacing: kDefaultPadding / 1.6,
          children: [
            Icon(icon, size: 18, color: color),
            Expanded(
              child: Text(
                label.capitalizeFirst(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium!.copyWith(color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuLayout extends SingleChildLayoutDelegate {
  const _MenuLayout({
    required this.top,
    required this.edge,
    required this.isEnd,
  });

  final double top;
  final double edge;
  final bool isEnd;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) => Offset(
        (isEnd ? edge - childSize.width : edge)
            .clamp(0, math.max(0, size.width - childSize.width)),
        top.clamp(0, math.max(0, size.height - childSize.height)),
      );

  @override
  bool shouldRelayout(_MenuLayout oldDelegate) =>
      top != oldDelegate.top ||
      edge != oldDelegate.edge ||
      isEnd != oldDelegate.isEnd;
}
