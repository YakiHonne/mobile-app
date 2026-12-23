import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/models/models.dart';

import '../../../../logic/subscriber_community_cubit/subscriber_community_cubit.dart';
import '../../../../utils/bot_toast_util.dart';
import '../../../../utils/utils.dart';
import '../../../creator_subscribe_view/creator_subscribe_view.dart';
import '../../../widgets/data_providers.dart';
import '../../../widgets/fluid_sheet.dart';
import '../community_common.dart';
import '../community_locked_view.dart';
import '../community_sign_in_sheet.dart';

class SubscriberLockedView extends StatelessWidget {
  const SubscriberLockedView({
    super.key,
    required this.groupId,
    required this.name,
    this.payment,
  });

  final GroupId groupId;
  final String name;
  final CreatorPaymentCallbacks? payment;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SubscriberCommunityCubit, SubscriberCommunityState>(
      builder: (context, state) => state.isForSubscribers
          ? MetadataProvider(
              key: ValueKey(state.creator),
              pubkey: state.creator,
              loadNip05: false,
              child: (creator, _) => CommunityLockedView(
                child: _content(context, state, creator),
              ),
            )
          : CommunityLockedView(
              child: Padding(
                padding: const EdgeInsets.all(kDefaultPadding * 1.5),
                child: SpinKitCircle(
                  color: Theme.of(context).primaryColorDark,
                  size: 32,
                ),
              ),
            ),
    );
  }

  Widget _content(
    BuildContext context,
    SubscriberCommunityState state,
    Metadata creator,
  ) {
    final creatorName = creator.getName();
    return switch (state.stage) {
      SubscriberStage.joining => _JoinSteps(name: name, step: state.joinStep),
      SubscriberStage.waiting => CommunityNotice(
          icon: LucideIcons.clock,
          title: context.t.cmSubWaitingTitle,
          description: context.t.cmSubWaitingDesc(name: creatorName),
        ),
      SubscriberStage.member || SubscriberStage.ended => CommunityNotice(
          icon: LucideIcons.lock,
          title: context.t.cmOnlyMembers,
        ),
      SubscriberStage.subscribed => CommunityNotice(
          icon: LucideIcons.crown,
          title: context.t.cmSubActiveTitle(name: creatorName),
          description: context.t.cmSubActiveDesc,
          actionLabel: context.t.cmSubJoin(name: name),
          onAction: () => unawaited(_join(context)),
        ),
      SubscriberStage.noPrices => Column(
          children: [
            CommunityNotice(
              icon: LucideIcons.lock,
              title: context.t.cmSubLockedTitle(name: creatorName),
              description: context.t.cmSubNoPrices,
            ),
            if (state.connection == SubscriberConnection.notConnected)
              const _ConnectHint(),
          ],
        ),
      SubscriberStage.notSubscribed => _Prices(
          state: state,
          creator: creator,
          payment: payment,
        ),
      SubscriberStage.checking || SubscriberStage.notForSubscribers => Padding(
          padding: const EdgeInsets.all(kDefaultPadding * 1.5),
          child: SpinKitCircle(
            color: Theme.of(context).primaryColorDark,
            size: 32,
          ),
        ),
    };
  }

  Future<void> _join(BuildContext context) async {
    final joined = context.t.cmJoined;
    final result = await context.read<SubscriberCommunityCubit>().join();
    if (result == SubscriberJoinResult.joined) {
      BotToastUtils.showSuccess(joined);
      return;
    }
    if (!context.mounted) {
      return;
    }
    switch (result) {
      case SubscriberJoinResult.notSubscribed:
        BotToastUtils.showWarning(context.t.cmSubNotActive);
      case SubscriberJoinResult.notConnected:
      case SubscriberJoinResult.tryAgain:
        BotToastUtils.showError(context.t.cmActionFailed);
      case SubscriberJoinResult.signInNeeded:
        await _signIn(context);
      case SubscriberJoinResult.joined:
      case SubscriberJoinResult.waiting:
      case SubscriberJoinResult.stopped:
        break;
    }
  }

  Future<void> _signIn(BuildContext context) async {
    final accepted = await showAppModalSheet<bool>(
      context: context,
      builder: (_) => CommunitySignInSheet(host: groupId.host),
    );
    if (!(accepted ?? false)) {
      return;
    }
    final isSignedIn = await communitiesRepository.approveSignIn(groupId);
    if (!context.mounted) {
      return;
    }
    if (isSignedIn) {
      await _join(context);
    } else {
      BotToastUtils.showError(context.t.cmActionFailed);
    }
  }
}

