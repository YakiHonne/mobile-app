import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';

import '../../../logic/notifications_cubit/notifications_cubit.dart';
import '../../../logic/spam_filter/nspam_safety_service.dart';
import '../../../models/community_notification.dart';
import '../../../routes/navigator.dart';
import '../../../utils/utils.dart';
import '../../settings_view/widgets/settings_text.dart';
import '../../widgets/empty_list.dart';
import '../../widgets/fluid_scaffold.dart';
import '../../widgets/fluid_switch.dart';
import '../notifications_view.dart';
import 'community_notification_container.dart';
import 'notification_global_container.dart';

class FilteredNotificationsRow extends StatelessWidget {
  const FilteredNotificationsRow({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => YNavigator.pushPage(
          context,
          (_) => const FilteredNotificationsPage(),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: kDefaultPadding / 1.5),
          child: Row(
            children: [
              SizedBox(
                width: 50,
                child: Center(
                  child: Container(
                    width: 45,
                    height: 45,
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: theme.dividerColor,
                        width: 0.5,
                      ),
                    ),
                    child: Icon(
                      LucideIcons.shieldAlert,
                      size: 20,
                      color: theme.primaryColorDark,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: kDefaultPadding / 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.t.filteredNotifications,
                      style: theme.textTheme.labelLarge!.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      context.t.seePotentialSpams(count: count),
                      style: theme.textTheme.labelMedium!.copyWith(
                        color: theme.highlightColor,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                LucideIcons.chevronRightDir,
                size: 20,
                color: theme.highlightColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FilteredNotificationsPage extends HookWidget {
  const FilteredNotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final spamFilter = NSpamSafetyService.instance;
    useListenable(spamFilter);
    final keptIds = useState(const <String>{});

    return FluidScaffold(
      title: context.t.filteredNotifications,
      body: BlocBuilder<NotificationsCubit, NotificationsState>(
        bloc: notificationsCubit,
        builder: (context, state) {
          final events = spamFilter.isEnabled
              ? SelectedNotifications.getUsedEvents(
                  0,
                  state.events
                      .where(
                        (event) =>
                            state.filteredIds.contains(event.id) ||
                            keptIds.value.contains(event.id),
                      )
                      .toList(),
                )
              : const <Event>[];
          metadataCubit.skipNip05(
            events
                .map((event) => event.pubkey)
                .where((pubkey) => !spamFilter.isAuthorSafelisted(pubkey)),
          );

          return ListView.separated(
            padding: EdgeInsets.only(
              top: fluidScaffoldTopInset(context),
              left: kDefaultPadding / 2,
              right: kDefaultPadding / 2,
              bottom: kDefaultPadding + MediaQuery.paddingOf(context).bottom,
            ),
            itemCount: events.isEmpty ? 2 : events.length + 1,
            separatorBuilder: (_, __) => const Divider(
              thickness: 0.5,
              height: 0,
            ),
            itemBuilder: (context, index) {
              if (index == 0) {
                return _filterSwitch(context, spamFilter);
              }
              if (events.isEmpty) {
                return spamFilter.isEnabled
                    ? EmptyList(
                        description: context.t.filteredNotificationsEmpty,
                        icon: LucideIcons.shieldCheck,
                      )
                    : EmptyList(
                        title: context.t.spamFilterOff,
                        description: context.t.spamFilterOffDesc,
                        icon: LucideIcons.shieldOff,
                      );
              }

              final event = events[index - 1];
              final isRestored = spamFilter.isAuthorSafelisted(event.pubkey);
              final button = _NotSpamButton(
                isRestored: isRestored,
                onPressed: () {
                  keptIds.value = {
                    ...keptIds.value,
                    for (final e in events)
                      if (e.pubkey == event.pubkey) e.id,
                  };
                  if (!isRestored) {
                    metadataCubit.resumeNip05(event.pubkey);
                  }
                  unawaited(
                    isRestored
                        ? spamFilter.markAuthorSpam(event.pubkey)
                        : spamFilter.markAuthorNotSpam(event.pubkey),
                  );
                },
              );

              return CommunityNotification.isFromCommunity(event)
                  ? CommunityNotificationContainer(
                      key: ValueKey(event.id),
                      event: event,
                      filterButton: button,
                      isRestored: isRestored,
                    )
                  : NotificationGlobalContainer(
                      key: ValueKey(event.id),
                      mainEvent: event,
                      filterButton: button,
                      isRestored: isRestored,
                    );
            },
          );
        },
      ),
    );
  }

  Widget _filterSwitch(BuildContext context, NSpamSafetyService spamFilter) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: kDefaultPadding / 2,
        vertical: kDefaultPadding / 1.5,
      ),
      child: Row(
        spacing: kDefaultPadding / 4,
        children: [
          Expanded(
            child: TitleDescriptionComponent(
              title: context.t.spamFilter.capitalizeFirst(),
              description: context.t.filteredNotificationsDesc,
            ),
          ),
          Transform.scale(
            scale: 0.8,
            child: FluidSwitch(
              value: spamFilter.isEnabled,
              activeTrackColor: Theme.of(context).primaryColor,
              onChanged: spamFilter.setEnabled,
            ),
          ),
        ],
      ),
    );
  }
}

class _NotSpamButton extends StatelessWidget {
  const _NotSpamButton({required this.isRestored, required this.onPressed});

  final bool isRestored;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = isRestored ? theme.primaryColor : theme.primaryColorDark;

    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(
          color: isRestored ? theme.primaryColor : theme.dividerColor,
          width: 0.8,
        ),
        padding: const EdgeInsets.symmetric(horizontal: kDefaultPadding / 1.5),
        minimumSize: const Size(0, 30),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ).copyWith(overlayColor: desktopNoHoverOverlay(color)),
      child: Text(
        isRestored ? context.t.undo : context.t.notSpam,
        style: theme.textTheme.labelMedium!.copyWith(
          color: color,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
