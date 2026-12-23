import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../logic/community_room_cubit/community_room_cubit.dart';
import '../../../../logic/manage_community_cubit/manage_community_cubit.dart';
import '../../../../utils/utils.dart';
import '../community_basics_fields.dart';
import 'manage_helpers.dart';

class ManageInfoTab extends StatelessWidget {
  const ManageInfoTab({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ManageCommunityCubit>();
    final state = context.watch<ManageCommunityCubit>().state;
    final room = context.watch<CommunityRoomCubit>().state;
    final info = room.info;

    return ListView(
      padding: manageTabPadding(context),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        CommunityBasicsFields(
          initialName: state.name ?? info?.name ?? '',
          initialAbout: state.about ?? info?.about ?? '',
          picture: state.picture ?? info?.picture ?? '',
          banner: state.banner ?? info?.banner ?? '',
          onName: cubit.setName,
          onAbout: cubit.setAbout,
          onPicture: cubit.setPicture,
          onBanner: cubit.setBanner,
        ),
        const SizedBox(height: kDefaultPadding),
        ManageButton(
          label: context.t.save.capitalizeFirst(),
          isLoading: state.task == ManageTask.info,
          onPressed: state.canSaveInfo(info)
              ? () => unawaited(_save(context))
              : null,
        ),
        if (room.isAdmin(currentSigner?.getPublicKey())) ...[
          const SizedBox(height: kDefaultPadding),
          Center(
            child: TextButton.icon(
              style: TextButton.styleFrom(
                backgroundColor: kTransparent,
                foregroundColor: kRed,
                backgroundBuilder: (_, __, child) => child!,
              ),
              onPressed: state.isBusy
                  ? null
                  : () => unawaited(_delete(context, room.name)),
              icon: const Icon(LucideIcons.trash2, size: 16),
              label: Text(context.t.cmDeleteCommunity),
            ),
          ),
        ],
      ],
    );
  }

  static Future<void> _save(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final result = await context.read<ManageCommunityCubit>().saveInfo();
    if (context.mounted) {
      showManageResult(context, result, success: context.t.cmSaved);
    }
  }

  static Future<void> _delete(BuildContext context, String name) async {
    final isConfirmed = await confirmManageAction(
      context,
      title: context.t.cmDeleteCommunityTitle(name: name),
      description: context.t.cmDeleteCommunityDesc,
      button: context.t.delete.capitalizeFirst(),
      isDestructive: true,
    );
    if (!isConfirmed || !context.mounted) {
      return;
    }
    final result = await context.read<ManageCommunityCubit>().deleteCommunity();
    if (!context.mounted) {
      return;
    }
    showManageResult(context, result, success: context.t.cmCommunityDeleted);
    if (result == ManageResult.done) {
      Navigator.pop(context, true);
    }
  }
}
