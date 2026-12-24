import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../../logic/community_room_cubit/community_room_cubit.dart';
import '../../../models/app_models/diverse_functions.dart';
import '../../../models/community_models.dart';
import '../../../utils/bot_toast_util.dart';
import '../../../utils/utils.dart';
import '../../wallet_view/send_zaps_view/send_zaps_view.dart';
import '../../widgets/custom_emoji_picker.dart';
import '../../widgets/data_providers.dart';
import '../../widgets/fluid_sheet.dart';
import '../../widgets/response_snackbar.dart';
import 'chat/community_chat_list.dart';
import 'chat/community_message_menu.dart';
import 'chat/community_message_tile.dart';
import 'chat/community_pinned_bar.dart';
import 'chat/community_preview_text.dart';
import 'community_common.dart';
import 'community_composer.dart';
import 'posts/community_post_helpers.dart';
import 'posts/community_post_sheets.dart';

class CommunityChatTab extends StatefulWidget {
  const CommunityChatTab({super.key, this.topInset = 0});

  final double topInset;

  @override
  State<CommunityChatTab> createState() => _CommunityChatTabState();
}

class _CommunityChatTabState extends State<CommunityChatTab>
    with AutomaticKeepAliveClientMixin {
  static final Set<int> _postKinds = {
    ...communityMessageKinds,
  }..remove(EventKind.CHAT_MESSAGE);

  final GlobalKey<CommunityChatListState> _list = GlobalKey();
  final ValueNotifier<CommunityMessage?> _replyTo = ValueNotifier(null);
  final FocusNode _focus = FocusNode();
  final Map<String, Future<CommunityMessage?>> _parents = {};
  final Set<String> _reacting = {};

  late final CommunityMessageActions _actions = CommunityMessageActions(
    loadParent: _loadParent,
    onOpenParent: _openMessage,
    onHold: _showMenu,
    onReaction: _onReaction,
  );

  CommunityRoomCubit get _cubit => context.read<CommunityRoomCubit>();

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _replyTo.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<CommunityMessage?> _loadParent(String id) =>
      _parents[id] ??= _cubit.loadMessage(id).then((message) {
        if (message == null) {
          _parents.remove(id);
          return null;
        }
        return isUserMuted(message.event.pubkey) ? null : message;
      });

  void _openMessage(String id) =>
      unawaited(_list.currentState?.openMessage(id) ?? Future.value());

  void _openPinned(Event event) {
    final isInChat = _cubit.state.messages.any((m) => m.event.id == event.id);
    if (isInChat || !_postKinds.contains(event.kind)) {
      _openMessage(event.id);
    } else {
      showCommunityPost(context, _cubit, event);
    }
  }

  Future<void> _create(Widget sheet) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final created = await showNewCommunityPost(context, sheet);
    if (created != null && mounted) {
      _list.currentState?.scrollToNewest();
    }
  }

  void _onReaction(CommunityMessage message, CommunityReaction reaction) {
    final url = reaction.url;
    unawaited(
      _react(
        message.event,
        reaction.emoji,
        code: url == null ? null : reaction.emoji.replaceAll(':', ''),
        url: url,
      ),
    );
  }

  Future<void> _react(
    Event event,
    String emoji, {
    String? code,
    String? url,
  }) async {
    final key = '${event.id} $emoji';
    if (!_cubit.state.canPost(EventKind.REACTION) || !_reacting.add(key)) {
      return;
    }
    try {
      await _run(
        () => _cubit.react(event, emoji, emojiCode: code, emojiUrl: url),
      );
    } finally {
      _reacting.remove(key);
    }
  }

  Future<void> _run(Future<bool> Function() action) async {
    final isDone = await action();
    if (!isDone && mounted) {
      BotToastUtils.showError(context.t.cmActionFailed);
    }
  }

  Future<void> _showMenu(CommunityMessage message, Rect anchor) async {
    final state = _cubit.state;
    final event = message.event;
    final me = currentSigner?.getPublicKey();
    final isMine = event.pubkey == me;
    final isPinned = state.isPinned(event);
    final author = metadataCubit.getMemoryMetadata(event.pubkey);
    final canZap = !isMine &&
        author != null &&
        (author.lud16.isNotEmpty || author.lud06.isNotEmpty);

    FocusManager.instance.primaryFocus?.unfocus();
    final choice = await showCommunityMessageMenu(
      context: context,
      message: message,
      anchor: anchor,
      me: me,
      isMine: isMine,
      isPinned: isPinned,
      canReact: state.canPost(EventKind.REACTION),
      loadParent: _loadParent,
      actions: [
        if (state.canPost(EventKind.CHAT_MESSAGE)) CommunityMenuAction.reply,
        if (canZap) CommunityMenuAction.zap,
        CommunityMenuAction.copy,
        if (state.canPin(me))
          isPinned ? CommunityMenuAction.unpin : CommunityMenuAction.pin,
        if (state.canDelete(me, event)) CommunityMenuAction.delete,
      ],
    );
    if (choice == null || !mounted) {
      return;
    }

    switch (choice.action) {
      case CommunityMenuAction.react:
        await _react(event, choice.emoji!);
      case CommunityMenuAction.moreEmojis:
        await _pickReaction(event);
      case CommunityMenuAction.reply:
        _replyTo.value = message;
        _focus.requestFocus();
      case CommunityMenuAction.zap:
        _zap(event);
      case CommunityMenuAction.copy:
        copyCommunityText(
          context,
          event.kind == EventKind.CHAT_MESSAGE
              ? message.text
              : communityTitleOf(event),
        );
      case CommunityMenuAction.pin:
        await _run(() => _cubit.setPinned(event, isPinned: true));
      case CommunityMenuAction.unpin:
        await _run(() => _cubit.setPinned(event, isPinned: false));
      case CommunityMenuAction.delete:
        _confirmDelete(event);
    }
  }

  Future<void> _pickReaction(Event event) async {
    final choice = await showEmojiPicker(context);
    if (choice != null && mounted) {
      await _react(
        event,
        choice.text,
        code: choice.custom?.shortcode,
        url: choice.custom?.image,
      );
    }
  }

  void _zap(Event event) {
    final goal = event.kind == EventKind.ZAP_GOAL
        ? _cubit.goals.goalOf(event)
        : null;
    if (goal != null && !goal.closed) {
      contributeToCommunityGoal(context, goal);
      return;
    }
    final pin = CommunityRoomState.pinOf(event);
    final isPrivate = _cubit.state.info?.isPrivate ?? false;
    doIfCanSign(
      context: context,
      func: () => showAppModalSheet(
        context: context,
        builder: (_) => MetadataProvider(
          pubkey: event.pubkey,
          child: (metadata, _) => SendZapsView(
            metadata: metadata,
            isZapSplit: false,
            zapSplits: const [],
            eventId: isPrivate ? null : event.id,
            aTag: !isPrivate && pin.isAddress ? pin.value : null,
            receiptRelays: goal?.relays ?? const [],
          ),
        ),
      ),
    );
  }

  void _confirmDelete(Event event) => showCupertinoDeletionDialogue(
        context: context,
        title: context.t.cmDeleteTitle,
        description: context.t.cmDeleteDesc,
        buttonText: context.t.delete.capitalizeFirst(),
        onDelete: () {
          Navigator.of(context, rootNavigator: true).pop();
          unawaited(_run(() => _cubit.deleteMessage(event)));
        },
      );

  Future<bool> _send(String text, List<List<String>> extraTags) async {
    unawaited(
      _cubit.send(text, parent: _replyTo.value, extraTags: extraTags),
    );
    _replyTo.value = null;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return Column(
      children: [
        Expanded(
          child: BlocSelector<CommunityRoomCubit, CommunityRoomState, bool>(
            selector: (state) => state.activePins(DateTime.now()).isNotEmpty,
            builder: (context, hasPins) => Stack(
              children: [
                Positioned.fill(
                  child: CommunityChatList(
                    key: _list,
                    actions: _actions,
                    topInset: widget.topInset +
                        (hasPins ? CommunityPinnedItem.height : 0),
                  ),
                ),
                Positioned(
                  top: widget.topInset,
                  left: communitySideInset(context),
                  right: communitySideInset(context),
                  child: CommunityPinnedBar(onOpen: _openPinned),
                ),
              ],
            ),
          ),
        ),
        BlocBuilder<CommunityRoomCubit, CommunityRoomState>(
          buildWhen: (previous, current) =>
              previous.membership != current.membership ||
              previous.info != current.info,
          builder: (context, state) => switch ((
            state.isMember,
            state.canPost(EventKind.CHAT_MESSAGE),
          )) {
            (false, _) => const SizedBox.shrink(),
            (true, false) => const _NoPosting(),
            (true, true) => ValueListenableBuilder(
                valueListenable: _replyTo,
                builder: (context, parent, _) => CommunityComposer(
                  hint: context.t.message,
                  focusNode: _focus,
                  onSend: _send,
                  actions: communityPostActions(
                    context,
                    state,
                    onOpen: (sheet) => unawaited(_create(sheet(_cubit))),
                  ),
                  header: parent == null
                      ? null
                      : _ReplyHeader(
                          parent: parent,
                          onClose: () => _replyTo.value = null,
                        ),
                ),
              ),
          },
        ),
      ],
    );
  }
}

