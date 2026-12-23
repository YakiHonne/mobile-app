import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../../../models/community_models.dart';
import '../../../../utils/utils.dart';
import '../community_common.dart';
import 'community_preview_text.dart';

BigInt? communityGoalSats(Event event) {
  final millisats = BigInt.tryParse(communityTagValue(event, 'amount') ?? '');
  return millisats == null || millisats <= BigInt.zero
      ? null
      : millisats ~/ BigInt.from(1000);
}

DateTime? communityEventStart(Event event) {
  final start = communityTagValue(event, 'start');
  if (start == null) {
    return null;
  }
  if (event.kind == EventKind.CALENDAR_DATE_EVENT) {
    return DateTime.tryParse(start);
  }
  final seconds = int.tryParse(start);
  return seconds == null || seconds.abs() > 8640000000000
      ? null
      : DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
}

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
  const CommunityEventCard({super.key, required this.event});

  final Event event;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (label, icon) = switch (event.kind) {
      EventKind.NIP88_POLL => (context.t.cmPoll, LucideIcons.chartBarBig),
      EventKind.ZAP_GOAL => (context.t.cmZapGoal, LucideIcons.zap),
      _ => (context.t.cmEvent, LucideIcons.calendar),
    };
    final title = communityTitleOf(event);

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: kDefaultPadding / 2.5,
        children: [
          CommunityBadge(label: label, icon: icon, isAccent: true),
          if (title.isNotEmpty)
            Text(
              title,
              maxLines: 6,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium!.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ...switch (event.kind) {
            EventKind.NIP88_POLL => _options(theme),
            EventKind.ZAP_GOAL => _target(context, theme),
            _ => _details(context, theme),
          },
        ],
      ),
    );
  }

  List<Widget> _options(ThemeData theme) => [
        for (final tag in event.tags)
          if (tag.length > 2 && tag[0] == 'option')
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: kDefaultPadding / 1.5,
                vertical: kDefaultPadding / 2.5,
              ),
              decoration: BoxDecoration(
                color: theme.dividerColor.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(kDefaultPadding / 2),
              ),
              child: Text(tag[2], style: theme.textTheme.labelLarge),
            ),
      ];

  List<Widget> _target(BuildContext context, ThemeData theme) {
    final sats = communityGoalSats(event);
    return [
      if (sats != null)
        Text(
          '${_amount(context, sats)} ${context.t.sats.toLowerCase()}',
          style: theme.textTheme.titleLarge!.copyWith(
            color: theme.primaryColor,
            fontWeight: FontWeight.w700,
          ),
        ),
    ];
  }

  String _amount(BuildContext context, BigInt sats) => sats.isValidInt
      ? MaterialLocalizations.of(context).formatDecimal(sats.toInt())
      : '$sats';

  List<Widget> _details(BuildContext context, ThemeData theme) {
    final start = communityEventStart(event);
    final location = communityTagValue(event, 'location');
    final hasTime = event.kind == EventKind.CALENDAR_TIME_EVENT;
    return [
      if (start != null)
        _detail(
          theme,
          LucideIcons.calendar,
          [
            communityDateLabel(context, start),
            if (hasTime) communityTimeLabel(context, start),
          ].join(', '),
        ),
      if (location != null) _detail(theme, LucideIcons.mapPin, location),
    ];
  }

  Widget _detail(ThemeData theme, IconData icon, String text) => Row(
        spacing: kDefaultPadding / 2.5,
        children: [
          Icon(icon, size: 15, color: theme.highlightColor),
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelLarge!.copyWith(
                color: theme.highlightColor,
              ),
            ),
          ),
        ],
      );
}
