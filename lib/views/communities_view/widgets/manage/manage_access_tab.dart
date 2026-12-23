import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/models/models.dart';

import '../../../../logic/community_room_cubit/community_room_cubit.dart';
import '../../../../logic/manage_community_cubit/manage_community_cubit.dart';
import '../../../../utils/utils.dart';
import '../../../widgets/fluid_switch.dart';
import '../community_access_options.dart';
import 'manage_helpers.dart';

class ManageAccessTab extends StatelessWidget {
  const ManageAccessTab({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cubit = context.read<ManageCommunityCubit>();
    final state = context.watch<ManageCommunityCubit>().state;
    final info = context.watch<CommunityRoomCubit>().state.info;
    final type = info?.type ?? CommunityType.public;

    return ListView(
      padding: manageTabPadding(context),
      children: [
        if (type == CommunityType.subscribers)
          ManageCard(
            child: CommunityAccessLabel(
              icon: LucideIcons.lock,
              title: context.t.cmMembersOnly,
              description: context.t.cmMembersOnlyDesc,
            ),
          )
        else
          CommunityAccessOptions(
            isInviteOnly: state.isInviteOnly ?? type != CommunityType.public,
            onChanged: (value) => cubit.setInviteOnly(isInviteOnly: value),
          ),
        const SizedBox(height: kDefaultPadding),
        Text(
          context.t.cmMembersCanPost,
          style: theme.textTheme.titleSmall!.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: kDefaultPadding / 2),
        ManageCard(
          padding: const EdgeInsets.symmetric(
            horizontal: kDefaultPadding / 1.5,
            vertical: kDefaultPadding / 4,
          ),
          child: Column(
            children: [
              for (final post in CommunityPostType.values)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: kDefaultPadding / 3,
                  ),
                  child: Row(
                    spacing: kDefaultPadding / 2,
                    children: [
                      Icon(_icon(post), size: 18, color: theme.highlightColor),
                      Expanded(
                        child: Text(
                          _label(context, post),
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                      FluidSwitch(
                        value: state.isAllowed(post, info),
                        onChanged: (value) =>
                            cubit.setPost(post, isAllowed: value),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: kDefaultPadding),
        ManageButton(
          label: context.t.save.capitalizeFirst(),
          isLoading: state.task == ManageTask.access,
          onPressed: state.canSaveAccess(info)
              ? () => unawaited(_save(context, info!, state))
              : null,
        ),
      ],
    );
  }

  static IconData _icon(CommunityPostType post) => switch (post) {
        CommunityPostType.polls => LucideIcons.chartBarBig,
        CommunityPostType.events => LucideIcons.calendar,
        CommunityPostType.zapGoals => LucideIcons.zap,
        CommunityPostType.reactions => LucideIcons.smile,
      };

  static String _label(BuildContext context, CommunityPostType post) =>
      switch (post) {
        CommunityPostType.polls => context.t.cmPolls,
        CommunityPostType.events => context.t.cmEvents,
        CommunityPostType.zapGoals => context.t.cmZapGoals,
        CommunityPostType.reactions => context.t.cmReactions,
      };

  static Future<void> _save(
    BuildContext context,
    GroupInfo info,
    ManageCommunityState state,
  ) async {
    if (info.isPrivate && state.isInviteOnly == false) {
      final isConfirmed = await confirmManageAction(
        context,
        title: context.t.cmMakePublicTitle,
        description: context.t.cmMakePublicDesc,
        button: context.t.cmMakePublic,
      );
      if (!isConfirmed || !context.mounted) {
        return;
      }
    }
    final result = await context.read<ManageCommunityCubit>().saveAccess();
    if (context.mounted) {
      showManageResult(context, result, success: context.t.cmSaved);
    }
  }
}
