import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/models/models.dart';

import '../../logic/community_move_cubit/community_move_cubit.dart';
import '../../logic/community_room_cubit/community_room_cubit.dart';
import '../../logic/subscriber_community_cubit/subscriber_community_cubit.dart';
import '../../routes/navigator.dart';
import '../../utils/bot_toast_util.dart';
import '../../utils/utils.dart';
import '../widgets/buttons_containers_widgets.dart';
import '../widgets/fluid_scaffold.dart';
import '../widgets/fluid_sheet.dart';
import 'community_info_page.dart';
import 'widgets/community_chat_tab.dart';
import 'widgets/community_common.dart';
import 'widgets/community_events_tab.dart';
import 'widgets/community_join_bar.dart';
import 'widgets/community_locked_view.dart';
import 'widgets/community_move_card.dart';
import 'widgets/community_sign_in_sheet.dart';
import 'widgets/community_threads_tab.dart';
import 'widgets/subscribers/subscriber_locked_view.dart';
import 'widgets/subscribers/subscription_ended_bar.dart';

void openCommunity(
  BuildContext context,
  GroupId groupId, {
  String? inviteCode,
}) {
  YNavigator.pushPage(
    context,
    (context) => CommunityPage(groupId: groupId, inviteCode: inviteCode),
  );
}

class CommunityPage extends StatelessWidget {
  const CommunityPage({super.key, required this.groupId, this.inviteCode});

  final GroupId groupId;
  final String? inviteCode;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => CommunityRoomCubit(groupId: groupId)),
        BlocProvider(
          create: (context) => SubscriberCommunityCubit(
            room: context.read<CommunityRoomCubit>(),
          ),
        ),
        BlocProvider(
          create: (context) => CommunityMoveCubit(
            room: context.read<CommunityRoomCubit>(),
          ),
        ),
      ],
      child: BlocListener<CommunityRoomCubit, CommunityRoomState>(
        listenWhen: (previous, current) =>
            !previous.askToSignIn && current.askToSignIn,
        listener: (context, state) => unawaited(_askToSignIn(context)),
        child: BlocListener<SubscriberCommunityCubit, SubscriberCommunityState>(
          listenWhen: (previous, current) =>
              previous.isCheckingPayment && !current.isCheckingPayment,
          listener: (_, __) =>
              unawaited(creatorSubscriptionsCubit.fetch(force: true)),
          child: CommunityPageContent(inviteCode: inviteCode),
        ),
      ),
    );
  }

  Future<void> _askToSignIn(BuildContext context) async {
    final cubit = context.read<CommunityRoomCubit>();
    final accepted = await showAppModalSheet<bool>(
      context: context,
      builder: (_) => CommunitySignInSheet(host: groupId.host),
    );
    if (cubit.isClosed) {
      return;
    }
    if (accepted ?? false) {
      final signedIn = await cubit.signIn();
      if (!signedIn && context.mounted) {
        BotToastUtils.showError(context.t.cmActionFailed);
      }
    } else {
      cubit.declineSignIn();
    }
  }
}

class CommunityPageContent extends HookWidget {
  const CommunityPageContent({super.key, this.inviteCode});

  final String? inviteCode;

  @override
  Widget build(BuildContext context) {
    final tabs = useTabController(initialLength: 3);
    final cubit = context.read<CommunityRoomCubit>();
    final subscriber = context.select(
      (SubscriberCommunityCubit c) => c.state.stage,
    );
    final hasMove = context.select(
      (CommunityMoveCubit c) => c.state.move != null,
    );
    final isBelowBar = hasMove || subscriber == SubscriberStage.ended;
    useOnAppLifecycleStateChange((_, current) {
      if (current == AppLifecycleState.resumed) {
        unawaited(context.read<SubscriberCommunityCubit>().onResumed());
      }
    });

    return FluidScaffold(
      titleWidget: const _CommunityHeader(),
      actions: [
        AppIconButton(
          icon: LucideIcons.info,
          onClicked: () => _openInfo(context, cubit),
        ),
        if (!isFluid()) const SizedBox(width: kDefaultPadding / 2),
      ],
      body: Builder(
        builder: (context) => BlocBuilder<CommunityRoomCubit, CommunityRoomState>(
          buildWhen: (previous, current) =>
              previous.status != current.status ||
              previous.membership != current.membership ||
              previous.needsInvite != current.needsInvite,
          builder: (context, state) => switch (state.status) {
            _ when subscriber == SubscriberStage.joining =>
              _subscriberLocked(context, state),
            CommunityRoomStatus.loading => Center(
                child: SpinKitCircle(
                  color: Theme.of(context).primaryColorDark,
                  size: 32,
                ),
              ),
            CommunityRoomStatus.unreachable => _belowMove(
                context,
                CommunityNotice(
                  icon: LucideIcons.wifiOff,
                  title: context.t.cmRelayOffline,
                  description: state.groupId.host,
                  actionLabel: context.t.retry.capitalizeFirst(),
                  onAction: cubit.open,
                ),
              ),
            CommunityRoomStatus.notFound => _belowMove(
                context,
                CommunityNotice(
                  icon: LucideIcons.searchX,
                  title: context.t.cmNotFound,
                  description: state.groupId.host,
                ),
              ),
            CommunityRoomStatus.locked
                when subscriber != SubscriberStage.notForSubscribers =>
              _subscriberLocked(context, state),
            CommunityRoomStatus.locked => Column(
                children: [
                  SizedBox(height: fluidScaffoldTopInset(context)),
                  const CommunityMoveCard(),
                  const Expanded(child: CommunityLockedView()),
                  CommunityJoinBar(inviteCode: inviteCode),
                ],
              ),
            CommunityRoomStatus.ready => Column(
                children: [
                  if (isBelowBar)
                    SizedBox(height: fluidScaffoldTopInset(context)),
                  if (subscriber == SubscriberStage.ended)
                    const SubscriptionEndedBar(),
                  if (hasMove) const CommunityMoveCard(),
                  Expanded(
                    key: const ValueKey('tabs'),
                    child: _FloatingTabsBody(
                      controller: tabs,
                      isBelowBar: isBelowBar,
                    ),
                  ),
                  if (state.isVisitor) CommunityJoinBar(inviteCode: inviteCode),
                ],
              ),
          },
        ),
      ),
    );
  }

