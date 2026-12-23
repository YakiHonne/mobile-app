import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../../../logic/community_room_cubit/community_room_cubit.dart';
import '../../../../models/community_models.dart';
import '../../../../models/community_posts.dart';
import '../../../../utils/utils.dart';
import '../chat/community_event_card.dart';
import '../community_common.dart';
import 'community_post_helpers.dart';

class CommunityPollBody extends HookWidget {
  const CommunityPollBody({super.key, required this.message, this.onSent});

  final CommunityMessage message;
  final ValueChanged<GroupSendResult>? onSent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final poll = useMemoized(
      () => CommunityPoll.of(message.event),
      [message.event.id],
    );
    final draft = useState<Set<String>?>(null);
    final isSending = useState(false);
    useRebuildAt(poll.endsAt);

    final isEnded = poll.isEndedAt(DateTime.now());
    final canVote = context.select<CommunityRoomCubit, bool>(
          (cubit) => cubit.state.canPost(EventKind.NIP88_POLL_RESPONSE),
        ) &&
        !isEnded;
    final mine = message.votes[currentSigner?.getPublicKey()] ?? const {};
    final selected = draft.value ?? mine;
    final voters = message.votes.length;

    Future<void> vote(Set<String> options) async {
      if (isSending.value) {
        return;
      }
      draft.value = options;
      isSending.value = true;
      final result =
          await context.read<CommunityRoomCubit>().vote(message.event, options);
      if (!context.mounted) {
        return;
      }
      isSending.value = false;
      draft.value = null;
      if (checkCommunityPost(context, result)) {
        onSent?.call(result!);
      }
    }

    void onOption(String id) {
      if (isSending.value) {
        return;
      }
      if (poll.isMultiple) {
        draft.value = selected.contains(id)
            ? ({...selected}..remove(id))
            : {...selected, id};
      } else if (!mine.contains(id)) {
        unawaited(vote({id}));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: kDefaultPadding / 2.5,
      children: [
        if (poll.question.isNotEmpty)
          Text(
            poll.question,
            style: theme.textTheme.bodyMedium!.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        for (final option in poll.options)
          _PollOption(
            label: option.label,
            share: voters == 0
                ? 0
                : message.votes.values
                        .where((v) => v.contains(option.id))
                        .length /
                    voters,
            isSelected: selected.contains(option.id),
            isMultiple: poll.isMultiple,
            onTap: canVote ? () => onOption(option.id) : null,
          ),
        if (canVote &&
            poll.isMultiple &&
            draft.value != null &&
            draft.value!.isNotEmpty &&
            !setEquals(draft.value, mine))
          SizedBox(
            width: double.infinity,
            child: TextButton(
              style: communityPrimaryButtonStyle(context),
              onPressed:
                  isSending.value ? null : () => unawaited(vote(draft.value!)),
              child: Text(context.t.cmPstVote),
            ),
          ),
        Row(
          spacing: kDefaultPadding / 2,
          children: [
            Expanded(
              child: Text(
                [
                  context.t.votesNumber(number: '$voters'),
                  if (isEnded)
                    context.t.cmPstEnded
                  else if (poll.endsAt case final endsAt?)
                    context.t.cmPstEnds(
                      date: '${communityDateLabel(context, endsAt)}, '
                          '${communityTimeLabel(context, endsAt)}',
                    ),
                ].join(' · '),
                style: theme.textTheme.labelMedium!.copyWith(
                  color: theme.highlightColor,
                ),
              ),
            ),
            if (isSending.value)
              SpinKitCircle(color: theme.primaryColor, size: 16),
          ],
        ),
      ],
    );
  }
}

class _PollOption extends StatelessWidget {
  const _PollOption({
    required this.label,
    required this.share,
    required this.isSelected,
    required this.isMultiple,
    required this.onTap,
  });

  final String label;
  final double share;
  final bool isSelected;
  final bool isMultiple;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(kDefaultPadding / 2);
    final icon = switch ((isMultiple, isSelected)) {
      (true, true) => LucideIcons.squareCheck,
      (true, false) => LucideIcons.square,
      (false, true) => LucideIcons.check,
      (false, false) => null,
    };

    return Semantics(
      button: onTap != null,
      selected: isSelected,
      child: Material(
        color: theme.dividerColor.withValues(alpha: 0.3),
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: isSelected ? theme.primaryColor : theme.dividerColor,
            width: isSelected ? 1 : 0.5,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Positioned.fill(
                child: AnimatedFractionallySizedBox(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                  alignment: AlignmentDirectional.centerStart,
                  widthFactor: share.clamp(0, 1),
                  child: ColoredBox(
                    color: isSelected
                        ? theme.primaryColor.withValues(alpha: 0.3)
                        : theme.dividerColor,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: kDefaultPadding / 1.5,
                  vertical: kDefaultPadding / 2,
                ),
                child: Row(
                  spacing: kDefaultPadding / 2.5,
                  children: [
                    if (icon != null)
                      Icon(
                        icon,
                        size: 16,
                        color: isSelected
                            ? theme.primaryColor
                            : theme.highlightColor,
                      ),
                    Expanded(
                      child: Text(label, style: theme.textTheme.labelLarge),
                    ),
                    Text(
                      '${(share * 100).round()}%',
                      style: theme.textTheme.labelLarge!.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
