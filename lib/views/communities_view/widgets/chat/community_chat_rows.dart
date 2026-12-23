import 'package:equatable/equatable.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';

import '../../../../models/community_models.dart';

const communityGroupingGap = Duration(minutes: 5);

sealed class CommunityChatRow extends Equatable {
  const CommunityChatRow();

  String get id;
}

class CommunityMessageRow extends CommunityChatRow {
  const CommunityMessageRow({
    required this.message,
    required this.isMine,
    required this.isFirst,
    required this.isLast,
  });

  final CommunityMessage message;
  final bool isMine;
  final bool isFirst;
  final bool isLast;

  @override
  String get id => message.event.id;

  @override
  List<Object?> get props => [message, isMine, isFirst, isLast];
}

class CommunityPendingRow extends CommunityChatRow {
  const CommunityPendingRow({
    required this.pending,
    required this.isFirst,
    required this.isLast,
  });

  final CommunityPendingMessage pending;
  final bool isFirst;
  final bool isLast;

  @override
  String get id => 'pending-${pending.localId}';

  @override
  List<Object?> get props => [pending, isFirst, isLast];
}

class CommunityDayRow extends CommunityChatRow {
  const CommunityDayRow(this.day);

  final DateTime day;

  @override
  String get id => 'day-${day.year}-${day.month}-${day.day}';

  @override
  List<Object?> get props => [day];
}

class CommunityNewMessagesRow extends CommunityChatRow {
  const CommunityNewMessagesRow();

  @override
  String get id => 'new-messages';

  @override
  List<Object?> get props => const [];
}

typedef _Entry = ({
  CommunityMessage? message,
  CommunityPendingMessage? pending,
  String? author,
  DateTime date,
});

List<CommunityChatRow> buildCommunityChatRows({
  required List<CommunityMessage> messages,
  required List<CommunityPendingMessage> pending,
  required int? lastReadAtOpen,
  required String? me,
  required DateTime now,
}) {
  final newest = messages.firstOrNull?.date;
  final pendingDate = newest != null && newest.isAfter(now) ? newest : now;
  final entries = <_Entry>[
    for (final message in messages.reversed)
      (
        message: message,
        pending: null,
        author: message.event.pubkey,
        date: message.date,
      ),
    for (final item in pending)
      (message: null, pending: item, author: me, date: pendingDate),
  ];
  final firstNew = lastReadAtOpen == null
      ? -1
      : entries.indexWhere(
          (e) =>
              e.message != null &&
              e.author != me &&
              e.message!.event.createdAt > lastReadAtOpen,
        );

  bool startsGroup(int index) {
    if (index == 0 || index == firstNew) {
      return true;
    }
    final entry = entries[index];
    final previous = entries[index - 1];
    return entry.author != previous.author ||
        !isSameCommunityDay(entry.date, previous.date) ||
        entry.date.difference(previous.date) > communityGroupingGap;
  }

  final rows = <CommunityChatRow>[];
  for (var i = 0; i < entries.length; i++) {
    final entry = entries[i];
    if (i == 0 || !isSameCommunityDay(entry.date, entries[i - 1].date)) {
      final date = entry.date;
      rows.add(CommunityDayRow(DateTime(date.year, date.month, date.day)));
    }
    if (i == firstNew) {
      rows.add(const CommunityNewMessagesRow());
    }
    final isFirst = startsGroup(i);
    final isLast = i == entries.length - 1 || startsGroup(i + 1);
    rows.add(
      entry.message != null
          ? CommunityMessageRow(
              message: entry.message!,
              isMine: me != null && entry.author == me,
              isFirst: isFirst,
              isLast: isLast,
            )
          : CommunityPendingRow(
              pending: entry.pending!,
              isFirst: isFirst,
              isLast: isLast,
            ),
    );
  }
  return rows.reversed.toList();
}

bool isSameCommunityDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

int newerCommunityRowsCount(
  List<CommunityChatRow> rows,
  CommunityMessage? pivot,
) {
  if (pivot == null) {
    return 0;
  }
  final index = rows.indexWhere(
    (row) =>
        row is CommunityMessageRow && !_isNewer(row.message.event, pivot.event),
  );
  return index == -1 ? 0 : index;
}

bool _isNewer(Event event, Event pivot) => event.createdAt == pivot.createdAt
    ? event.id.compareTo(pivot.id) < 0
    : event.createdAt > pivot.createdAt;

int activeCommunityPinSegment({
  required int index,
  required int total,
  required int segments,
}) =>
    total == 0 ? 0 : (index * segments) ~/ total;
