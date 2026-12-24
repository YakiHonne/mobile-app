import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/services/group_move_service.dart';

import '../../../logic/community_move_cubit/community_move_cubit.dart';
import '../../../repositories/communities_repository.dart';
import '../../../routes/navigator.dart';
import '../../../utils/bot_toast_util.dart';
import '../../../utils/utils.dart';
import '../../widgets/data_providers.dart';
import '../../widgets/fluid_sheet.dart';
import '../../widgets/modal_sheet_container.dart';
import '../community_page.dart';
import 'community_common.dart';

class CommunityMoveCard extends StatelessWidget {
  const CommunityMoveCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<CommunityMoveCubit, CommunityMoveState>(
      builder: (context, state) {
        final move = state.move;
        if (move == null) {
          return const SizedBox.shrink();
        }
        final quietStyle = communitySecondaryButtonStyle(context).copyWith(
          backgroundColor: WidgetStatePropertyAll(theme.scaffoldBackgroundColor),
        );

        return Container(
          width: double.infinity,
          margin: EdgeInsets.symmetric(
            horizontal: communitySideInset(context, min: kDefaultPadding / 2),
            vertical: kDefaultPadding / 4,
          ),
          padding: const EdgeInsets.all(kDefaultPadding / 1.5),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(kDefaultPadding),
            border: Border.all(color: theme.dividerColor, width: 0.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: kDefaultPadding / 2,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: kDefaultPadding / 2,
                children: [
                  Icon(
                    LucideIcons.truck,
                    size: 20,
                    color: theme.primaryColor,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: kDefaultPadding / 5,
                      children: [
                        Text(
                          context.t.cmMoveTitle,
                          style: theme.textTheme.titleSmall!.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        CommunityMoveSource(move: move),
                      ],
                    ),
                  ),
                ],
              ),
              Row(
                spacing: kDefaultPadding / 2.5,
                children: [
                  Expanded(
                    child: _MoveButton(
                      label: context.t.cmMoveIgnore,
                      style: quietStyle,
                      onPressed: state.isSwitching
                          ? null
                          : () => unawaited(
                                context.read<CommunityMoveCubit>().ignore(),
                              ),
                    ),
                  ),
                  Expanded(
                    child: _MoveButton(
                      label: context.t.preview,
                      style: quietStyle,
                      onPressed: state.isSwitching
                          ? null
                          : () => openCommunity(context, move.to),
                    ),
                  ),
                  Expanded(
                    child: _MoveButton(
                      label: context.t.cmMoveSwitch,
                      style: communityPrimaryButtonStyle(context),
                      onPressed: state.isSwitching
                          ? null
                          : () => unawaited(_switch(context, move)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  static Future<void> _switch(BuildContext context, GroupMove move) async {
    final cubit = context.read<CommunityMoveCubit>();
    final accepted = await showAppModalSheet<bool>(
      context: context,
      builder: (_) => CommunityMoveSheet(move: move),
    );
    if (!(accepted ?? false) || cubit.isClosed) {
      return;
    }
    final status = await cubit.switchTo(move);
    if (!context.mounted || status == null) {
      return;
    }
    switch (status) {
      case CommunitySwitchStatus.notThere:
        BotToastUtils.showError(
          context.t.cmMoveNotThere(relay: move.to.host),
        );
        return;
      case CommunitySwitchStatus.switched:
        BotToastUtils.showSuccess(
          context.t.cmMoveSwitched(relay: move.to.host),
        );
      case CommunitySwitchStatus.switchedNotSaved:
        BotToastUtils.showWarning(context.t.cmMoveNotSaved);
    }
    unawaited(
      YNavigator.replace<Object?, Object?>(
        context,
        CommunityPage(groupId: move.to),
      ),
    );
  }
}

class _MoveButton extends StatelessWidget {
  const _MoveButton({
    required this.label,
    required this.style,
    required this.onPressed,
  });

  final String label;
  final ButtonStyle style;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
        style: style.copyWith(
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: kDefaultPadding / 2.5),
          ),
        ),
        onPressed: onPressed,
        child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
      );
}

class CommunityMoveSource extends StatelessWidget {
  const CommunityMoveSource({super.key, required this.move, this.textAlign});

  final GroupMove move;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final relay = move.to.host;

    return MetadataProvider(
      key: ValueKey(move.people.first),
      pubkey: move.people.first,
      loadNip05: false,
      child: (person, _) {
        final name = person.getName();
        return Text(
          !move.isByAdmin
              ? context.t.cmMoveByFollowed(name: name, relay: relay)
              : move.admins.length > 1
                  ? context.t.cmMoveByAdmins(name: name, relay: relay)
                  : context.t.cmMoveByAdmin(name: name, relay: relay),
          textAlign: textAlign,
          style: theme.textTheme.labelLarge!.copyWith(
            color: theme.highlightColor,
          ),
        );
      },
    );
  }
}

class CommunityMoveSheet extends StatelessWidget {
  const CommunityMoveSheet({super.key, required this.move});

  final GroupMove move;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final description = theme.textTheme.labelLarge!.copyWith(
      color: theme.highlightColor,
    );

    return ModalSheetContainer(
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(kDefaultPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: kDefaultPadding / 2,
            children: [
              Text(
                context.t.cmMoveConfirmTitle(relay: move.to.host),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge!.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              CommunityMoveSource(move: move, textAlign: TextAlign.center),
              Text(
                context.t.cmMoveConfirmDesc(relay: move.from.host),
                textAlign: TextAlign.center,
                style: description,
              ),
              Text(
                context.t.cmMoveWarning,
                textAlign: TextAlign.center,
                style: description,
              ),
              const SizedBox(height: kDefaultPadding / 2),
              Row(
                spacing: kDefaultPadding / 2,
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: communitySecondaryButtonStyle(context),
                      child: Text(context.t.cmNotNow),
                    ),
                  ),
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: communityPrimaryButtonStyle(context),
                      child: Text(context.t.cmMoveSwitch),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
