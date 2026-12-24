import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pull_down_button/pull_down_button.dart';

import '../../../common/media_handler/media_handler.dart';
import '../../../common/nostr_features/custom_emojis.dart';
import '../../../utils/utils.dart';
import '../../widgets/custom_emoji_picker.dart';
import '../../widgets/fluid_pull_down_button.dart';
import 'chat/community_composer_controller.dart';
import 'chat/community_mention_list.dart';
import 'community_common.dart';

double communityBottomInset(BuildContext context) => math.max(
      MediaQuery.viewInsetsOf(context).bottom,
      MediaQuery.paddingOf(context).bottom,
    );

typedef CommunityComposerAction = ({
  IconData icon,
  String label,
  VoidCallback onTap,
});

class CommunityComposer extends StatefulWidget {
  const CommunityComposer({
    super.key,
    required this.hint,
    required this.onSend,
    this.header,
    this.focusNode,
    this.actions = const [],
  });

  final List<CommunityComposerAction> actions;
  final String hint;
  final Future<bool> Function(String text, List<List<String>> extraTags) onSend;
  final Widget? header;
  final FocusNode? focusNode;

  @override
  State<CommunityComposer> createState() => _CommunityComposerState();
}

class _CommunityComposerState extends State<CommunityComposer> {
  static const double _height = 46;

  late final Object _draftId =
      ('community-composer', widget.key, widget.hint);
  late final PageStorageBucket? _drafts = PageStorage.maybeOf(context);
  late final CommunityComposerController _controller =
      CommunityComposerController(
    _drafts?.readState(context, identifier: _draftId) as CommunityDraft?,
  );
  late final FocusNode _ownFocus = FocusNode();
  final ValueNotifier<double?> _upload = ValueNotifier(null);
  final GlobalKey<CommunityMentionListState> _mentions = GlobalKey();

