import 'package:flutter/material.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../../../models/community_models.dart';
import '../../../../utils/utils.dart';
import '../posts/community_calendar_body.dart';
import '../posts/community_goal_body.dart';
import '../posts/community_poll_body.dart';

String communityDateLabel(BuildContext context, DateTime date) {
  final now = DateTime.now();
  final localizations = MaterialLocalizations.of(context);
  final days = DateTime.utc(now.year, now.month, now.day)
      .difference(DateTime.utc(date.year, date.month, date.day))
      .inDays;
  return switch (days) {
    0 => context.t.cmToday,
    1 => context.t.cmYesterday,
    _ => date.year == now.year
        ? localizations.formatMediumDate(date)
        : localizations.formatShortDate(date),
  };
}

String communityTimeLabel(BuildContext context, DateTime date) =>
    MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(date),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );

class CommunityEventCard extends StatelessWidget {
  const CommunityEventCard({super.key, required this.message, this.onSent});

  final CommunityMessage message;
  final ValueChanged<GroupSendResult>? onSent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(kDefaultPadding / 1.5),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          theme.cardColor,
          theme.scaffoldBackgroundColor,
        ),
        borderRadius: BorderRadius.circular(kDefaultPadding / 1.25),
        border: Border.all(color: theme.dividerColor, width: 0.5),
      ),
      child: switch (message.event.kind) {
        EventKind.NIP88_POLL =>
          CommunityPollBody(message: message, onSent: onSent),
        EventKind.ZAP_GOAL => CommunityGoalBody(event: message.event),
        _ => CommunityCalendarBody(message: message, onSent: onSent),
      },
    );
  }
}
