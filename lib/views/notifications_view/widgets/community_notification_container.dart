import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../../logic/community_room_cubit/community_timeline.dart';
import '../../../models/community_notification.dart';
import '../../../models/event_relation.dart';
import '../../../utils/utils.dart';
import '../../communities_view/community_page.dart';
import '../../communities_view/widgets/chat/community_preview_text.dart';
import '../../widgets/data_providers.dart';
import 'notification_image_container.dart';

class CommunityNotificationContainer extends HookWidget {
  const CommunityNotificationContainer({
    super.key,
    required this.event,
    this.filterButton,
    this.isRestored = false,
  });

  final Event event;
  final Widget? filterButton;
  final bool isRestored;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final notification = communityNotifications.of(event);
    final relation = useMemoized(
      () => EventRelation.fromEvent(event),
      [event.id],
    );
    final message = useMemoized(
      () => CommunityTimeline().messageOf(event),
      [event.id],
    );
    useEffect(
      () {
        metadataCubit.requestMetadata(event.pubkey);
        return null;
      },
      [event.pubkey],
    );
    if (notification == null) {
      return const SizedBox.shrink();
    }

    final type = CommunityNotification.typeOf(
      event,
      currentSigner?.getPublicKey() ?? '',
    );
    final community = notification.name;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => openCommunity(context, notification.groupId),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: kDefaultPadding / 2),
        child: MetadataProvider(
          pubkey: event.pubkey,
          child: (metadata, _) {
            final name = metadata.getName().trim();
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: kDefaultPadding / 2,
              children: [
                Opacity(
                  opacity: isRestored ? 0.4 : 1,
                  child: NotificationImageContainer(
                    metadata: metadata,
                    event: relation,
                    isReply: type != CommunityNotificationType.mention,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: kDefaultPadding / 8,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              StringUtil.formatTimeDifference(message.date),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelMedium!.copyWith(
                                color: theme.highlightColor,
                              ),
                            ),
                          ),
                          if (filterButton != null) filterButton!,
                        ],
                      ),
                      Text(
                        switch (type) {
                          CommunityNotificationType.reply =>
                            context.t.cmSetReplied(
                              name: name,
                              community: community,
                            ),
                          CommunityNotificationType.mention =>
                            context.t.cmSetMentioned(
                              name: name,
                              community: community,
                            ),
                          CommunityNotificationType.message =>
                            context.t.cmSetWrote(
                              name: name,
                              community: community,
                            ),
                        },
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall!.copyWith(
                          fontWeight: FontWeight.w600,
                          color: isRestored ? theme.highlightColor : null,
                        ),
                      ),
                      if (isRestored)
                        Text(
                          context.t.spamRestored,
                          style: theme.textTheme.labelMedium!.copyWith(
                            color: theme.highlightColor,
                          ),
                        )
                      else
                        CommunityPreviewText(
                          text: communityTitleOf(
                            message.event,
                            text: message.text,
                          ),
                          tags: filterButton == null
                              ? message.event.tags
                              : const [],
                          loadPeople: filterButton == null,
                          style: theme.textTheme.labelMedium!.copyWith(
                            color: theme.highlightColor,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
