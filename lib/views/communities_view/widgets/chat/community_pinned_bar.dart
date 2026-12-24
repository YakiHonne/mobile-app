import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../../../logic/community_room_cubit/community_room_cubit.dart';
import '../../../../logic/community_room_cubit/community_timeline.dart';
import '../../../../utils/utils.dart';
import '../community_common.dart';
import 'community_chat_rows.dart';
import 'community_preview_text.dart';

class CommunityPinnedBar extends HookWidget {
  const CommunityPinnedBar({super.key, required this.onOpen});

  final ValueChanged<Event> onOpen;

  @override
  Widget build(BuildContext context) {
    final position = useState(0);

    return BlocBuilder<CommunityRoomCubit, CommunityRoomState>(
      buildWhen: (previous, current) =>
          previous.pins != current.pins ||
          previous.pinnedEvents != current.pinnedEvents,
      builder: (context, state) {
        final events = state.activePins(DateTime.now());
        if (events.isEmpty) {
          return const SizedBox.shrink();
        }
        final index = position.value % events.length;
        return CommunityPinnedItem(
          event: events[index],
          index: index,
          total: events.length,
          onTap: () {
            onOpen(events[index]);
            position.value = (index + 1) % events.length;
          },
        );
      },
    );
  }
}

class CommunityPinnedItem extends StatelessWidget {
  const CommunityPinnedItem({
    super.key,
    required this.event,
    required this.index,
    required this.total,
    required this.onTap,
  });

  static const int _maxSegments = 5;
  static const double height = 54;

  final Event event;
  final int index;
  final int total;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final segments = math.min(total, _maxSegments);
    final active = activeCommunityPinSegment(
      index: index,
      total: total,
      segments: segments,
    );
    final icon = switch (event.kind) {
      EventKind.ZAP_GOAL => LucideIcons.zap,
      EventKind.NIP88_POLL => LucideIcons.chartBarBig,
      EventKind.CALENDAR_DATE_EVENT ||
      EventKind.CALENDAR_TIME_EVENT =>
        LucideIcons.calendar,
      _ => LucideIcons.pin,
    };

    return Material(
      color: Color.alphaBlend(theme.cardColor, theme.scaffoldBackgroundColor),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kDefaultPadding / 1.25),
        side: BorderSide(color: theme.dividerColor, width: 0.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(
            horizontal: kDefaultPadding / 1.25,
            vertical: kDefaultPadding / 2.5,
          ),
          child: Row(
            spacing: kDefaultPadding / 2,
            children: [
              SizedBox(
                width: 3,
                height: 32,
                child: Column(
                  spacing: 3,
                  children: [
                    for (var i = 0; i < segments; i++)
                      Expanded(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: i == active
                                ? theme.primaryColor
                                : theme.dividerColor,
                            borderRadius: BorderRadius.circular(2),
                          ),
                          child: const SizedBox(width: 3),
                        ),
                      ),
                  ],
                ),
              ),
              Icon(icon, size: 18, color: theme.primaryColor),
              Expanded(
                child: CommunityFitHeight(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.t.cmPinnedOf(
                          index: '${index + 1}',
                          total: '$total',
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium!.copyWith(
                          color: theme.highlightColor,
                        ),
                      ),
                      CommunityPreviewText(
                        text: communityTitleOf(
                          event,
                          text: CommunityTimeline().messageOf(event).text,
                        ),
                        tags: event.tags,
                        style: theme.textTheme.labelLarge!.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
