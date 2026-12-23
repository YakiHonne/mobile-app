import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';

import '../../../../logic/community_room_cubit/community_room_cubit.dart';
import '../../../../logic/community_room_cubit/community_timeline.dart';
import '../../../../logic/manage_community_cubit/manage_community_cubit.dart';
import '../../../../utils/utils.dart';
import '../chat/community_preview_text.dart';
import '../community_common.dart';
import 'manage_helpers.dart';

class ManagePinsTab extends StatelessWidget {
  const ManagePinsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ManageCommunityCubit>().state;
    final room = context.watch<CommunityRoomCubit>().state;

    if (room.pins.isEmpty) {
      return CommunityNotice(
        icon: LucideIcons.pin,
        title: context.t.cmNoPins,
        description: context.t.cmNoPinsDesc,
      );
    }

    return ListView(
      padding: manageTabPadding(context),
      children: [
        ManageCard(
          padding: const EdgeInsets.symmetric(
            horizontal: kDefaultPadding / 1.5,
          ),
          child: Column(
            children: [
              for (final (index, pin) in room.pins.indexed) ...[
                if (index > 0) const Divider(height: 0, thickness: 0.5),
                _row(context, pin, room.pinnedEvents[pin], state),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _row(
    BuildContext context,
    GroupPin pin,
    Event? event,
    ManageCommunityState state,
  ) {
    final theme = Theme.of(context);
    final style = theme.textTheme.labelLarge!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: kDefaultPadding / 2),
      child: Row(
        spacing: kDefaultPadding / 2,
        children: [
          Icon(LucideIcons.pin, size: 18, color: theme.highlightColor),
          Expanded(
            child: event == null
                ? Text(
                    context.t.cmMessageGone,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: style.copyWith(color: theme.highlightColor),
                  )
                : CommunityPreviewText(
                    text: communityTitleOf(
                      event,
                      text: CommunityTimeline().messageOf(event).text,
                    ),
                    tags: event.tags,
                    style: style.copyWith(fontWeight: FontWeight.w600),
                  ),
          ),
          TextButton(
            style: communitySecondaryButtonStyle(context),
            onPressed:
                state.isBusy ? null : () => unawaited(_unpin(context, pin)),
            child: state.target == pin.value
                ? SpinKitCircle(color: theme.primaryColorDark, size: 16)
                : Text(context.t.unpin.capitalizeFirst()),
          ),
        ],
      ),
    );
  }

  static Future<void> _unpin(BuildContext context, GroupPin pin) async {
    final result = await context.read<ManageCommunityCubit>().unpin(pin);
    if (context.mounted) {
      showManageResult(context, result, success: context.t.cmUnpinned);
    }
  }
}
