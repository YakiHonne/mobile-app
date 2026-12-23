import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../logic/community_settings_cubit/community_settings_cubit.dart';
import '../../../utils/bot_toast_util.dart';
import '../../../utils/utils.dart';
import '../../communities_view/widgets/community_common.dart';
import '../../notifications_view/widgets/notifications_customization.dart';
import '../../widgets/custom_icon_buttons.dart';
import '../communities_settings_view.dart';

class CommunitiesAddedRelays extends StatelessWidget {
  const CommunitiesAddedRelays({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CommunitySettingsCubit, CommunitySettingsState>(
      builder: (context, state) => CommunitiesSettingsSection(
        title: context.t.cmSetFindTitle,
        description: context.t.cmSetFindDesc,
        children: [
          _AddRelay(isAdding: state.isAdding),
          for (final row in state.added)
            _AddedRelay(key: ValueKey(row.relay), row: row),
        ],
      ),
    );
  }
}

class _AddRelay extends HookWidget {
  const _AddRelay({required this.isAdding});

  final bool isAdding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = useTextEditingController();
    final isEmpty = useListenableSelector(
      controller,
      () => controller.text.trim().isEmpty,
    );
    final error = useState<String?>(null);

    Future<void> add() async {
      FocusScope.of(context).unfocus();
      error.value = null;
      final result = await context
          .read<CommunitySettingsCubit>()
          .addRelay(controller.text);
      if (!context.mounted) {
        return;
      }
      if (result == AddRelayResult.added) {
        controller.clear();
        BotToastUtils.showSuccess(context.t.cmSetRelayAdded);
        return;
      }
      error.value = switch (result) {
        AddRelayResult.alreadyAdded => context.t.cmSetRelayKnown,
        AddRelayResult.badAddress => context.t.cmSetRelayBad,
        AddRelayResult.unreachable => context.t.cmRelayOffline,
        AddRelayResult.noGroups => context.t.cmCheckNoGroups,
        AddRelayResult.notSaved ||
        AddRelayResult.added =>
          context.t.cmSetRelayNotSaved,
      };
    }

    final canAdd = !isEmpty && !isAdding;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: kDefaultPadding / 4,
      children: [
        Row(
          spacing: kDefaultPadding / 2,
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                enabled: !isAdding,
                autocorrect: false,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.done,
                onChanged: (_) => error.value = null,
                onSubmitted: (_) => canAdd ? unawaited(add()) : null,
                decoration: InputDecoration(
                  hintText: context.t.cmSetRelayHint,
                ),
              ),
            ),
            TextButton(
              style: communityPrimaryButtonStyle(context),
              onPressed: canAdd ? () => unawaited(add()) : null,
              child: isAdding
                  ? SpinKitCircle(color: theme.primaryColorDark, size: 20)
                  : Text(context.t.add.capitalizeFirst()),
            ),
          ],
        ),
        if (error.value != null)
          Text(
            error.value!,
            style: theme.textTheme.labelLarge!.copyWith(color: kRed),
          ),
      ],
    );
  }
}

class _AddedRelay extends StatelessWidget {
  const _AddedRelay({super.key, required this.row});

  final CommunityRelayRow row;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return CommunitiesSettingsCard(
      child: Row(
        spacing: kDefaultPadding / 2,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: kDefaultPadding / 5,
              children: [
                _Host(host: row.host),
                if (row.isLoading)
                  SpinKitCircle(color: theme.primaryColorDark, size: 16)
                else
                  Text(
                    !row.isReachable
                        ? context.t.cmRelayOffline
                        : row.names.isEmpty
                            ? context.t.cmSetRelayNoNames
                            : row.names.join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge!.copyWith(
                      color: theme.highlightColor,
                    ),
                  ),
              ],
            ),
          ),
          if (row.isRemoving)
            SpinKitCircle(color: theme.primaryColorDark, size: 20)
          else
            Semantics(
              button: true,
              label: context.t.remove.capitalizeFirst(),
              child: CustomIconButton(
                onClicked: () => unawaited(_remove(context)),
                icon: LucideIcons.trash2,
                size: 18,
                iconColor: kRed,
                backgroundColor: kTransparent,
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _remove(BuildContext context) async {
    final isRemoved =
        await context.read<CommunitySettingsCubit>().removeRelay(row.relay);
    if (!context.mounted) {
      return;
    }
    if (isRemoved) {
      BotToastUtils.showSuccess(context.t.cmSetRelayRemoved);
    } else {
      BotToastUtils.showError(context.t.cmSetRelayNotSaved);
    }
  }
}

class CommunitiesOwnRelays extends StatelessWidget {
  const CommunitiesOwnRelays({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cubit = context.read<CommunitySettingsCubit>();
    return BlocBuilder<CommunitySettingsCubit, CommunitySettingsState>(
      builder: (context, state) => CommunitiesSettingsSection(
        title: context.t.cmSetOwnTitle,
        description: context.t.cmSetOwnDesc,
        children: [
          if (state.own.isEmpty)
            Text(
              context.t.cmEmptyTitle,
              style: theme.textTheme.labelLarge!.copyWith(
                color: theme.highlightColor,
              ),
            ),
          for (final row in state.own)
            CommunitiesSettingsCard(
              key: ValueKey(row.relay),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: kDefaultPadding / 2,
                children: [
                  _Host(host: row.host),
                  Wrap(
                    spacing: kDefaultPadding / 4,
                    runSpacing: kDefaultPadding / 4,
                    children: [
                      for (final name in row.names)
                        CommunityBadge(icon: LucideIcons.users, label: name),
                    ],
                  ),
                  SwitchRow(
                    title: context.t.cmSetSignIn,
                    desc: context.t.cmSetSignInDesc,
                    val: state.settings.signsInTo(row.relay),
                    onSwitched: (isOn) => unawaited(
                      cubit.setAutoSignIn(row.relay, enabled: isOn),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Host extends StatelessWidget {
  const _Host({required this.host});

  final String host;

  @override
  Widget build(BuildContext context) => Text(
        host,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.titleSmall!.copyWith(
              fontWeight: FontWeight.w700,
            ),
      );
}
