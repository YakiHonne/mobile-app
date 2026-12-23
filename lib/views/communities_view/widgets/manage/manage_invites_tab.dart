import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../common/community_links.dart';
import '../../../../logic/community_room_cubit/community_room_cubit.dart';
import '../../../../logic/manage_community_cubit/manage_community_cubit.dart';
import '../../../../repositories/communities_repository.dart';
import '../../../../utils/bot_toast_util.dart';
import '../../../../utils/utils.dart';
import '../community_common.dart';
import 'manage_helpers.dart';

class ManageInvitesTab extends HookWidget {
  const ManageInvitesTab({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cubit = context.read<ManageCommunityCubit>();
    final state = context.watch<ManageCommunityCubit>().state;
    final needsInvite = context.select<CommunityRoomCubit, bool>(
      (room) => room.state.needsInvite,
    );

    useEffect(
      () {
        if (needsInvite) {
          unawaited(Future.microtask(cubit.loadInvites));
        }
        return null;
      },
      [needsInvite],
    );

    if (!needsInvite) {
      return CommunityNotice(
        icon: LucideIcons.globe,
        title: context.t.cmInvitesPublic,
        description: context.t.cmInvitesPublicDesc,
      );
    }

    return ListView(
      padding: manageTabPadding(context),
      children: [
        Text(
          context.t.cmInvitesDesc,
          style: theme.textTheme.labelLarge!.copyWith(
            color: theme.highlightColor,
          ),
        ),
        const SizedBox(height: kDefaultPadding / 1.5),
        ManageButton(
          label: context.t.cmNewLink,
          isLoading: state.task == ManageTask.invite,
          onPressed: state.isBusy ? null : () => unawaited(_create(context)),
        ),
        const SizedBox(height: kDefaultPadding),
        switch (state.invitesStatus) {
          InvitesStatus.loading => SpinKitCircle(
              color: theme.primaryColorDark,
              size: 24,
            ),
          InvitesStatus.failed => CommunityNotice(
              icon: LucideIcons.wifiOff,
              title: context.t.cmInvitesFailed,
              actionLabel: context.t.retry.capitalizeFirst(),
              onAction: () => unawaited(cubit.loadInvites()),
            ),
          InvitesStatus.ready when state.invites.isEmpty => Text(
              context.t.cmNoInvites,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelLarge!.copyWith(
                color: theme.highlightColor,
              ),
            ),
          InvitesStatus.ready => ManageCard(
              padding: const EdgeInsetsDirectional.only(
                start: kDefaultPadding / 1.5,
                end: kDefaultPadding / 3,
              ),
              child: Column(
                children: [
                  for (final (index, invite) in state.invites.indexed) ...[
                    if (index > 0) const Divider(height: 0, thickness: 0.5),
                    _InviteRow(invite: invite),
                  ],
                ],
              ),
            ),
        },
      ],
    );
  }

  static Future<void> _create(BuildContext context) async {
    final link = await context.read<ManageCommunityCubit>().createInvite();
    if (context.mounted) {
      await _copy(context, link);
    }
  }

  static Future<void> _copy(BuildContext context, String? link) async {
    if (link != null) {
      await Clipboard.setData(ClipboardData(text: communityWebLink(link)));
    }
    if (!context.mounted) {
      return;
    }
    if (link == null) {
      BotToastUtils.showError(context.t.cmActionFailed);
    } else {
      BotToastUtils.showSuccess(context.t.cmInviteCopied);
    }
  }
}

class _InviteRow extends StatelessWidget {
  const _InviteRow({required this.invite});

  final CommunityInvite invite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: kDefaultPadding / 3),
      child: Row(
        spacing: kDefaultPadding / 2,
        children: [
          Icon(LucideIcons.ticket, size: 18, color: theme.highlightColor),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  invite.code,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge!.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  context.t.cmCreatedOn(
                    date: MaterialLocalizations.of(context)
                        .formatShortDate(invite.date),
                  ),
                  style: theme.textTheme.labelMedium!.copyWith(
                    color: theme.highlightColor,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => unawaited(_copyLink(context)),
            icon: const Icon(LucideIcons.copy, size: 18),
          ),
        ],
      ),
    );
  }

  Future<void> _copyLink(BuildContext context) async {
    final link = await context.read<ManageCommunityCubit>().linkOf(invite);
    if (context.mounted) {
      await ManageInvitesTab._copy(context, link);
    }
  }
}
