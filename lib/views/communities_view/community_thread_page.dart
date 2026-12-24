import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../logic/community_room_cubit/community_room_cubit.dart';
import '../../logic/community_thread_cubit/community_thread_cubit.dart';
import '../../models/community_models.dart';
import '../../utils/utils.dart';
import '../widgets/buttons_containers_widgets.dart';
import '../widgets/data_providers.dart';
import '../widgets/fluid_scaffold.dart';
import '../widgets/profile_picture.dart';
import 'widgets/community_common.dart';
import 'widgets/community_composer.dart';
import 'widgets/threads/community_thread_actions.dart';
import 'widgets/threads/community_thread_helpers.dart';
import 'widgets/threads/community_thread_reactions.dart';
import 'widgets/threads/community_thread_reply.dart';
import 'widgets/threads/community_thread_text.dart';

class CommunityThreadPage extends StatelessWidget {
  const CommunityThreadPage({super.key, required this.thread});

  final Event thread;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (context) => CommunityThreadCubit(
          groupId: context.read<CommunityRoomCubit>().groupId,
          thread: thread,
        ),
        child: BlocListener<CommunityRoomCubit, CommunityRoomState>(
          listenWhen: (previous, current) =>
              !previous.canRead && current.canRead,
          listener: (context, _) => context.read<CommunityThreadCubit>().load(),
          child: const _ThreadView(),
        ),
      );
}

class _ThreadView extends HookWidget {
  const _ThreadView();

  @override
  Widget build(BuildContext context) {
    final scrollController = useScrollController();
    final isDeleting = useState(false);
    final state = context.watch<CommunityThreadCubit>().state;
    final (name, canReply, canReact) =
        context.select<CommunityRoomCubit, (String, bool, bool)>(
      (cubit) => (
        cubit.state.name,
        cubit.state.isMember && cubit.state.canPost(EventKind.COMMENT),
        cubit.state.canPost(EventKind.REACTION),
      ),
    );

    void react(Event target, String emoji, {String? code, String? url}) =>
        _react(context, target, emoji, code: code, url: url);

    void showActions(Event event) => showCommunityThreadActions(
          context,
          text: event.kind == EventKind.THREAD
              ? [
                  if (communityThreadHasTitle(event))
                    communityThreadTitle(event),
                  if (event.content.isNotEmpty) event.content,
                ].join('\n\n')
              : event.content,
          canReact: canReact,
          isThread: event.kind == EventKind.THREAD,
          canDelete: context
              .read<CommunityRoomCubit>()
              .state
              .canDelete(currentSigner?.getPublicKey(), event),
          onReact: (choice) => react(
            event,
            choice.text,
            code: choice.custom?.shortcode,
            url: choice.custom?.image,
          ),
          onDelete: () => _delete(context, event, isDeleting),
        );

    Future<bool> send(String text, List<List<String>> extraTags) async {
      final result = await context
          .read<CommunityThreadCubit>()
          .reply(text, extraTags: extraTags);
      if (!context.mounted) {
        return result.isAccepted;
      }
      final isSent = showCommunitySendError(context, result);
      if (isSent) {
        _scrollToEnd(scrollController);
      }
      return isSent;
    }

    return FluidScaffold(
      title: context.t.cmThread,
      description: name,
      actions: [
        if (isDesktopPlatform && !state.isDeleted)
          AppIconButton(
            icon: LucideIcons.refreshCw,
            onClicked: () {
              if (!state.isLoading) {
                unawaited(context.read<CommunityThreadCubit>().load());
              }
            },
          ),
        if (!state.isDeleted)
          AppIconButton(
            icon: LucideIcons.ellipsis,
            onClicked: () => showActions(state.thread.event),
          ),
        if (!isFluid()) const SizedBox(width: kDefaultPadding / 2),
      ],
      body: SafeArea(
        top: false,
        child: state.isDeleted
            ? CommunityNotice(
                icon: LucideIcons.messageCircleOff,
                title: context.t.cmMessageGone,
              )
            : Column(
                children: [
                  Expanded(
                    child: _list(
                      context,
                      state,
                      scrollController,
                      canReact ? react : null,
                      showActions,
                    ),
                  ),
                  if (canReply)
                    CommunityComposer(
                      hint: context.t.cmReplyToThread,
                      onSend: send,
                    ),
                ],
              ),
      ),
    );
  }