  Widget _belowMove(BuildContext context, Widget child) => Column(
        children: [
          SizedBox(height: fluidScaffoldTopInset(context)),
          const CommunityMoveCard(),
          Expanded(child: child),
        ],
      );

  Widget _subscriberLocked(BuildContext context, CommunityRoomState state) =>
      Column(
        children: [
          SizedBox(height: fluidScaffoldTopInset(context)),
          const CommunityMoveCard(),
          Expanded(
            child: SubscriberLockedView(
              groupId: state.groupId,
              name: state.name,
            ),
          ),
          if (inviteCode != null && !state.isMember)
            CommunityJoinBar(inviteCode: inviteCode),
        ],
      );
}

class _FloatingTabsBody extends StatelessWidget {
  const _FloatingTabsBody({required this.controller, this.isBelowBar = false});

  static const double _gap = kDefaultPadding / 2;
  static const double _glassTabsPadding = 20;
  static const double _maxTabsWidth = 500;

  final TabController controller;
  final bool isBelowBar;

  @override
  Widget build(BuildContext context) {
    final top = !isFluid()
        ? _gap
        : isBelowBar
            ? _glassTabsPadding
            : fluidScaffoldTopInset(context);
    final contentTop = top + CommunityTabs.height + _gap;
    final background = Theme.of(context).scaffoldBackgroundColor;

    return Stack(
      children: [
        Positioned.fill(
          child: TabBarView(
            controller: controller,
            children: [
              CommunityChatTab(topInset: contentTop),
              CommunityThreadsTab(topInset: contentTop),
              CommunityEventsTab(topInset: contentTop),
            ],
          ),
        ),
        if (isFluid())
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: contentTop,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0, top / contentTop, 1],
                    colors: [
                      background,
                      background,
                      background.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
        Positioned(
          left: 0,
          right: 0,
          top: isFluid() ? top - _glassTabsPadding : top,
          child: Align(
            child: SizedBox(
              width: math.min(
                MediaQuery.sizeOf(context).width * 0.84,
                _maxTabsWidth,
              ),
              child: CommunityTabs(
                controller: controller,
                labels: [
                  context.t.cmChat,
                  context.t.cmThreads,
                  context.t.cmEvents,
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

Future<void> _openInfo(BuildContext context, CommunityRoomCubit cubit) async {
  final subscriber = context.read<SubscriberCommunityCubit>();
  final isDeleted = await YNavigator.pushPage<bool>(
    context,
    (_) => MultiBlocProvider(
      providers: [
        BlocProvider.value(value: cubit),
        BlocProvider.value(value: subscriber),
      ],
      child: const CommunityInfoPage(),
    ),
  );
  if ((isDeleted ?? false) && context.mounted) {
    Navigator.pop(context);
  }
}

class _CommunityHeader extends StatelessWidget {
  const _CommunityHeader();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isForSubscribers = context.select(
      (SubscriberCommunityCubit c) => c.state.isForSubscribers,
    );

    return BlocBuilder<CommunityRoomCubit, CommunityRoomState>(
      buildWhen: (previous, current) =>
          previous.info != current.info || previous.members != current.members,
      builder: (context, state) {
        final info = state.info;
        final count = state.members?.count;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _openInfo(context, context.read<CommunityRoomCubit>()),
          child: Row(
            spacing: kDefaultPadding / 2,
            children: [
              CommunityAvatar(
                name: state.name,
                picture: info?.picture ?? '',
                size: 40,
              ),
              Expanded(
                child: CommunityFitHeight(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        spacing: kDefaultPadding / 4,
                        children: [
                          Flexible(
                            child: Text(
                              state.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium!.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (info != null && info.type != CommunityType.public)
                            Icon(
                              isForSubscribers
                                  ? LucideIcons.crown
                                  : LucideIcons.lock,
                              size: 14,
                              color: isForSubscribers
                                  ? theme.primaryColor
                                  : theme.primaryColorDark,
                            ),
                        ],
                      ),
                      Text(
                        count == null
                            ? isForSubscribers
                                ? context.t.cmSubOnly
                                : state.groupId.host
                            : communityMembersLabel(context, count),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium!.copyWith(
                          color: theme.highlightColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
