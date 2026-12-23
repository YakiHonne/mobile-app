import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nostr_core_enhanced/models/models.dart';

import '../../../../logic/subscriber_community_cubit/subscriber_community_cubit.dart';
import '../../../../routes/navigator.dart';
import '../../../../utils/utils.dart';
import '../../../creator_subscribe_view/creator_subscribe_view.dart';
import '../../../widgets/data_providers.dart';
import '../community_common.dart';

class SubscriptionEndedBar extends StatelessWidget {
  const SubscriptionEndedBar({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<SubscriberCommunityCubit, SubscriberCommunityState>(
      builder: (context, state) {
        final plans = state.plans;
        if (state.stage != SubscriberStage.ended || plans == null) {
          return const SizedBox.shrink();
        }
        final endedAt = state.endedAt;

        return MetadataProvider(
          key: ValueKey(state.creator),
          pubkey: state.creator,
          loadNip05: false,
          child: (creator, _) => Container(
            width: double.infinity,
            color: theme.primaryColor.withValues(alpha: 0.18),
            padding: const EdgeInsets.symmetric(
              horizontal: kDefaultPadding / 1.5,
              vertical: kDefaultPadding / 2,
            ),
            child: Row(
              spacing: kDefaultPadding / 2,
              children: [
                Expanded(
                  child: Text(
                    endedAt == null
                        ? context.t.cmSubEnded(name: creator.getName())
                        : context.t.cmSubEndedOn(
                            name: creator.getName(),
                            date: MaterialLocalizations.of(context)
                                .formatShortDate(endedAt),
                          ),
                    style: theme.textTheme.labelLarge,
                  ),
                ),
                TextButton(
                  style: communityPrimaryButtonStyle(context),
                  onPressed: () => unawaited(
                    _renew(context, creator, plans.gateway),
                  ),
                  child: Text(context.t.cmSubRenew),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static Future<void> _renew(
    BuildContext context,
    Metadata creator,
    String gateway,
  ) async {
    final cubit = context.read<SubscriberCommunityCubit>();
    await YNavigator.pushPage(
      context,
      (_) => CreatorSubscribePlansView(
        creatorMetadata: creator,
        gatewayPubkey: gateway,
        payment: CreatorPaymentCallbacks(
          onStarted: cubit.onPaymentStarted,
          onPaid: () => unawaited(cubit.checkPayment()),
        ),
      ),
    );
    if (!cubit.isClosed) {
      await cubit.refresh();
    }
  }
}