class _NoPosting extends StatelessWidget {
  const _NoPosting();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(
        left: kDefaultPadding,
        right: kDefaultPadding,
        top: kDefaultPadding / 1.5,
        bottom: kDefaultPadding / 1.5 + communityBottomInset(context),
      ),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: theme.dividerColor, width: 0.5),
        ),
      ),
      child: Text(
        context.t.cmNoPosting,
        textAlign: TextAlign.center,
        style: theme.textTheme.labelLarge!.copyWith(
          color: theme.highlightColor,
        ),
      ),
    );
  }
}

class _ReplyHeader extends StatelessWidget {
  const _ReplyHeader({required this.parent, required this.onClose});

  final CommunityMessage parent;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      spacing: kDefaultPadding / 2,
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsetsDirectional.only(
              start: kDefaultPadding / 2.5,
            ),
            decoration: BoxDecoration(
              border: BorderDirectional(
                start: BorderSide(color: theme.primaryColor, width: 2),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MetadataProvider(
                  pubkey: parent.event.pubkey,
                  child: (metadata, _) => Text(
                    context.t.cmReplyingTo(name: metadata.getName()),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge!.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                CommunityPreviewText.ofMessage(
                  parent,
                  style: theme.textTheme.labelLarge!.copyWith(
                    color: theme.highlightColor,
                  ),
                ),
              ],
            ),
          ),
        ),
        IconButton(
          tooltip: context.t.close.capitalizeFirst(),
          visualDensity: VisualDensity.compact,
          onPressed: onClose,
          icon: Icon(LucideIcons.x, size: 18, color: theme.highlightColor),
        ),
      ],
    );
  }
}
