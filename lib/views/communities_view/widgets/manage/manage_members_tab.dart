import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/models/models.dart';

import '../../../../logic/community_room_cubit/community_room_cubit.dart';
import '../../../../logic/manage_community_cubit/manage_community_cubit.dart';
import '../../../../utils/utils.dart';
import '../../../widgets/dotted_container.dart';
import '../../../widgets/fluid_sheet.dart';
import '../../../widgets/modal_sheet_container.dart';
import '../chat/community_mention_list.dart';
import '../community_person_row.dart';
import 'manage_helpers.dart';

class ManageMembersTab extends HookWidget {
  const ManageMembersTab({super.key});

  static const double _actionSize = 40;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final search = useTextEditingController();
    final query = useValueListenable(search).text.trim();
    final state = context.watch<ManageCommunityCubit>().state;
    final room = context.watch<CommunityRoomCubit>().state;
    final me = currentSigner?.getPublicKey();
    final people = room.people;
    final isAdding = state.task == ManageTask.addMember;

    return ListView.separated(
      padding: manageTabPadding(context),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: people.length + 1,
      separatorBuilder: (_, index) => index == 0
          ? const SizedBox(height: kDefaultPadding / 3)
          : const Divider(height: 0, thickness: 0.5),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Column(
            spacing: kDefaultPadding / 2,
            children: [
              TextField(
                controller: search,
                enabled: !isAdding,
                autocorrect: false,
                decoration: InputDecoration(
                  hintText: context.t.cmAddPerson,
                  prefixIcon: const Icon(LucideIcons.userPlus, size: 18),
                  suffixIcon: isAdding
                      ? SpinKitCircle(color: theme.primaryColorDark, size: 18)
                      : null,
                ),
              ),
              if (query.isNotEmpty && !isAdding)
                CommunityMentionList(
                  query: query,
                  excludesMembers: true,
                  onSelected: (person) => unawaited(
                    _add(context, person, search),
                  ),
                ),
            ],
          );
        }

        final pubkey = people[index - 1];
        final canSetRoles = room.canSetRoles(me, pubkey);
        final canRemove = room.canRemove(me, pubkey);

        return CommunityPersonRow(
          key: ValueKey(pubkey),
          pubkey: pubkey,
          state: room,
          trailing: !canSetRoles && !canRemove
              ? null
              : SizedBox.square(
                  dimension: _actionSize,
                  child: state.target == pubkey
                      ? SpinKitCircle(color: theme.primaryColorDark, size: 18)
                      : IconButton(
                          padding: EdgeInsets.zero,
                          onPressed: state.isBusy
                              ? null
                              : () => unawaited(
                                    _openActions(context, pubkey, room),
                                  ),
                          icon: Icon(
                            LucideIcons.ellipsis,
                            size: 20,
                            color: theme.highlightColor,
                          ),
                        ),
                ),
        );
      },
    );
  }

  static String _nameOf(String pubkey) =>
      (metadataCubit.getMemoryMetadata(pubkey) ??
              Metadata.empty(pubkey: pubkey))
          .getName();

  static Future<void> _add(
    BuildContext context,
    Metadata person,
    TextEditingController search,
  ) async {
    FocusScope.of(context).unfocus();
    final name = person.getName();
    final isConfirmed = await confirmManageAction(
      context,
      title: context.t.cmAddTitle(name: name),
      description: context.t.cmAddDesc,
      button: context.t.add.capitalizeFirst(),
    );
    if (!isConfirmed || !context.mounted) {
      return;
    }
    final result =
        await context.read<ManageCommunityCubit>().addMember(person.pubkey);
    if (!context.mounted) {
      return;
    }
    if (result == ManageResult.done || result == ManageResult.alreadyMember) {
      search.clear();
    }
    showManageResult(
      context,
      result,
      success: context.t.cmMemberAdded(name: name),
    );
  }

  static Future<void> _openActions(
    BuildContext context,
    String pubkey,
    CommunityRoomState room,
  ) async {
    final me = currentSigner?.getPublicKey();
    final action = await showAppModalSheet<_MemberAction>(
      context: context,
      backgroundColor: kTransparent,
      builder: (_) => _MemberActionsSheet(
        actions: [
          if (room.canSetRoles(me, pubkey)) ...[
            if (!room.isAdmin(pubkey)) _MemberAction.makeAdmin,
            if (room.isAdmin(pubkey) || !room.isModerator(pubkey))
              _MemberAction.makeModerator,
            if (room.isModerator(pubkey)) _MemberAction.removeRole,
          ],
          if (room.canRemove(me, pubkey)) _MemberAction.remove,
        ],
      ),
    );
    if (action == null || !context.mounted) {
      return;
    }

    final cubit = context.read<ManageCommunityCubit>();
    final name = _nameOf(pubkey);
    final isConfirmed = await switch (action) {
      _MemberAction.makeAdmin => confirmManageAction(
          context,
          title: context.t.cmMakeAdminTitle(name: name),
          description: context.t.cmMakeAdminDesc,
          button: context.t.cmMakeAdmin,
        ),
      _MemberAction.remove => confirmManageAction(
          context,
          title: context.t.cmRemoveMemberTitle(name: name),
          description: context.t.cmRemoveMemberDesc,
          button: context.t.remove.capitalizeFirst(),
          isDestructive: true,
        ),
      _ => Future.value(true),
    };
    if (!isConfirmed) {
      return;
    }

    final result = await switch (action) {
      _MemberAction.makeAdmin =>
        cubit.setRole(pubkey, ManageCommunityCubit.adminRole),
      _MemberAction.makeModerator =>
        cubit.setRole(pubkey, ManageCommunityCubit.moderatorRole),
      _MemberAction.removeRole => cubit.setRole(pubkey, null),
      _MemberAction.remove => cubit.removeMember(pubkey),
    };
    if (context.mounted) {
      showManageResult(
        context,
        result,
        success: action == _MemberAction.remove
            ? context.t.cmMemberRemoved(name: name)
            : context.t.cmRoleChanged,
      );
    }
  }
}

enum _MemberAction { makeAdmin, makeModerator, removeRole, remove }

class _MemberActionsSheet extends StatelessWidget {
  const _MemberActionsSheet({required this.actions});

  final List<_MemberAction> actions;

  @override
  Widget build(BuildContext context) => ModalSheetContainer(
        child: SafeArea(
          top: false,
          child: Material(
            type: MaterialType.transparency,
            child: Padding(
              padding: const EdgeInsets.only(bottom: kDefaultPadding / 2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Center(child: ModalBottomSheetHandle()),
                  for (final action in actions) _row(context, action),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _row(BuildContext context, _MemberAction action) {
    final theme = Theme.of(context);
    final color =
        action == _MemberAction.remove ? kRed : theme.primaryColorDark;
    return ListTile(
      leading: Icon(
        switch (action) {
          _MemberAction.makeAdmin => LucideIcons.shieldCheck,
          _MemberAction.makeModerator => LucideIcons.shield,
          _MemberAction.removeRole => LucideIcons.shieldOff,
          _MemberAction.remove => LucideIcons.userMinus,
        },
        size: 20,
        color: color,
      ),
      title: Text(
        switch (action) {
          _MemberAction.makeAdmin => context.t.cmMakeAdmin,
          _MemberAction.makeModerator => context.t.cmMakeModerator,
          _MemberAction.removeRole => context.t.cmRemoveRole,
          _MemberAction.remove => context.t.cmRemoveMember,
        },
        style: theme.textTheme.bodyMedium!.copyWith(color: color),
      ),
      onTap: () => Navigator.pop(context, action),
    );
  }
}
