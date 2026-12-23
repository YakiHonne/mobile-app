import 'package:equatable/equatable.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import 'community_models.dart';

const communityCalendarKinds = [
  EventKind.CALENDAR_DATE_EVENT,
  EventKind.CALENDAR_TIME_EVENT,
];

bool isCommunityCalendarEvent(Event event) =>
    communityCalendarKinds.contains(event.kind);

String communityAddressOf(Event event) =>
    '${event.kind}:${event.pubkey}:${communityTagValue(event, 'd') ?? ''}';

DateTime? communityDateFromSeconds(String? value) {
  final seconds = int.tryParse(value ?? '');
  return seconds == null || seconds.abs() > 8640000000000
      ? null
      : DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
}

class CommunityPollOption extends Equatable {
  const CommunityPollOption(this.id, this.label);

  final String id;
  final String label;

  @override
  List<Object?> get props => [id, label];
}

class CommunityPoll {
  const CommunityPoll({
    required this.question,
    required this.options,
    required this.isMultiple,
    required this.endsAt,
  });

  factory CommunityPoll.of(Event event) {
    final labels = <String, String>{};
    for (final tag in event.tags) {
      if (tag.length > 2 && tag[0] == 'option') {
        labels.putIfAbsent(tag[1], () => tag[2]);
      }
    }
    return CommunityPoll(
      question: event.content.trim(),
      options: [
        for (final entry in labels.entries)
          CommunityPollOption(entry.key, entry.value),
      ],
      isMultiple: communityTagValue(event, 'polltype') == 'multiplechoice',
      endsAt: communityDateFromSeconds(communityTagValue(event, 'endsAt')),
    );
  }

  final String question;
  final List<CommunityPollOption> options;
  final bool isMultiple;
  final DateTime? endsAt;

  bool isEndedAt(DateTime date) => endsAt != null && date.isAfter(endsAt!);

  Map<String, Set<String>> count(Iterable<Event> votes) {
    final known = {for (final option in options) option.id};
    final latest = latestCommunityResponses(
      votes.where(
        (vote) => !isEndedAt(
          DateTime.fromMillisecondsSinceEpoch(vote.createdAt * 1000),
        ),
      ),
    );
    final counted = <String, Set<String>>{};
    for (final vote in latest) {
      final chosen = vote.tags
          .where((t) => t.length > 1 && t[0] == 'response')
          .map((t) => t[1])
          .where(known.contains)
          .take(isMultiple ? known.length : 1)
          .toSet();
      if (chosen.isNotEmpty) {
        counted[vote.pubkey] = chosen;
      }
    }
    return counted;
  }
}

enum CommunityRsvp {
  going('accepted'),
  maybe('tentative'),
  declined('declined');

  const CommunityRsvp(this.status);

  final String status;

  static CommunityRsvp? of(Event event) {
    final status = communityTagValue(event, 'status');
    return values.where((v) => v.status == status).firstOrNull;
  }

  static Map<String, CommunityRsvp> count(Iterable<Event> answers) => {
        for (final answer in latestCommunityResponses(answers))
          if (of(answer) case final status?) answer.pubkey: status,
      };
}

List<Event> latestCommunityResponses(Iterable<Event> responses) {
  final latest = <String, Event>{};
  for (final event in responses) {
    final known = latest[event.pubkey];
    if (known == null ||
        event.createdAt > known.createdAt ||
        (event.createdAt == known.createdAt &&
            event.id.compareTo(known.id) < 0)) {
      latest[event.pubkey] = event;
    }
  }
  return latest.values.toList()
    ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
}

BigInt? communityGoalSats(Event event) {
  final millisats = BigInt.tryParse(communityTagValue(event, 'amount') ?? '');
  return millisats == null || millisats <= BigInt.zero
      ? null
      : millisats ~/ BigInt.from(1000);
}

DateTime? communityGoalClosesAt(Event event) => event.kind == EventKind.ZAP_GOAL
    ? communityDateFromSeconds(communityTagValue(event, 'closed_at'))
    : null;

DateTime? communityEventStart(Event event) =>
    _calendarDate(event, communityTagValue(event, 'start'));

DateTime? communityEventEnd(Event event) =>
    _calendarDate(event, communityTagValue(event, 'end'));

DateTime? _calendarDate(Event event, String? value) =>
    event.kind == EventKind.CALENDAR_DATE_EVENT
        ? DateTime.tryParse(value ?? '')
        : communityDateFromSeconds(value);

DateTime? communityEventOverAt(Event event) {
  final start = communityEventStart(event);
  if (start == null) {
    return null;
  }
  final end = communityEventEnd(event);
  if (end != null && end.isAfter(start)) {
    return end;
  }
  return event.kind == EventKind.CALENDAR_DATE_EVENT
      ? DateTime(start.year, start.month, start.day + 1)
      : start;
}

bool isCommunityEventOver(Event event, DateTime now) =>
    !(communityEventOverAt(event)?.isAfter(now) ?? false);