  FocusNode get _focus => widget.focusNode ?? _ownFocus;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_saveDraft);
  }

  @override
  void dispose() {
    _controller.dispose();
    _ownFocus.dispose();
    _upload.dispose();
    super.dispose();
  }

  void _saveDraft() => _drafts?.writeState(
        context,
        _controller.draft,
        identifier: _draftId,
      );

  Future<void> _pickEmoji() async {
    final choice = await showEmojiPicker(context);
    if (choice == null || !mounted) {
      return;
    }
    final custom = choice.custom;
    if (custom == null) {
      insertEmoji(_controller, choice.text);
    } else {
      _controller.addEmoji(custom);
      insertCustomEmoji(_controller, custom);
    }
    _focus.requestFocus();
  }

  Future<void> _pickMedia() async {
    if (_upload.value != null) {
      return;
    }
    final file = await MediaHandler.selectMedia(MediaType.gallery);
    if (file == null || !mounted) {
      return;
    }
    _upload.value = 0;
    final result = await MediaHandler.uploadMediaWithData(
      file,
      onSendProgress: (sent, total) {
        if (mounted && total > 0) {
          _upload.value = (sent / total).clamp(0, 1);
        }
      },
    );
    if (!mounted) {
      return;
    }
    _upload.value = null;
    final url = result['url'] ?? '';
    if (url.isNotEmpty) {
      _insertUrl(url);
    }
  }

  void _insertUrl(String url) {
    final selection = _controller.selection;
    final text = _controller.text;
    final start = selection.isValid ? selection.start : text.length;
    final needsSpace =
        start > 0 && !RegExp(r'\s').hasMatch(text.substring(start - 1, start));
    insertEmoji(_controller, '${needsSpace ? ' ' : ''}$url ');
  }

  Iterable<CustomEmoji> get _knownEmojis {
    final pubkey = currentSigner?.getPublicKey();
    final library = pubkey == null || !_controller.text.contains(':')
        ? null
        : CustomEmojiRepository.cachedLibrary(pubkey);
    return library == null
        ? const []
        : CustomEmojiRepository.loadedEmojis(library);
  }

  Future<void> _send() async {
    final text = _controller.rawText.trim();
    if (text.isEmpty || _upload.value != null) {
      return;
    }
    final draft = _controller.draft;
    final tags = _controller.emojiTags(_knownEmojis);
    final sending = widget.onSend(text, tags);
    _controller.reset();

    var isSent = false;
    try {
      isSent = await sending;
    } catch (_) {}
    if (!isSent && mounted) {
      _controller.restore(draft);
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    final isEnter = event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter;
    final keyboard = HardwareKeyboard.instance;
    final composing = _controller.value.composing;
    if (!isDesktopPlatform ||
        !isEnter ||
        event is KeyUpEvent ||
        keyboard.isShiftPressed ||
        keyboard.isAltPressed ||
        (composing.isValid && !composing.isCollapsed)) {
      return KeyEventResult.ignored;
    }
    if (event is KeyDownEvent &&
        !(_mentions.currentState?.selectFirst() ?? false)) {
      unawaited(_send());
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    _controller.mentionColor = theme.primaryColor;

    return Container(
      padding: EdgeInsets.only(
        left: communitySideInset(context, min: kDefaultPadding / 1.6),
        right: communitySideInset(context, min: kDefaultPadding / 1.6),
        top: kDefaultPadding / 2,
        bottom: kDefaultPadding / 2 + communityBottomInset(context),
      ),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(
          top: BorderSide(color: theme.dividerColor, width: 0.5),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ValueListenableBuilder(
            valueListenable: _controller,
            builder: (context, _, __) {
              final query = _controller.mentionQuery;
              return query == null
                  ? const SizedBox.shrink()
                  : CommunityMentionList(
                      key: _mentions,
                      query: query,
                      onSelected: (person) => _controller.addMention(
                        name: person.getName(),
                        pubkey: person.pubkey,
                      ),
                    );
            },
          ),
          if (widget.header != null)
            Padding(
              padding: const EdgeInsets.only(bottom: kDefaultPadding / 2.5),
              child: widget.header,
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: kDefaultPadding / 2.5,
            children: [
              if (widget.actions.isNotEmpty) _menuButton(theme),
              Expanded(child: _field(context, theme)),
              _sendButton(context, theme),
            ],
          ),
        ],
      ),
    );
  }

  Widget _menuButton(ThemeData theme) => FluidPullDownButton(
        routeTheme: PullDownMenuRouteTheme(backgroundColor: theme.cardColor),
        animationBuilder: (context, state, child) => child,
        itemBuilder: (context) => [
          _menuItem(
            theme,
            (
              icon: LucideIcons.image,
              label: context.t.cmPstMedia,
              onTap: () => unawaited(_pickMedia()),
            ),
          ),
          for (final action in widget.actions) _menuItem(theme, action),
        ],
        buttonBuilder: (context, showMenu) => SizedBox.square(
          dimension: _height,
          child: IconButton(
            tooltip: context.t.cmPstAdd,
            onPressed: showMenu,
            style: IconButton.styleFrom(
              shape: const CircleBorder(),
              backgroundColor: theme.cardColor,
              side: BorderSide(color: theme.dividerColor, width: 0.5),
            ),
            icon: Icon(
              LucideIcons.plus,
              size: 20,
              color: theme.primaryColorDark,
            ),
          ),
        ),
      );

  PullDownMenuItem _menuItem(
    ThemeData theme,
    CommunityComposerAction action,
  ) =>
      PullDownMenuItem(
        title: action.label,
        onTap: action.onTap,
        itemTheme: PullDownMenuItemTheme(textStyle: theme.textTheme.labelLarge),
        iconWidget: Icon(action.icon, size: 18, color: theme.primaryColorDark),
      );

  Widget _field(BuildContext context, ThemeData theme) => Container(
        constraints: const BoxConstraints(minHeight: _height),
        padding: const EdgeInsetsDirectional.only(
          start: kDefaultPadding / 1.4,
          end: kDefaultPadding / 5,
        ),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(_height / 2),
          border: Border.all(color: theme.dividerColor, width: 0.5),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Focus(
                canRequestFocus: false,
                skipTraversal: true,
                onKeyEvent: _onKey,
                child: TextField(
                  controller: _controller,
                  focusNode: _focus,
                  minLines: 1,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  keyboardType: TextInputType.multiline,
                  style: theme.textTheme.bodyMedium,
                  decoration: InputDecoration(
                    isDense: true,
                    filled: false,
                    hintText: widget.hint,
                    hintMaxLines: 1,
                    hintStyle: theme.textTheme.bodyMedium!.copyWith(
                      color: theme.highlightColor,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: kDefaultPadding / 1.7,
                    ),
                  ),
                ),
              ),
            ),
            _iconButton(theme, LucideIcons.smile, _pickEmoji),
            ValueListenableBuilder(
              valueListenable: _upload,
              builder: (context, progress, _) => progress == null
                  ? _iconButton(theme, LucideIcons.image, _pickMedia)
                  : _uploading(theme, progress),
            ),
          ],
        ),
      );

  Widget _iconButton(ThemeData theme, IconData icon, VoidCallback onPressed) =>
      SizedBox(
        width: 38,
        height: _height - 1,
        child: IconButton(
          padding: EdgeInsets.zero,
          onPressed: onPressed,
          icon: Icon(icon, size: 20, color: theme.highlightColor),
        ),
      );

  Widget _uploading(ThemeData theme, double progress) => SizedBox(
        width: 38,
        height: _height - 1,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SpinKitCircle(color: theme.primaryColor, size: 18),
            Text(
              '${(progress * 100).round()}%',
              textScaler: TextScaler.noScaling,
              style: theme.textTheme.labelSmall!.copyWith(
                color: theme.highlightColor,
              ),
            ),
          ],
        ),
      );

  Widget _sendButton(BuildContext context, ThemeData theme) =>
      ListenableBuilder(
        listenable: Listenable.merge([_controller, _upload]),
        builder: (context, _) {
          final canSend =
              _controller.text.trim().isNotEmpty && _upload.value == null;
          return SizedBox.square(
            dimension: _height,
            child: IconButton(
              tooltip: context.t.send,
              onPressed: canSend ? _send : null,
              style: IconButton.styleFrom(
                shape: const CircleBorder(),
                backgroundColor: theme.primaryColor,
                disabledBackgroundColor:
                    theme.primaryColor.withValues(alpha: 0.4),
              ),
              icon: const Icon(LucideIcons.send, size: 19, color: kWhite),
            ),
          );
        },
      );
}
