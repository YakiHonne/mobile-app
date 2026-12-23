import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../../../logic/community_room_cubit/community_room_cubit.dart';
import '../../../../models/community_models.dart';
import '../../../../models/community_posts.dart';
import '../../../../utils/utils.dart';
import '../../../widgets/overlapping_avatars.dart';
import '../chat/community_event_card.dart';
import '../chat/community_preview_text.dart';
import '../community_common.dart';
import 'community_post_helpers.dart';

String communityEventTimeLabel(BuildContext context, Event event) {
  final start = communityEventStart(event);
  if (start == null) {
    return '';
  }
  final end = communityEventEnd(event);
  final hasEnd = end != null && end.isAfter(start);

  if (event.kind == EventKind.CALENDAR_DATE_EVENT) {
    final lastDay =
        hasEnd ? DateTime(end.year, end.month, end.day - 1) : start;
    return [
      communityDateLabel(context, start),
      if (lastDay.isAfter(start)) ' – ${communityDateLabel(context, lastDay)}',
      ', ${context.t.cmPstAllDay}',
    ].join();
  }

  String full(DateTime date) =>
      '${communityDateLabel(context, date)}, '
      '${communityTimeLabel(context, date)}';
  return !hasEnd
      ? full(start)
      : '${full(start)} – '
          '${DateUtils.isSameDay(start, end) ? communityTimeLabel(context, end) : full(end)}';
}

class CommunityCalendarBody extends HookWidget {
  const CommunityCalendarBody({super.key, required this.message, this.onSent});

  final CommunityMessage message;
  final ValueChanged<GroupSendResult>? onSent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final event = message.event;
    final sending = useState<CommunityRsvp?>(null);
    useRebuildAt(communityEventOverAt(event));

    final canAnswer = context.select<CommunityRoomCubit, bool>(
          (cubit) => cubit.state.canPost(EventKind.CALENDAR_RSVP),
        ) &&
        !isCommunityEventOver(event, DateTime.now());
    final mine = message.answers[currentSigner?.getPublicKey()];
    final going = [
      for (final answer in message.answers.entries)
        if (answer.value == CommunityRsvp.going) answer.key,
    ];
    final start = communityEventStart(event);
    final location = communityTagValue(event, 'location');
    final details = event.content.trim();
    final title = communityTitleOf(event);

    Future<void> answer(CommunityRsvp value) async {
      if (sending.value != null || value == mine) {
        return;
      }
      sending.value = value;
      final result =
          await context.read<CommunityRoomCubit>().answer(event, value);
      if (!context.mounted) {
        return;
      }
      sending.value = null;
      if (checkCommunityPost(context, result)) {
        onSent?.call(result!);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: kDefaultPadding / 2,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: kDefaultPadding / 1.5,
          children: [
            if (start != null) _DateTile(date: start),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: kDefaultPadding / 4,
                children: [
                  if (title.isNotEmpty)
                    Text(
                      title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium!.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  if (start != null)
                    _detail(
                      theme,
                      LucideIcons.clock,
                      communityEventTimeLabel(context, event),
                    ),
                  if (location != null)
                    _detail(theme, LucideIcons.mapPin, location),
                ],
              ),
            ),
          ],
        ),
        if (details.isNotEmpty && details != title)
          Text(
            details,
            maxLines: 6,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelLarge!.copyWith(
              color: theme.highlightColor,
            ),
          ),
        if (going.isNotEmpty)
          Row(
            spacing: kDefaultPadding / 2,
            children: [
              OverlappingAvatars(pubkeys: going),
              Expanded(
                child: Text(
                  context.t.cmPstGoingCount(number: '${going.length}'),
                  style: theme.textTheme.labelLarge!.copyWith(
                    color: theme.highlightColor,
                  ),
                ),
              ),
            ],
          ),
        if (canAnswer)
          Row(
            spacing: kDefaultPadding / 3,
            children: [
              for (final value in CommunityRsvp.values)
                Expanded(
                  child: _AnswerButton(
                    label: _label(context, value),
                    isSelected: (sending.value ?? mine) == value,
                    isSending: sending.value == value,
                    onPressed: () => unawaited(answer(value)),
                  ),
                ),
            ],
          ),
      ],
    );
  }

  static String _label(BuildContext context, CommunityRsvp value) =>
      switch (value) {
        CommunityRsvp.going => context.t.cmPstGoing,
        CommunityRsvp.maybe => context.t.cmPstMaybe,
        CommunityRsvp.declined => context.t.cmPstCantGo,
      };

  static Widget _detail(ThemeData theme, IconData icon, String text) => Row(
        spacing: kDefaultPadding / 3,
        children: [
          Icon(icon, size: 14, color: theme.highlightColor),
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

class _AnswerButton extends StatelessWidget {
  const _AnswerButton({
    required this.label,
    required this.isSelected,
    required this.isSending,
    required this.onPressed,
  });

  final String label;
  final bool isSelected;
  final bool isSending;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final style = isSelected
        ? communityPrimaryButtonStyle(context)
        : communitySecondaryButtonStyle(context);

    return Semantics(
      selected: isSelected,
      child: TextButton(
        onPressed: onPressed,
        style: style.copyWith(
          shape: const WidgetStatePropertyAll(StadiumBorder()),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: kDefaultPadding / 2.5),
          ),
        ),
        child: isSending
            ? const SpinKitCircle(color: kWhite, size: 16)
            : FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: kDefaultPadding / 5,
                  children: [
                    if (isSelected) const Icon(LucideIcons.check, size: 14),
                    Text(label, maxLines: 1),
                  ],
                ),
              ),
      ),
    );
  }
}

class _DateTile extends StatelessWidget {
  const _DateTile({required this.date});

  static const double _width = 50;

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final month = DateFormat.MMM(
      DateFormat.localeExists(locale) ? locale : null,
    ).format(date);

    return ExcludeSemantics(
      child: Container(
        width: _width,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(kDefaultPadding / 2),
          border: Border.all(color: theme.dividerColor, width: 0.5),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: double.infinity,
              color: theme.primaryColor,
              padding: const EdgeInsets.symmetric(
                vertical: kDefaultPadding / 10,
                horizontal: kDefaultPadding / 5,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  month,
                  style: theme.textTheme.labelMedium!.copyWith(
                    color: kWhite,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                vertical: kDefaultPadding / 5,
              ),
              child: Text(
                '${date.day}',
                style: theme.textTheme.titleMedium!.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
