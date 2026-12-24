import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/models/models.dart';

import '../../logic/community_settings_cubit/community_settings_cubit.dart';
import '../../models/community_settings.dart';
import '../../utils/utils.dart';
import '../communities_view/widgets/community_access_options.dart';
import '../communities_view/widgets/community_common.dart';
import '../widgets/fluid_scaffold.dart';
import 'widgets/communities_settings_relays.dart';
import 'widgets/settings_text.dart';

class CommunitiesSettingsView extends StatelessWidget {
  const CommunitiesSettingsView({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => CommunitySettingsCubit(),
        child: const CommunitiesSettingsContent(),
      );
}

class CommunitiesSettingsContent extends StatelessWidget {
  const CommunitiesSettingsContent({super.key});

  @override
  Widget build(BuildContext context) {
    return FluidScaffold(
      title: context.t.cmTitle,
      body: Builder(
        builder: (context) => ListView(
          padding: EdgeInsets.symmetric(
            horizontal: communitySideInset(context, min: kDefaultPadding / 2),
          ).copyWith(
            top: kDefaultPadding / 2 + fluidScaffoldTopInset(context),
            bottom: kBottomNavigationBarHeight +
                MediaQuery.paddingOf(context).bottom,
          ),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: const [
            _HowItWorks(),
            _CreateRelay(),
            CommunitiesAddedRelays(),
            _Notifications(),
            CommunitiesOwnRelays(),
          ],
        ),
      ),
    );
  }
}

class CommunitiesSettingsSection extends StatelessWidget {
  const CommunitiesSettingsSection({
    super.key,
    required this.title,
    required this.description,
    required this.children,
  });

  final String title;
  final String description;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: kDefaultPadding * 1.25),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: kDefaultPadding / 2,
          children: [
            TitleDescriptionComponent(title: title, description: description),
            ...children,
          ],
        ),
      );
}

class CommunitiesSettingsCard extends StatelessWidget {
  const CommunitiesSettingsCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(kDefaultPadding / 1.5),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(kDefaultPadding / 1.25),
        border: Border.all(color: theme.dividerColor, width: 0.5),
      ),
      child: child,
    );
  }
}

class _HowItWorks extends StatelessWidget {
  const _HowItWorks();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return CommunitiesSettingsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: kDefaultPadding / 1.5,
        children: [
          Text(
            context.t.cmSetHowTitle,
            style: theme.textTheme.bodyMedium!.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          for (final (icon, text) in [
            (LucideIcons.server, context.t.cmSetHowHome),
            (LucideIcons.users, context.t.cmSetHowJoin),
            (LucideIcons.search, context.t.cmSetHowBrowse),
          ])
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: kDefaultPadding / 1.5,
              children: [
                Icon(icon, size: 20, color: theme.primaryColor),
                Expanded(
                  child: Text(
                    text,
                    style: theme.textTheme.labelLarge!.copyWith(
                      color: theme.highlightColor,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _CreateRelay extends StatelessWidget {
  const _CreateRelay();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CommunitySettingsCubit>();
    return BlocBuilder<CommunitySettingsCubit, CommunitySettingsState>(
      builder: (context, state) => CommunitiesSettingsSection(
        title: context.t.cmSetCreateTitle,
        description: context.t.cmSetCreateDesc,
        children: [
          for (final relay in state.createRelays)
            CommunityOptionCard(
              isSelected: relay == state.settings.createRelay,
              onTap: () => unawaited(cubit.setCreateRelay(relay)),
              child: _OptionLabel(
                title: GroupId('', relay).host,
                description:
                    relay == CommunitySettings.defaultNewCommunitiesRelay
                        ? context.t.cmRelayPremiumDesc
                        : state.isOwn(relay)
                            ? context.t.cmRelayFromYours
                            : null,
              ),
            ),
        ],
      ),
    );
  }
}

class _Notifications extends StatelessWidget {
  const _Notifications();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CommunitySettingsCubit>();
    return BlocSelector<CommunitySettingsCubit, CommunitySettingsState,
        CommunityNotificationsMode>(
      selector: (state) => state.settings.notifications,
      builder: (context, selected) => CommunitiesSettingsSection(
        title: context.t.cmSetNotifTitle,
        description: context.t.cmSetNotifDesc,
        children: [
          for (final mode in CommunityNotificationsMode.values)
            CommunityOptionCard(
              isSelected: mode == selected,
              onTap: () => unawaited(cubit.setNotifications(mode)),
              child: _OptionLabel(
                title: switch (mode) {
                  CommunityNotificationsMode.every => context.t.cmSetNotifEvery,
                  CommunityNotificationsMode.mentions =>
                    context.t.cmSetNotifMentions,
                  CommunityNotificationsMode.off => context.t.cmSetNotifOff,
                },
                description: switch (mode) {
                  CommunityNotificationsMode.every =>
                    context.t.cmSetNotifEveryDesc,
                  CommunityNotificationsMode.mentions =>
                    context.t.recommended.capitalizeFirst(),
                  CommunityNotificationsMode.off =>
                    context.t.cmSetNotifOffDesc,
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _OptionLabel extends StatelessWidget {
  const _OptionLabel({required this.title, this.description});

  final String title;
  final String? description;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: kDefaultPadding / 5,
      children: [
        Text(
          title,
          style: theme.textTheme.titleSmall!.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        if (description != null)
          Text(
            description!,
            style: theme.textTheme.labelLarge!.copyWith(
              color: theme.highlightColor,
            ),
          ),
      ],
    );
  }
}
