import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/models/models.dart';

import '../../common/community_links.dart';
import '../../logic/community_room_cubit/community_room_cubit.dart';
import '../../models/app_models/diverse_functions.dart';
import '../../repositories/communities_repository.dart';
import '../../utils/bot_toast_util.dart';
import '../../utils/utils.dart';
import '../widgets/common_thumbnail.dart';
import '../widgets/data_providers.dart';
import '../widgets/fluid_scaffold.dart';
import '../widgets/fluid_switch.dart';
import '../widgets/profile_picture.dart';
import '../widgets/response_snackbar.dart';
import 'widgets/community_common.dart';

class CommunityInfoPage extends HookWidget {
  const CommunityInfoPage({super.key});

  static const int _membersShown = 20;
  static const double _bannerHeight = 110;
  static const double _avatarSize = 84;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final showAll = useState(false);

    return FluidScaffold(
      actions: const [SizedBox.shrink()],
      body: BlocBuilder<CommunityRoomCubit, CommunityRoomState>(
        buildWhen: (previous, current) =>
            previous.info != current.info ||
            previous.admins != current.admins ||
            previous.members != current.members ||
            previous.membership != current.membership ||
            previous.isMuted != current.isMuted,
        builder: (context, state) {
          final people = _people(state);
          final shown =
              showAll.value ? people : people.take(_membersShown).toList();
          final about = state.info?.about.trim() ?? '';

          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: EdgeInsets.only(
                  top: fluidScaffoldTopInset(context),
                  left: kDefaultPadding / 1.5,
                  right: kDefaultPadding / 1.5,
                ),
                sliver: SliverList.list(
                  children: [
                    _header(state),
                    const SizedBox(height: kDefaultPadding / 2),
                    Text(
                      state.name,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge!.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: kDefaultPadding / 2),
                    Center(
                      child: CommunityBadge(
                        label: communityTypeLabel(context, state.info),
                        icon: state.info?.type == CommunityType.public
                            ? LucideIcons.globe
                            : LucideIcons.lock,
                      ),
                    ),
                    if (about.isNotEmpty) ...[
                      const SizedBox(height: kDefaultPadding / 2),
                      Text(
                        about,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelLarge!.copyWith(
                          color: theme.highlightColor,
                        ),
                      ),
                    ],
                    const SizedBox(height: kDefaultPadding),
                    TextButton.icon(
                      style: communitySecondaryButtonStyle(context),
                      onPressed: () => unawaited(_copyLink(context, state)),
                      icon: const Icon(LucideIcons.link, size: 16),
                      label: Text(context.t.cmCopyLink),
                    ),
                    if (state.needsInvite &&
                        state.isModerator(
                          currentSigner?.getPublicKey(),
                        )) ...[
                      const SizedBox(height: kDefaultPadding / 2),
                      TextButton.icon(
                        style: communitySecondaryButtonStyle(context),
                        onPressed: () => unawaited(_copyInvite(context, state)),
                        icon: const Icon(LucideIcons.userPlus, size: 16),
                        label: Text(context.t.cmCopyInvite),
                      ),
                    ],
                    if (state.isMember) ...[
                      const SizedBox(height: kDefaultPadding / 2),
                      _mute(context, state),
                    ],
                    if (people.isNotEmpty) ...[
                      const SizedBox(height: kDefaultPadding),
                      _membersTitle(context, state),
                    ],
                  ],
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: kDefaultPadding / 1.5,
                ),
                sliver: SliverList.separated(
                  itemCount: shown.length,
                  separatorBuilder: (_, __) => const Divider(
                    height: 0,
                    thickness: 0.5,
                  ),
                  itemBuilder: (context, index) => _PersonRow(
                    key: ValueKey(shown[index]),
                    pubkey: shown[index],
                    state: state,
                  ),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.only(
                  left: kDefaultPadding / 1.5,
                  right: kDefaultPadding / 1.5,
                  bottom:
                      MediaQuery.paddingOf(context).bottom + kDefaultPadding,
                ),
                sliver: SliverList.list(
                  children: [
                    if (shown.length < people.length)
                      Center(
                        child: TextButton(
                          style: communitySecondaryButtonStyle(context),
                          onPressed: () => showAll.value = true,
                          child: Text(context.t.cmShowAll),
                        ),
                      ),
                    const SizedBox(height: kDefaultPadding),
                    _relayRow(context, state),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  static List<String> _people(CommunityRoomState state) {
    final admins = state.admins?.admins ?? const <GroupAdmin>[];
    return {
      ...admins.where((a) => state.isAdmin(a.pubkey)).map((a) => a.pubkey),
      ...admins.map((a) => a.pubkey),
      ...?state.members?.pubkeys,
    }.toList();
  }

  Widget _header(CommunityRoomState state) {
    final banner = state.info?.banner.trim() ?? '';
    final avatar = CommunityAvatar(
      name: state.name,
      picture: state.info?.picture ?? '',
      size: _avatarSize,
    );
    if (banner.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: kDefaultPadding / 2),
        child: Center(child: avatar),
      );
    }
    return SizedBox(
      height: _bannerHeight + _avatarSize / 2,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: _bannerHeight,
            child: CommonThumbnail(
              image: banner,
              width: double.infinity,
              height: _bannerHeight,
              radius: kDefaultPadding / 1.5,
              isRound: true,
            ),
          ),
          avatar,
        ],
      ),
    );
  }

  Widget _mute(BuildContext context, CommunityRoomState state) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(kDefaultPadding / 1.5),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(kDefaultPadding / 1.5),
        border: Border.all(color: theme.dividerColor, width: 0.5),
      ),
      child: Row(
        spacing: kDefaultPadding / 2,
        children: [
          const Icon(LucideIcons.bellOff, size: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.t.cmMuteTitle, style: theme.textTheme.titleSmall),
                Text(
                  context.t.cmMuteDesc,
                  style: theme.textTheme.labelMedium!.copyWith(
                    color: theme.highlightColor,
                  ),
                ),
              ],
            ),
          ),
          FluidSwitch(
            value: state.isMuted,
            onChanged: (value) => unawaited(
              context.read<CommunityRoomCubit>().setMuted(isMuted: value),
            ),
          ),
        ],
      ),
    );
  }

  Widget _membersTitle(BuildContext context, CommunityRoomState state) {
    final theme = Theme.of(context);
    final count = state.members?.count;
    return Row(
      children: [
        Expanded(
          child: Text(
            count == null ? context.t.cmAdmins : context.t.cmMembers,
            style: theme.textTheme.titleSmall!.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (count != null)
          Text(
            '$count',
            style: theme.textTheme.labelLarge!.copyWith(
              color: theme.highlightColor,
            ),
          ),
      ],
    );
  }

  Widget _relayRow(BuildContext context, CommunityRoomState state) {
    final theme = Theme.of(context);
    final isInList = communitiesRepository.isInList(state.groupId);
    return Row(
      spacing: kDefaultPadding / 2,
      children: [
        Icon(LucideIcons.server, size: 16, color: theme.highlightColor),
        Expanded(
          child: Text(
            state.groupId.host,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelLarge!.copyWith(
              color: theme.highlightColor,
            ),
          ),
        ),
        if (canSign() && (state.isMember || isInList))
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => unawaited(_confirmLeave(context, state)),
            child: Padding(
              padding: const EdgeInsets.all(kDefaultPadding / 2),
              child: Text(
                context.t.cmLeave,
                style: theme.textTheme.titleSmall!.copyWith(color: kRed),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _copyLink(BuildContext context, CommunityRoomState state) async {
    final naddr = await communitiesRepository.linkOf(state.groupId);
    await Clipboard.setData(
      ClipboardData(
        text: naddr == null ? '${state.groupId}' : communityWebLink(naddr),
      ),
    );
    if (context.mounted) {
      BotToastUtils.showSuccess(context.t.cmLinkCopied);
    }
  }

  Future<void> _copyInvite(
    BuildContext context,
    CommunityRoomState state,
  ) async {
    final cancelLoading = BotToastUtils.showLoading();
    final naddr = await communitiesRepository.createInviteLink(state.groupId);
    cancelLoading();
    if (naddr != null) {
      await Clipboard.setData(ClipboardData(text: communityWebLink(naddr)));
    }
    if (!context.mounted) {
      return;
    }
    if (naddr == null) {
      BotToastUtils.showError(context.t.cmActionFailed);
    } else {
      BotToastUtils.showSuccess(context.t.cmInviteCopied);
    }
  }

  Future<void> _confirmLeave(
    BuildContext context,
    CommunityRoomState state,
  ) async {
    var confirmed = false;
    await showCupertinoCustomDialogue(
      context: context,
      title: context.t.cmLeaveTitle(name: state.name),
      description: context.t.cmLeaveDesc,
      setDescriptionMaxLine: true,
      buttonText: context.t.cmLeave,
      buttonTextColor: kRed,
      onClicked: () {
        confirmed = true;
        Navigator.pop(context);
      },
    );
    if (!confirmed || !context.mounted) {
      return;
    }

    final cancelLoading = BotToastUtils.showLoading();
    final status = await context.read<CommunityRoomCubit>().leave();
    cancelLoading();
    if (!context.mounted) {
      return;
    }

    switch (status) {
      case CommunityLeaveStatus.left:
        BotToastUtils.showSuccess(context.t.cmLeft(name: state.name));
        Navigator.pop(context);
      case CommunityLeaveStatus.leftListNotSaved:
        BotToastUtils.showWarning(context.t.cmLeftNotSaved);
        Navigator.pop(context);
      case CommunityLeaveStatus.signInNeeded:
        BotToastUtils.showError(context.t.cmSignInNeeded);
      case CommunityLeaveStatus.notSigned:
        BotToastUtils.showError(context.t.cmActionFailed);
      case CommunityLeaveStatus.noAnswer:
        await _offerToRemove(context, state, context.t.cmRemoveFromListDesc);
      case CommunityLeaveStatus.refused:
        await _offerToRemove(context, state, context.t.cmLeaveRefusedDesc);
    }
  }

  Future<void> _offerToRemove(
    BuildContext context,
    CommunityRoomState state,
    String description,
  ) async {
    var confirmed = false;
    await showCupertinoCustomDialogue(
      context: context,
      title: context.t.cmLeaveTitle(name: state.name),
      description: description,
      setDescriptionMaxLine: true,
      buttonText: context.t.cmRemoveFromList,
      buttonTextColor: kRed,
      onClicked: () {
        confirmed = true;
        Navigator.pop(context);
      },
    );
    if (!confirmed) {
      return;
    }
    final removed = await communitiesRepository.removeFromList(state.groupId);
    if (!context.mounted) {
      return;
    }
    if (!removed) {
      BotToastUtils.showWarning(context.t.cmLeftNotSaved);
    }
    Navigator.pop(context);
  }
}

class _PersonRow extends StatelessWidget {
  const _PersonRow({super.key, required this.pubkey, required this.state});

  final String pubkey;
  final CommunityRoomState state;

  @override
  Widget build(BuildContext context) {
    final isAdmin = state.isAdmin(pubkey);
    final isModerator = !isAdmin && state.isModerator(pubkey);

    return MetadataProvider(
      pubkey: pubkey,
      child: (metadata, _) => InkWell(
        onTap: () => openProfileFastAccess(context: context, pubkey: pubkey),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: kDefaultPadding / 2),
          child: Row(
            spacing: kDefaultPadding / 2,
            children: [
              ProfilePicture3(
                size: 36,
                image: metadata.picture,
                pubkey: pubkey,
                padding: 0,
                strokeWidth: 0,
                strokeColor: kTransparent,
                onClicked: () =>
                    openProfileFastAccess(context: context, pubkey: pubkey),
              ),
              Expanded(
                child: Text(
                  metadata.getName(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              if (isAdmin)
                CommunityBadge(label: context.t.cmAdmin, isAccent: true)
              else if (isModerator)
                CommunityBadge(label: context.t.cmModerator),
            ],
          ),
        ),
      ),
    );
  }
}
