import 'dart:math' as math;

import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../models/community_models.dart';
import '../../models/community_posts.dart';

class CommunityTimeline {
  static const String heart = '❤️';
  static const int _maxMentions = 9;

  static final RegExp _leadingEvent = RegExp(
    r'^\s*nostr:(?:nevent1|note1)[0-9a-z]+[ \t]*\n?',
    caseSensitive: false,
  );

  static final RegExp _people = RegExp(
    r'nostr:((?:npub1|nprofile1)[0-9a-z]+)',
    caseSensitive: false,
  );

  final Map<String, Event> _messages = {};
  final Set<String> _deleted = {};
  final Map<String, Event> _reactions = {};
  final Map<String, List<CommunityReaction>> _grouped = {};
  final Map<String, Map<String, Event>> _responses = {};

  bool get isEmpty => _messages.isEmpty;

  int? get oldest => _messages.isEmpty
      ? null
      : _messages.values.map((e) => e.createdAt).reduce(math.min);

  Event? get newest => messages().firstOrNull?.event;

  bool isDeleted(String id) => _deleted.contains(id);

  Event? operator [](String id) => _deleted.contains(id) ? null : _messages[id];

  bool add(Event event) {
    if (event.kind == EventKind.GROUP_DELETE_EVENT) {
      final ids = event.tags
          .where((t) => t.length > 1 && t[0] == 'e')
          .map((t) => t[1])
          .where((id) => !_deleted.contains(id))
          .toList();
      return delete(ids);
    }
    if (_deleted.contains(event.id)) {
      return false;
    }
    if (event.kind == EventKind.REACTION) {
      return _addReaction(event);
    }
    if (event.kind == EventKind.NIP88_POLL_RESPONSE ||
        event.kind == EventKind.CALENDAR_RSVP) {
      return _addResponse(event);
    }
    if (!communityMessageKinds.contains(event.kind) &&
        event.kind != EventKind.THREAD &&
        event.kind != EventKind.COMMENT) {
      return false;
    }
    if (_messages.containsKey(event.id) || !_replaceOlderVersion(event)) {
      return false;
    }
    _messages[event.id] = event;
    return true;
  }

  bool _replaceOlderVersion(Event event) {
    if (!isCommunityCalendarEvent(event)) {
      return true;
    }
    final address = communityAddressOf(event);
    final known = _messages.values
        .where(
          (e) =>
              isCommunityCalendarEvent(e) && communityAddressOf(e) == address,
        )
        .firstOrNull;
    if (known == null) {
      return true;
    }
    if (known.createdAt > event.createdAt) {
      return false;
    }
    _messages.remove(known.id);
    return true;
  }

  bool _addResponse(Event event) {
    final target = event.kind == EventKind.CALENDAR_RSVP
        ? communityTagValue(event, 'a') ?? _targetOf(event)
        : _targetOf(event);
    if (target == null) {
      return false;
    }
    final responses = _responses[target] ??= {};
    if (responses.containsKey(event.id)) {
      return false;
    }
    responses[event.id] = event;
    return true;
  }

  Iterable<Event> _responsesTo(String target, int kind) =>
      (_responses[target]?.values ?? const <Event>[])
          .where((e) => e.kind == kind);

  int? lastResponseAt(Event target, int kind, String? pubkey) => [
        ..._responsesTo(target.id, kind),
        if (isCommunityCalendarEvent(target))
          ..._responsesTo(communityAddressOf(target), kind),
      ]
          .where((e) => e.pubkey == pubkey)
          .map((e) => e.createdAt)
          .fold<int?>(null, (a, b) => a == null ? b : math.max(a, b));

  static List<Filter> responseFilters(Iterable<Event> events) {
    final polls = [
      for (final event in events)
        if (event.kind == EventKind.NIP88_POLL) event.id,
    ];
    final addresses = [
      for (final event in events)
        if (isCommunityCalendarEvent(event)) communityAddressOf(event),
    ];
    return [
      if (polls.isNotEmpty)
        Filter(kinds: [EventKind.NIP88_POLL_RESPONSE], e: polls),
      if (addresses.isNotEmpty)
        Filter(kinds: [EventKind.CALENDAR_RSVP], a: addresses),
    ];
  }

  bool delete(Iterable<String> ids) {
    var changed = false;
    for (final id in ids) {
      changed = _deleted.add(id) || changed;
      _messages.remove(id);
      final reaction = _reactions.remove(id);
      if (reaction != null) {
        _grouped.remove(_targetOf(reaction));
      }
      for (final responses in _responses.values) {
        responses.remove(id);
      }
    }
    return changed;
  }

  List<CommunityMessage> messages({bool Function(Event event)? hide}) {
    final events = _messages.values
        .where((e) => !(hide?.call(e) ?? false))
        .toList()
      ..sort((a, b) {
        final byDate = b.createdAt.compareTo(a.createdAt);
        return byDate != 0 ? byDate : a.id.compareTo(b.id);
      });
    return [for (final event in events) messageOf(event)];
  }

  CommunityMessage messageOf(Event event) {
    final parent = event.kind == EventKind.CHAT_MESSAGE
        ? event.tags
            .where((t) => t.length > 1 && t[0] == 'q' && !t[1].contains(':'))
            .firstOrNull
        : null;
    return CommunityMessage(
      event: event,
      reactions: reactionsOf(event.id),
      votes: event.kind == EventKind.NIP88_POLL
          ? CommunityPoll.of(event).count(
              _responsesTo(event.id, EventKind.NIP88_POLL_RESPONSE),
            )
          : const {},
      answers: isCommunityCalendarEvent(event)
          ? CommunityRsvp.count([
              ..._responsesTo(
                communityAddressOf(event),
                EventKind.CALENDAR_RSVP,
              ),
              ..._responsesTo(event.id, EventKind.CALENDAR_RSVP),
            ])
          : const {},
      parentId: parent?[1],
      parentPubkey: parent != null && parent.length > 3 ? parent[3] : null,
      text: parent == null
          ? event.content
          : event.content.replaceFirst(_leadingEvent, ''),
    );
  }