class _Prices extends StatelessWidget {
  const _Prices({
    required this.state,
    required this.creator,
    required this.payment,
  });

  final SubscriberCommunityState state;
  final Metadata creator;
  final CreatorPaymentCallbacks? payment;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cubit = context.read<SubscriberCommunityCubit>();
    final plans = state.plans!;
    final name = creator.getName();

    return Column(
      children: [
        CommunityNotice(
          icon: LucideIcons.lock,
          title: context.t.cmSubLockedTitle(name: name),
          description: context.t.cmSubLockedDesc(name: name),
        ),
        if (state.isCheckingPayment)
          Padding(
            padding: const EdgeInsets.only(bottom: kDefaultPadding),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: kDefaultPadding / 2,
              children: [
                SpinKitCircle(color: theme.primaryColorDark, size: 18),
                Flexible(
                  child: Text(
                    context.t.cmSubCheckingPayment,
                    style: theme.textTheme.labelLarge,
                  ),
                ),
              ],
            ),
          ),
        CreatorPlansSection(
          creatorMetadata: creator,
          gatewayPubkey: plans.gateway,
          methods: plans.methods,
          payment: payment ??
              CreatorPaymentCallbacks(
                onStarted: cubit.onPaymentStarted,
                onPaid: () => unawaited(cubit.checkPayment()),
              ),
        ),
        if (state.connection == SubscriberConnection.notConnected)
          const _ConnectHint(),
      ],
    );
  }
}

class _ConnectHint extends StatelessWidget {
  const _ConnectHint();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cubit = context.read<SubscriberCommunityCubit>();

    return Padding(
      padding: const EdgeInsets.only(top: kDefaultPadding),
      child: Column(
        spacing: kDefaultPadding / 2,
        children: [
          Text(
            context.t.cmSubConnectHint,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelLarge!.copyWith(
              color: theme.highlightColor,
            ),
          ),
          TextButton(
            style: communitySecondaryButtonStyle(context),
            onPressed: () async {
              await pointsManagementCubit.login(onSuccess: () {});
              if (!cubit.isClosed) {
                await cubit.refresh();
              }
            },
            child: Text(context.t.connect.capitalizeFirst()),
          ),
        ],
      ),
    );
  }
}

class _JoinSteps extends StatelessWidget {
  const _JoinSteps({required this.name, required this.step});

  final String name;
  final SubscriberJoinStep step;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(kDefaultPadding * 1.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: kDefaultPadding / 1.5,
        children: [
          Center(
            child: Text(
              context.t.cmSubJoining(name: name),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium!.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          for (final item in SubscriberJoinStep.values)
            Row(
              spacing: kDefaultPadding / 2,
              children: [
                SizedBox.square(
                  dimension: 20,
                  child: item == step
                      ? SpinKitCircle(color: theme.primaryColorDark, size: 20)
                      : Icon(
                          item.index < step.index
                              ? LucideIcons.circleCheck
                              : LucideIcons.circle,
                          size: 20,
                          color: item.index < step.index
                              ? theme.primaryColor
                              : theme.highlightColor,
                        ),
                ),
                Expanded(
                  child: Text(
                    switch (item) {
                      SubscriberJoinStep.subscription =>
                        context.t.cmSubStepSubscription,
                      SubscriberJoinStep.invite => context.t.cmSubStepInvite,
                      SubscriberJoinStep.community => context.t.cmSubStepJoin,
                    },
                    style: theme.textTheme.bodyMedium!.copyWith(
                      color: item.index > step.index
                          ? theme.highlightColor
                          : null,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
