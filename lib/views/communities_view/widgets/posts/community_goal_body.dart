import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';

import '../../../../common/nostr_features/zap_goals.dart';
import '../../../../logic/community_room_cubit/community_goals.dart';
import '../../../../logic/community_room_cubit/community_room_cubit.dart';
import '../../../../models/community_posts.dart';
import '../../../../utils/utils.dart';
import '../../../widgets/data_providers.dart';
import '../../../widgets/zap_goal_fields.dart';
import '../../../widgets/zap_goal_view.dart';
import '../community_common.dart';
import 'community_post_helpers.dart';

class CommunityGoalBody extends HookWidget {
  const CommunityGoalBody({super.key, required this.event});

  final Event event;

  @override
  Widget build(BuildContext context) {
    final goals = context.read<CommunityRoomCubit>().goals;
    final goal = useMemoized(() => goals.goalOf(event), [event.id]);
    useRebuildAt(communityGoalClosesAt(event));

    if (goal == null) {
      return _GoalLayout(event: event, children: _target(context));
    }

    return MetadataProvider(
      pubkey: event.pubkey,
      child: (owner, _) => ValueListenableBuilder(
        valueListenable: goals.watch(goal, owner),
        builder: (context, value, _) => _GoalLayout(
          event: event,
          isReached: _isReached(goal, value.progress),
          children: _progress(context, goal, value),
        ),
      ),
    );
  }

  static bool _isReached(ZapGoal goal, ZapGoalProgress? progress) =>
      progress != null && BigInt.from(progress.millisats) >= goal.millisats;

  List<Widget> _target(BuildContext context) {
    final theme = Theme.of(context);
    final sats = communityGoalSats(event);
    return [
      if (sats != null)
        Text(
          '${sats.isValidInt ? NumberFormat.decimalPattern().format(sats.toInt()) : sats} '
          '${context.t.sats.toLowerCase()}',
          style: theme.textTheme.titleLarge!.copyWith(
            color: theme.primaryColor,
            fontWeight: FontWeight.w700,
          ),
        ),
    ];
  }

  List<Widget> _progress(
    BuildContext context,
    ZapGoal goal,
    CommunityGoalProgress value,
  ) {
    final theme = Theme.of(context);
    final amounts = NumberFormat.decimalPattern();
    final progress = value.progress;
    final received = progress?.millisats ?? 0;
    final isReached = _isReached(goal, progress);
    final closesAt = communityGoalClosesAt(event);
    final canContribute = progress != null &&
        !goal.closed &&
        event.pubkey != currentSigner?.getPublicKey();
    final muted = theme.textTheme.labelMedium!.copyWith(
      color: theme.highlightColor,
    );

    return [
      Row(
        spacing: kDefaultPadding / 2,
        children: [
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: value.isLoading
                  ? SpinKitCircle(color: theme.primaryColor, size: 24)
                  : progress == null
                      ? Text(context.t.zapGoalUnverified, style: muted)
                      : FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${BigInt.from(received) * BigInt.from(100) ~/ goal.millisats}%',
                            style: theme.textTheme.headlineMedium!.copyWith(
                              color: isReached ? kGreen : null,
                              fontWeight: FontWeight.w800,
                              height: 1,
                            ),
                          ),
                        ),
            ),
          ),
          if (closesAt != null)
            Flexible(
              child: Text(
                goal.closed
                    ? context.t.cmPstEnded
                    : context.t.zapGoalEnds(
                        date: MaterialLocalizations.of(context)
                            .formatShortDate(closesAt),
                      ),
                textAlign: TextAlign.end,
                style: muted,
              ),
            ),
        ],
      ),
      if (progress == null)
        ..._target(context)
      else
        ZapGoalProgressBar(
          ratio: (received / goal.millisats.toDouble()).clamp(0.0, 1.0),
          color: isReached ? kGreen : theme.primaryColor,
          label: context.t.zapGoalTally(
            received: amounts.format(received ~/ 1000),
            target: formatZapGoalSats(goal, amounts),
          ),
        ),
      if (progress != null && progress.zappers.isNotEmpty)
        ZapGoalSupporters(progress: progress),
      if (canContribute)
        SizedBox(
          width: double.infinity,
          child: TextButton.icon(
            style: communityPrimaryButtonStyle(context),
            onPressed: () => contributeToCommunityGoal(context, goal),
            icon: const Icon(LucideIcons.zap, size: 16),
            label: Text(context.t.contributeZapGoal),
          ),
        ),
    ];
  }
}

class _GoalLayout extends StatelessWidget {
  const _GoalLayout({
    required this.event,
    required this.children,
    this.isReached = false,
  });

  final Event event;
  final List<Widget> children;
  final bool isReached;

  @override
  Widget build(BuildContext context) {
    final title = event.content.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: kDefaultPadding / 2,
      children: [
        CommunityBadge(
          label: isReached ? context.t.zapGoalReached : context.t.cmZapGoal,
          icon: isReached ? LucideIcons.check : LucideIcons.zap,
          isAccent: true,
        ),
        if (title.isNotEmpty)
          Text(
            title,
            maxLines: 6,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
        ...children,
      ],
    );
  }
}