  Widget _list(
    BuildContext context,
    CommunityThreadState state,
    ScrollController scrollController,
    void Function(Event target, String emoji, {String? code, String? url})?
        onReact,
    ValueChanged<Event> onHold,
  ) {
    final me = currentSigner?.getPublicKey();

    ValueChanged<CommunityReaction>? reactTo(Event event) => onReact == null
        ? null
        : (reaction) => onReact(
              event,
              reaction.emoji,
              code: reaction.url == null
                  ? null
                  : reaction.emoji.replaceAll(':', ''),
              url: reaction.url,
            );

    return RefreshIndicator(
      onRefresh: context.read<CommunityThreadCubit>().load,
      color: Theme.of(context).primaryColorDark,
      edgeOffset: fluidScaffoldTopInset(context),
      child: ListView.separated(
        controller: scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(
          communitySideInset(context),
          kDefaultPadding / 1.5 + fluidScaffoldTopInset(context),
          communitySideInset(context),
          kDefaultPadding,
        ),
        itemCount: state.replies.length + 2,
        separatorBuilder: (_, __) =>
            const SizedBox(height: kDefaultPadding / 1.5),
        itemBuilder: (context, index) {
          if (index == 0) {
            return _ThreadHeader(
              thread: state.thread,
              me: me,
              onReact: reactTo(state.thread.event),
            );
          }
          if (index == 1) {
            return _RepliesDivider(state: state);
          }
          final reply = state.replies[index - 2];
          return CommunityThreadReply(
            key: ValueKey(reply.event.id),
            reply: reply,
            me: me,
            onHold: () => onHold(reply.event),
            onReact: reactTo(reply.event),
          );
        },
      ),
    );
  }

  static void _scrollToEnd(ScrollController controller) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (controller.hasClients) {
        controller.animateTo(
          controller.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  static Future<void> _react(
    BuildContext context,
    Event target,
    String emoji, {
    String? code,
    String? url,
  }) async {
    final result = await context.read<CommunityThreadCubit>().react(
          target,
          emoji,
          emojiCode: code,
          emojiUrl: url,
        );
    if (context.mounted) {
      showCommunitySendError(context, result);
    }
  }

  static Future<void> _delete(
    BuildContext context,
    Event event,
    ValueNotifier<bool> isDeleting,
  ) async {
    if (isDeleting.value) {
      return;
    }
    isDeleting.value = true;
    final result = await context.read<CommunityThreadCubit>().delete(event);
    if (!context.mounted) {
      return;
    }
    isDeleting.value = false;
    if (showCommunitySendError(context, result) &&
        event.kind == EventKind.THREAD) {
      Navigator.pop(context, true);
    }
  }
}

class _ThreadHeader extends StatelessWidget {
  const _ThreadHeader({
    required this.thread,
    required this.me,
    required this.onReact,
  });

  final CommunityMessage thread;
  final String? me;
  final ValueChanged<CommunityReaction>? onReact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final event = thread.event;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MetadataProvider(
          key: ValueKey(event.pubkey),
          pubkey: event.pubkey,
          child: (metadata, _) => Row(
            spacing: kDefaultPadding / 2,
            children: [
              ProfilePicture2(
                size: 38,
                image: metadata.picture,
                pubkey: event.pubkey,
                padding: 0,
                strokeWidth: 0,
                strokeColor: kTransparent,
                onClicked: () => openProfileFastAccess(
                  context: context,
                  pubkey: event.pubkey,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      metadata.getName(),
                      style: theme.textTheme.titleSmall!.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      StringUtil.formatTimeDifference(thread.date),
                      style: theme.textTheme.labelMedium!.copyWith(
                        color: theme.highlightColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (communityThreadHasTitle(event)) ...[
          const SizedBox(height: kDefaultPadding / 1.5),
          Text(
            communityThreadTitle(event),
            style: theme.textTheme.titleLarge!.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        if (event.content.trim().isNotEmpty) ...[
          const SizedBox(height: kDefaultPadding / 2.5),
          CommunityThreadText(event: event),
        ],
        if (thread.reactions.isNotEmpty) ...[
          const SizedBox(height: kDefaultPadding / 2),
          CommunityThreadReactions(
            reactions: thread.reactions,
            me: me,
            onReact: onReact,
          ),
        ],
      ],
    );
  }
}

class _RepliesDivider extends StatelessWidget {
  const _RepliesDivider({required this.state});

  final CommunityThreadState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = state.replies.length;

    return Column(
      children: [
        Row(
          spacing: kDefaultPadding / 2,
          children: [
            const Expanded(child: Divider(thickness: 0.5)),
            if (state.isLoading && count == 0)
              SpinKitCircle(color: theme.primaryColorDark, size: 20)
            else
              Text(
                count == 1
                    ? context.t.cmOneReply
                    : context.t.cmRepliesCount(number: '$count'),
                style: theme.textTheme.labelMedium!.copyWith(
                  color: theme.highlightColor,
                ),
              ),
            const Expanded(child: Divider(thickness: 0.5)),
          ],
        ),
        if (state.hasFailed)
          CommunityNotice(
            icon: LucideIcons.wifiOff,
            title: context.t.cmRelayOffline,
            actionLabel: context.t.tryAgain,
            onAction: context.read<CommunityThreadCubit>().load,
          ),
      ],
    );
  }
}
