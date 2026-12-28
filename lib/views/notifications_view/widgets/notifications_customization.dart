import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../common/notifications/push_core.dart';
import '../../../logic/notifications_cubit/customize_notifications_cubit/customize_notifications_cubit.dart';
import '../../../utils/utils.dart';
import '../../settings_view/widgets/settings_text.dart';
import '../../widgets/fluid_scaffold.dart';
import '../../widgets/fluid_switch.dart';

class NotificationsCustomization extends StatelessWidget {
  const NotificationsCustomization({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => CustomizeNotificationsCubit(),
      child: FluidScaffold(
        title: context.t.notifications.capitalizeFirst(),
        body: BlocBuilder<CustomizeNotificationsCubit,
            CustomizeNotificationsState>(
          builder: (context, state) {
            return ListView(
              padding: const EdgeInsets.all(kDefaultPadding / 2).copyWith(
                top: kDefaultPadding / 2 + fluidScaffoldTopInset(context),
              ),
              children: [
                Text(
                  context.t.settingsNotificationsDesc,
                  style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                        color: Theme.of(context).highlightColor,
                      ),
                ),
                const Divider(
                  height: kDefaultPadding * 1.5,
                  thickness: 0.5,
                ),
                SwitchRow(
                  title: context.t.pushNotifications.capitalizeFirst(),
                  desc: context.t.pushNotificationsDesc,
                  val: state.enablePushNotification,
                  onSwitched: (isToggled) {
                    context
                        .read<CustomizeNotificationsCubit>()
                        .setPushNotification();
                  },
                ),
                if (state.enablePushNotification)
                  const PushRegistrationNotice(),
                const Divider(
                  height: kDefaultPadding * 1.5,
                  thickness: 0.5,
                ),
                SwitchRow(
                  title: context.t.maxMentions.capitalizeFirst(),
                  desc: context.t.maxMentionsDesc,
                  val: state.notifMaxMentions,
                  onSwitched: (isToggled) {
                    context
                        .read<CustomizeNotificationsCubit>()
                        .setMaxMentions();
                  },
                ),
                const Divider(
                  height: kDefaultPadding * 1.5,
                  thickness: 0.5,
                ),
                SwitchRow(
                  title: context.t.following.capitalizeFirst(),
                  desc: context.t.followingDesc,
                  val: state.notifFollowings,
                  onSwitched: (isToggled) {
                    context.read<CustomizeNotificationsCubit>().setFollowings();
                  },
                ),
                const SizedBox(
                  height: kDefaultPadding,
                ),
                SwitchRow(
                  title:
                      '${context.t.mentions.capitalizeFirst()} / ${context.t.replies.capitalizeFirst()}',
                  desc: context.t.mentionsDesc,
                  val: state.notifMentionsReplies,
                  onSwitched: (isToggled) {
                    context
                        .read<CustomizeNotificationsCubit>()
                        .setMentionsReplies();
                  },
                ),
                const SizedBox(
                  height: kDefaultPadding,
                ),
                SwitchRow(
                  title: context.t.highlights.capitalizeFirst(),
                  desc: context.t.highlightsDesc,
                  val: state.notifHighlights,
                  onSwitched: (isToggled) {
                    context.read<CustomizeNotificationsCubit>().setHighlights();
                  },
                ),
                const SizedBox(height: kDefaultPadding),
                SwitchRow(
                  title: context.t.reactions.capitalizeFirst(),
                  desc: context.t.reactionsDesc,
                  val: state.notifReactions,
                  onSwitched: (isToggled) {
                    context.read<CustomizeNotificationsCubit>().setReactions();
                  },
                ),
                const SizedBox(
                  height: kDefaultPadding,
                ),
                SwitchRow(
                  title: context.t.reposts.capitalizeFirst(),
                  desc: context.t.repostsDesc,
                  val: state.notifReposts,
                  onSwitched: (isToggled) {
                    context.read<CustomizeNotificationsCubit>().setReposts();
                  },
                ),
                const SizedBox(
                  height: kDefaultPadding,
                ),
                SwitchRow(
                  title: context.t.zaps.capitalizeFirst(),
                  desc: context.t.zapDesc,
                  val: state.notifZaps,
                  onSwitched: (isToggled) {
                    context.read<CustomizeNotificationsCubit>().setZaps();
                  },
                ),
                const SizedBox(
                  height: kDefaultPadding,
                ),
                SwitchRow(
                  title: context.t.privateMessages.capitalizeFirst(),
                  desc: context.t.privateMessagesDesc,
                  val: state.notifPrivateMessage,
                  onSwitched: (isToggled) {
                    context
                        .read<CustomizeNotificationsCubit>()
                        .setPrivateMessages();
                  },
                ),
                const Divider(
                  height: kDefaultPadding * 1.5,
                  thickness: 0.5,
                ),
                SwitchRow(
                  title: context.t.notifDigestTitle,
                  desc: context.t.notifDigestDesc,
                  val: state.notifDigest,
                  onSwitched:
                      context.read<CustomizeNotificationsCubit>().setDigest,
                ),
                const SizedBox(
                  height: kDefaultPadding,
                ),
                SwitchRow(
                  title: context.t.notifNewsTitle,
                  desc: context.t.notifNewsDesc,
                  val: state.notifNews,
                  onSwitched:
                      context.read<CustomizeNotificationsCubit>().setNews,
                ),
                const SizedBox(
                  height: kBottomNavigationBarHeight,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class PushRegistrationNotice extends StatelessWidget {
  const PushRegistrationNotice({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: PushCore.sharedInstance.registration.isFailing,
      builder: (context, isFailing, _) {
        if (!isFailing) {
          return const SizedBox.shrink();
        }

        final color = Theme.of(context).colorScheme.error;

        return Padding(
          padding: const EdgeInsets.only(top: kDefaultPadding / 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: kDefaultPadding / 2,
            children: [
              Icon(LucideIcons.bellOff, size: 18, color: color),
              Expanded(
                child: Text(
                  context.t.pushRegistrationFailed,
                  style: Theme.of(context)
                      .textTheme
                      .labelLarge!
                      .copyWith(color: color),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class SwitchRow extends StatelessWidget {
  const SwitchRow({
    super.key,
    required this.title,
    required this.onSwitched,
    required this.val,
    this.desc = '',
  });

  final String title;
  final String desc;
  final Function(bool) onSwitched;
  final bool val;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: kDefaultPadding / 4,
      children: [
        Expanded(
          child: TitleDescriptionComponent(
            title: title,
            description: desc,
          ),
        ),
        Transform.scale(
          scale: 0.8,
          child: FluidSwitch(
            value: val,
            activeTrackColor: Theme.of(context).primaryColor,
            onChanged: onSwitched,
          ),
        ),
      ],
    );
  }
}