  List<CommunityReaction> reactionsOf(String id) =>
      _grouped.putIfAbsent(id, () {
        final groups = <String, Set<String>>{};
        final urls = <String, String>{};
        final events = _reactions.values
            .where((r) => _targetOf(r) == id)
            .toList()
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
        for (final event in events) {
          final emoji = emojiOf(event.content);
          groups.putIfAbsent(emoji, () => {}).add(event.pubkey);
          final url = _customEmojiUrl(event, emoji);
          if (url != null) {
            urls[emoji] = url;
          }
        }
        return [
          for (final entry in groups.entries)
            CommunityReaction(
              emoji: entry.key,
              url: urls[entry.key],
              pubkeys: entry.value,
            ),
        ]..sort((a, b) => b.count.compareTo(a.count));
      });

  bool _addReaction(Event event) {
    final target = _targetOf(event);
    if (target == null || _reactions.containsKey(event.id)) {
      return false;
    }
    _reactions[event.id] = event;
    _grouped.remove(target);
    return true;
  }

  static String? _targetOf(Event event) => event.tags
      .where((t) => t.length > 1 && t[0] == 'e' && t[1].isNotEmpty)
      .lastOrNull?[1];

  static String emojiOf(String content) {
    final value = content.trim();
    return switch (value) {
      '' || '+' => heart,
      '-' => '👎',
      _ => value,
    };
  }

  static String? _customEmojiUrl(Event event, String emoji) {
    if (!emoji.startsWith(':') || !emoji.endsWith(':') || emoji.length < 3) {
      return null;
    }
    final code = emoji.substring(1, emoji.length - 1);
    return event.tags
        .where((t) => t.length > 2 && t[0] == 'emoji' && t[1] == code)
        .firstOrNull?[2];
  }

  static List<List<String>> mentionTags(
    String text, {
    String? author,
    String? relay,
  }) {
    final pubkeys = <String>{};
    for (final match in _people.allMatches(text)) {
      final code = match.group(1)!.toLowerCase();
      final pubkey = code.startsWith('npub1')
          ? Nip19.decodePubkey(code)
          : (Nip19.decodeShareableEntity(code)['special'] as String? ?? '');
      if (pubkey.length == 64 && pubkey != author) {
        pubkeys.add(pubkey);
      }
    }
    return [
      if (author != null) ['p', author, if (relay != null) relay],
      for (final pubkey in pubkeys.take(_maxMentions)) ['p', pubkey],
    ];
  }

  static ({String content, List<List<String>> tags}) reply({
    required GroupId groupId,
    required Event parent,
    required String text,
  }) {
    final nevent = Nip19.encodeShareableEntity(
      'nevent',
      parent.id,
      [groupId.relay],
      parent.pubkey,
      parent.kind,
    );
    return (
      content: 'nostr:$nevent\n$text',
      tags: [
        ['q', parent.id, groupId.relay, parent.pubkey],
        ...mentionTags(text, author: parent.pubkey, relay: groupId.relay),
      ],
    );
  }

  static List<List<String>> reactionTags(
    GroupId groupId,
    Event target, {
    String? emojiCode,
    String? emojiUrl,
  }) =>
      [
        ['e', target.id, groupId.relay, target.pubkey],
        ['p', target.pubkey, groupId.relay],
        ['k', '${target.kind}'],
        if (emojiCode != null && emojiUrl != null)
          ['emoji', emojiCode, emojiUrl],
      ];

  static List<List<String>> pollTags(
    GroupId groupId, {
    required Map<String, String> options,
    required bool isMultiple,
    DateTime? endsAt,
  }) =>
      [
        for (final option in options.entries)
          ['option', option.key, option.value],
        ['relay', groupId.relay],
        ['polltype', if (isMultiple) 'multiplechoice' else 'singlechoice'],
        if (endsAt != null) ['endsAt', '${_seconds(endsAt)}'],
      ];

  static List<List<String>> voteTags(Event poll, Iterable<String> options) => [
        ['e', poll.id],
        for (final option in options) ['response', option],
      ];

  static List<List<String>> calendarTags({
    required String id,
    required String title,
    required DateTime start,
    String location = '',
    String? timeZone,
  }) =>
      [
        ['d', id],
        ['title', title],
        ['start', '${_seconds(start)}'],
        if (timeZone != null) ['start_tzid', timeZone],
        ['D', '${_seconds(start) ~/ Duration.secondsPerDay}'],
        if (location.isNotEmpty) ['location', location],
      ];

  static List<List<String>> answerTags(Event event, CommunityRsvp answer) {
    final address = communityAddressOf(event);
    return [
      ['a', address],
      ['e', event.id],
      ['d', 'rsvp:$address'],
      ['status', answer.status],
      ['p', event.pubkey],
    ];
  }

  static int _seconds(DateTime date) => date.millisecondsSinceEpoch ~/ 1000;

  static List<List<String>> threadReplyTags(
    GroupId groupId,
    Event thread,
    String text,
  ) =>
      [
        ['E', thread.id, groupId.relay, thread.pubkey],
        ['K', '${thread.kind}'],
        ['P', thread.pubkey, groupId.relay],
        ['e', thread.id, groupId.relay, thread.pubkey],
        ['k', '${thread.kind}'],
        ...mentionTags(text, author: thread.pubkey, relay: groupId.relay),
      ];
}
