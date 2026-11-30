import 'dart:async';
import 'dart:math';

import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_scroll_shadow/flutter_scroll_shadow.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../common/nostr_features/custom_emojis.dart';
import '../../utils/utils.dart';
import 'custom_emoji_picker.dart';
import 'custom_emoji_text.dart';

class ReactionsBox extends HookWidget {
  const ReactionsBox({
    super.key,
    required this.reactionButtonKey,
    required this.onReact,
    required this.anchor,
    required this.displayOnLeft,
    this.onCustomEmoji,
  });

  final GlobalKey reactionButtonKey;
  final Rect anchor;
  final Function(String) onReact;
  final bool displayOnLeft;
  final ValueChanged<CustomEmoji>? onCustomEmoji;

  @override
  Widget build(BuildContext context) {
    final isReduced = useState(true);
    final recent = useMemoized(() => EmojiPickerUtils().getRecentEmojis());
    final pubkey = onCustomEmoji == null ? null : currentSigner?.getPublicKey();
    final customRecents = useMemoized(
      () => pubkey == null
          ? const <CustomEmoji>[]
          : CustomEmojiRepository.recentEmojis(pubkey).take(3).toList(),
      [pubkey],
    );
    final recents = useFuture(recent).data;
    final media = MediaQuery.of(context);
    final direction = Directionality.of(context);
    final theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final safe = media.viewPadding;
        final keyboard = media.viewInsets;
        const gutter = kDefaultPadding / 2;
        final viewport = Rect.fromLTRB(
          max(safe.left, keyboard.left) + gutter,
          max(safe.top, keyboard.top) + gutter,
          constraints.maxWidth - max(safe.right, keyboard.right) - gutter,
          constraints.maxHeight - max(safe.bottom, keyboard.bottom) - gutter,
        );
        if (viewport.isEmpty) {
          return const SizedBox.shrink();
        }

        final button = reactionButtonKey.currentContext?.findRenderObject();
        final overlay =
            Navigator.of(context).overlay?.context.findRenderObject();
        final buttonRect = button is RenderBox &&
                button.attached &&
                button.hasSize &&
                overlay is RenderBox
            ? button.localToGlobal(Offset.zero, ancestor: overlay) & button.size
            : anchor;
        final bounds = _popupBounds(
          viewport,
          buttonRect,
          expanded: !isReduced.value,
          alignRight: displayOnLeft || direction == TextDirection.rtl,
        );
        final radius = isReduced.value
            ? const StadiumBorder()
            : RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(kDefaultPadding),
              );

        return Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fromRect(
              rect: bounds,
              child: Material(
                color: theme.cardColor,
                elevation: 4,
                clipBehavior: Clip.antiAlias,
                shape: radius.copyWith(
                  side: BorderSide(color: theme.dividerColor, width: 0.5),
                ),
                child: isReduced.value
                    ? _emojisList(recents, isReduced, pubkey, customRecents)
                    : Padding(
                        padding: const EdgeInsets.all(gutter),
                        child: EmojiPickerPanel(
                          pubkey: pubkey,
                          recent: recents,
                          onStandard: (emoji) {
                            onReact(emoji);
                            Navigator.pop(context);
                          },
                          onCustom: onCustomEmoji == null
                              ? null
                              : (emoji) {
                                  onCustomEmoji!(emoji);
                                  Navigator.pop(context);
                                },
                        ),
                      ),
              ),
            ),
          ],
        );
      },
    );
  }

  Rect _popupBounds(
    Rect viewport,
    Rect button, {
    required bool expanded,
    required bool alignRight,
  }) {
    const gap = kDefaultPadding / 4;
    final width = min(viewport.width, kDefaultPadding * 19);
    final height =
        min(viewport.height, kDefaultPadding * (expanded ? 18 : 2.5));
    final above = (button.top - gap).clamp(viewport.top, viewport.bottom);
    final below = (button.bottom + gap).clamp(viewport.top, viewport.bottom);
    final aboveSpace = above - viewport.top;
    final belowSpace = viewport.bottom - below;
    final left = (alignRight ? button.right - width : button.left)
        .clamp(viewport.left, viewport.right - width);

    if (belowSpace >= height) {
      return Rect.fromLTWH(left, below, width, height);
    }
    if (aboveSpace >= height) {
      return Rect.fromLTWH(left, above - height, width, height);
    }

    final bestSpace = max(aboveSpace, belowSpace);
    if (expanded && bestSpace >= min(height, kDefaultPadding * 11)) {
      final top = belowSpace >= aboveSpace ? below : viewport.top;
      return Rect.fromLTWH(left, top, width, bestSpace);
    }

    return Rect.fromLTWH(left, viewport.center.dy - height / 2, width, height);
  }

  Builder _emojisList(
    List<RecentEmoji>? ems,
    ValueNotifier<bool> isReduced,
    String? pubkey,
    List<CustomEmoji> customRecents,
  ) {
    return Builder(
      builder: (context) {
        final theme = Theme.of(context);
        final emojis =
            const Config().emojiSet!(Localizations.localeOf(context));
        final reactions = ems == null || ems.isEmpty
            ? emojis.first.emoji.map((emoji) => emoji.emoji).toList()
            : ems.map((entry) => entry.emoji.emoji).toList();
        const edge = kDefaultPadding / 4;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: edge),
          child: Row(
            children: [
              Expanded(
                child: ScrollShadow(
                  color: theme.cardColor,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemExtent: kDefaultPadding * 2,
                    itemCount: customRecents.length + reactions.length,
                    itemBuilder: (context, index) {
                      if (index < customRecents.length) {
                        final emoji = customRecents[index];
                        return IconButton(
                          tooltip: emoji.token,
                          padding: EdgeInsets.zero,
                          icon: CustomEmojiImage(emoji,
                              size: 24, showFallback: false),
                          onPressed: () {
                            unawaited(CustomEmojiRepository.recordRecent(
                                pubkey!, emoji));
                            onCustomEmoji!(emoji);
                            Navigator.pop(context);
                          },
                        );
                      }
                      final reaction = reactions[index - customRecents.length];
                      return IconButton(
                        padding: EdgeInsets.zero,
                        icon: Text(reaction,
                            style: const TextStyle(fontSize: 24)),
                        onPressed: () {
                          onReact(reaction);
                          Navigator.pop(context);
                        },
                      );
                    },
                  ),
                ),
              ),
              const VerticalDivider(width: edge, indent: edge, endIndent: edge),
              IconButton(
                tooltip: context.t.more,
                icon: const Icon(LucideIcons.plus, size: 20),
                onPressed: () => isReduced.value = false,
              ),
            ],
          ),
        );
      },
    );
  }
}
