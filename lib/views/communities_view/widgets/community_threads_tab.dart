import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../../logic/community_room_cubit/community_room_cubit.dart';
import '../../../logic/community_threads_cubit/community_threads_cubit.dart';
import '../../../routes/navigator.dart';
import '../../../utils/utils.dart';
import '../community_thread_page.dart';
import '../new_community_thread_page.dart';
import 'community_common.dart';
import 'threads/community_thread_card.dart';

class CommunityThreadsTab extends HookWidget {
  const CommunityThreadsTab({super.key, this.topInset = 0});

  final double topInset;

  @override
  Widget build(BuildContext context) {
    useAutomaticKeepAlive();

    return BlocProvider(
      create: (context) => CommunityThreadsCubit(
        groupId: context.read<CommunityRoomCubit>().groupId,
      ),
      child: BlocListener<CommunityRoomCubit, CommunityRoomState>(
        listenWhen: (previous, current) =>
            !previous.canRead && current.canRead,
        listener: (context, _) => context.read<CommunityThreadsCubit>().load(),
        child: _Threads(topInset: topInset),
      ),
    );
  }
}

class _Threads extends StatelessWidget {
  const _Threads({required this.topInset});

  final double topInset;

  @override
  Widget build(BuildContext context) {
    final canPost = context.select<CommunityRoomCubit, bool>(
      (cubit) => cubit.state.canPost(EventKind.THREAD),
    );
    final bottom = MediaQuery.paddingOf(context).bottom + kDefaultPadding;

    return Stack(
      children: [
        Positioned.fill(
          child: BlocBuilder<CommunityThreadsCubit, CommunityThreadsState>(
            builder: (context, state) => RefreshIndicator(
              onRefresh: context.read<CommunityThreadsCubit>().load,
              color: Theme.of(context).primaryColorDark,
              edgeOffset: topInset,
              child: _content(
                context,
                state,
                bottom: bottom + (canPost ? kDefaultPadding * 3.5 : 0),
              ),
            ),
          ),
        ),
        if (canPost)
          PositionedDirectional(
            end: kDefaultPadding,
            bottom: bottom,
            child: TextButton.icon(
              onPressed: () => _create(context),
              icon: const Icon(LucideIcons.plus, size: 20),
              label: Text(context.t.cmNewThread),
              style: communityPrimaryButtonStyle(context).copyWith(
                shape: const WidgetStatePropertyAll(StadiumBorder()),
                padding: const WidgetStatePropertyAll(
                  EdgeInsets.symmetric(
                    horizontal: kDefaultPadding,
                    vertical: kDefaultPadding / 1.5,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _content(
    BuildContext context,
    CommunityThreadsState state, {
    required double bottom,
  }) {
    if (state.threads.isEmpty && !state.hasOlder) {
      return CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: _placeholder(context, state),
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        kDefaultPadding / 1.5,
        topInset,
        kDefaultPadding / 1.5,
        bottom,
      ),
      itemCount: state.threads.length + (state.hasOlder ? 1 : 0),
      separatorBuilder: (_, __) => const SizedBox(height: kDefaultPadding / 2),
      itemBuilder: (context, index) {
        final cubit = context.read<CommunityThreadsCubit>();
        if (index == state.threads.length) {
          return _OlderThreads(state: state, onLoad: cubit.loadOlder);
        }
        final thread = state.threads[index];
        return CommunityThreadCard(
          key: ValueKey(thread.event.id),
          thread: thread,
          replyCount: state.replyCounts[thread.event.id],
          onShown: () => cubit.requestCount(thread.event.id),
          onTap: () => _open(context, thread.event),
        );
      },
    );
  }

  Widget _placeholder(BuildContext context, CommunityThreadsState state) {
    if (state.isLoading) {
      return Center(
        child: SpinKitCircle(
          color: Theme.of(context).primaryColorDark,
          size: 32,
        ),
      );
    }
    if (state.hasFailed) {
      return CommunityNotice(
        icon: LucideIcons.wifiOff,
        title: context.t.cmRelayOffline,
        actionLabel: context.t.tryAgain,
        onAction: context.read<CommunityThreadsCubit>().load,
      );
    }
    return CommunityNotice(
      icon: LucideIcons.messagesSquare,
      title: context.t.cmNoThreads,
    );
  }

  Future<void> _create(BuildContext context) async {
    final room = context.read<CommunityRoomCubit>();
    final threads = context.read<CommunityThreadsCubit>();
    final created = await YNavigator.pushPage<Event>(
      context,
      (_) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: room),
          BlocProvider.value(value: threads),
        ],
        child: const NewCommunityThreadPage(),
      ),
    );
    if (created != null && context.mounted) {
      await _open(context, created);
    }
  }

  Future<void> _open(BuildContext context, Event thread) async {
    final room = context.read<CommunityRoomCubit>();
    final threads = context.read<CommunityThreadsCubit>();
    final isDeleted = await YNavigator.pushPage<bool>(
      context,
      (_) => BlocProvider.value(
        value: room,
        child: CommunityThreadPage(thread: thread),
      ),
    );
    if (threads.isClosed) {
      return;
    }
    if (isDeleted ?? false) {
      threads.removeThread(thread.id);
    } else {
      threads.refreshCount(thread.id);
    }
  }
}

class _OlderThreads extends HookWidget {
  const _OlderThreads({required this.state, required this.onLoad});

  final CommunityThreadsState state;
  final VoidCallback onLoad;

  @override
  Widget build(BuildContext context) {
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && !state.hasOlderFailed) {
          onLoad();
        }
      });
      return null;
    }, [state.oldest, state.isLoading]);

    return Center(
      child: state.hasOlderFailed
          ? OutlinedButton(
              onPressed: onLoad,
              child: Text(context.t.loadMore),
            )
          : SpinKitCircle(color: Theme.of(context).primaryColorDark, size: 24),
    );
  }
}
