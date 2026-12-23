import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/services/group_relay_service.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:yakihonne/logic/community_thread_cubit/community_thread_cubit.dart';
import 'package:yakihonne/logic/community_threads_cubit/community_threads_cubit.dart';
import 'package:yakihonne/views/communities_view/widgets/threads/community_thread_helpers.dart';

final _me = 'a' * 64;
final _other = 'b' * 64;
final _muted = 'c' * 64;

class _FakeSubscription implements GroupSubscription {
  _FakeSubscription(this.filters, this.onEvent);

  final List<Filter> filters;
  final void Function(Event event) onEvent;
  bool wasCancelled = false;

  @override
  void cancel() => wasCancelled = true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeRelays implements GroupRelayService {
  final List<Event> stored = [];
  final List<List<Filter>> queries = [];
  final List<_FakeSubscription> subscriptions = [];
  final List<GroupEventTemplate> sent = [];
  final List<Filter> counted = [];
  final Map<String, int> counts = {};
  bool canCount = true;
  Completer<void>? countGate;
  int runningCounts = 0;
  int mostCounts = 0;
  GroupQueryStatus queryStatus = GroupQueryStatus.complete;
  GroupSendStatus sendStatus = GroupSendStatus.accepted;

  @override
  final GroupPreviousTracker tracker = GroupPreviousTracker();

  @override
  Future<GroupQueryResult> query(GroupId groupId, List<Filter> filters) async {
    queries.add(filters);
    final found = <String, Event>{};
    for (final filter in filters) {
      final matches = stored.where((e) => _matches(filter, e)).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      for (final event in matches.take(filter.limit ?? matches.length)) {
        found[event.id] = event;
      }
    }
    return GroupQueryResult(queryStatus, events: found.values.toList());
  }

  static bool _matches(Filter filter, Event event) {
    bool hasTag(String name, List<String>? values) =>
        values == null ||
        event.tags.any((t) => t[0] == name && values.contains(t[1]));
    return filter.kinds!.contains(event.kind) &&
        (filter.until == null || event.createdAt <= filter.until!) &&
        (filter.since == null || event.createdAt >= filter.since!) &&
        hasTag('E', filter.capitalE) &&
        hasTag('e', filter.e);
  }

  @override
  GroupSubscription subscribe(
    GroupId groupId,
    List<Filter> filters, {
    required void Function(Event event) onEvent,
    void Function(GroupQueryStatus status, String message)? onClosed,
  }) {
    final subscription = _FakeSubscription(filters, onEvent);
    subscriptions.add(subscription);
    return subscription;
  }

  @override
  Future<int?> count(GroupId groupId, List<Filter> filters) async {
    counted.add(filters.single);
    runningCounts++;
    mostCounts = mostCounts < runningCounts ? runningCounts : mostCounts;
    await countGate?.future;
    runningCounts--;
    return canCount ? counts[filters.single.capitalE!.single] ?? 0 : null;
  }

  @override
  Future<GroupSendResult> publish(
    GroupId groupId, {
    required int kind,
    String content = '',
    List<List<String>> tags = const [],
  }) =>
      send(
        Nip29Builder.groupEvent(
          groupId,
          kind: kind,
          content: content,
          tags: tags,
        ),
      );

  @override
  Future<GroupSendResult> send(GroupEventTemplate template) async {
    sent.add(template);
    return GroupSendResult(
      sendStatus,
      template,
      event: sendStatus == GroupSendStatus.accepted
          ? template.toEvent(_me, createdAt: 5000)
          : null,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

int _nextId = 0;

Event _event(
  int kind,
  int createdAt, {
  String? pubkey,
  String content = '',
  List<List<String>> tags = const [],
}) =>
    Event(
      id: (++_nextId).toRadixString(16).padLeft(64, '0'),
      pubkey: pubkey ?? _other,
      createdAt: createdAt,
      kind: kind,
      content: content,
      tags: [
        ['h', 'g'],
        ...tags,
      ],
      sig: '',
    );

Event _thread(int createdAt, {String? pubkey}) => _event(
      EventKind.THREAD,
      createdAt,
      pubkey: pubkey,
      tags: [
        ['title', 'Thread $createdAt'],
      ],
    );

Event _reply(Event thread, int createdAt, {String? pubkey}) => _event(
      EventKind.COMMENT,
      createdAt,
      pubkey: pubkey,
      content: 'Reply $createdAt',
      tags: [
        ['E', thread.id],
      ],
    );

Event _deletion(Event event) => _event(
      EventKind.GROUP_DELETE_EVENT,
      9000,
      tags: [
        ['e', event.id],
      ],
    );

Future<void> _settle() =>
    Future<void>.delayed(const Duration(milliseconds: 80));

void main() {
  final group = GroupId('g', 'wss://relay.example.com');
  late _FakeRelays relays;
  late StreamController<Object?> mutes;
  late StreamController<Object?> signers;
  late Set<String> muted;

  setUp(() {
    relays = _FakeRelays();
    mutes = StreamController.broadcast();
    signers = StreamController.broadcast();
    muted = {};
  });

  CommunityThreadsCubit openThreads() {
    final cubit = CommunityThreadsCubit(
      groupId: group,
      relays: relays,
      mutes: mutes.stream,
      signers: signers.stream,
      isMuted: muted.contains,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  CommunityThreadCubit openThread(Event thread) {
    final cubit = CommunityThreadCubit(
      groupId: group,
      thread: thread,
      relays: relays,
      mutes: mutes.stream,
      signers: signers.stream,
      isMuted: muted.contains,
      me: () => _me,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  group_('threads list', () {
    test('shows the newest first and hides deleted and muted ones', () async {
      final old = _thread(10);
      final recent = _thread(20);
      final deleted = _thread(30);
      final hidden = _thread(40, pubkey: _muted);
      relays.stored.addAll([old, recent, deleted, hidden, _deletion(deleted)]);
      muted.add(_muted);
      final cubit = openThreads();
      await _settle();

      expect(cubit.state.isLoading, isFalse);
      expect(cubit.state.threads.map((t) => t.event.id), [recent.id, old.id]);

      muted.clear();
      mutes.add(null);
      await _settle();
      expect(cubit.state.threads.first.event.id, hidden.id);
    });

    test('live threads and deletions are applied', () async {
      final first = _thread(10);
      relays.stored.add(first);
      final cubit = openThreads();
      await _settle();
      final live = relays.subscriptions.single;
      expect(live.filters.first.since, 10);

      final second = _thread(20);
      live.onEvent(second);
      await _settle();
      expect(cubit.state.threads.map((t) => t.event.id), [second.id, first.id]);

      live.onEvent(_deletion(first));
      await _settle();
      expect(cubit.state.threads.map((t) => t.event.id), [second.id]);
    });

    test('loads older pages until nothing new comes', () async {
      relays.stored.addAll([for (var i = 1; i <= 60; i++) _thread(i)]);
      final cubit = openThreads();
      await _settle();
      expect(cubit.state.threads, hasLength(50));
      expect(cubit.state.hasOlder, isTrue);

      await cubit.loadOlder();
      expect(relays.queries.last.single.until, 11);
      expect(cubit.state.threads, hasLength(60));
      expect(cubit.state.hasOlder, isFalse);
    });

    test('an unanswered first load is a failure, not an empty list', () async {
      relays.queryStatus = GroupQueryStatus.timeout;
      final cubit = openThreads();
      await _settle();
      expect(cubit.state.hasFailed, isTrue);

      relays.queryStatus = GroupQueryStatus.complete;
      relays.stored.add(_thread(10));
      await cubit.load();
      expect(cubit.state.hasFailed, isFalse);
      expect(cubit.state.threads, hasLength(1));
    });

    test('counts are cached, limited and refreshed on demand', () async {
      final cubit = openThreads();
      await _settle();
      relays.countGate = Completer();
      for (var i = 0; i < 6; i++) {
        cubit
          ..requestCount('$i')
          ..requestCount('$i');
      }
      expect(relays.counted, hasLength(4));

      relays.counts['0'] = 3;
      relays.countGate!.complete();
      await _settle();
      expect(relays.counted, hasLength(6));
      expect(relays.mostCounts, 4);
      expect(relays.counted.first.kinds, [EventKind.COMMENT]);
      expect(cubit.state.replyCounts['0'], 3);

      relays.counts['0'] = 4;
      cubit.refreshCount('0');
      await _settle();
      expect(cubit.state.replyCounts['0'], 4);
    });

    test('counts stay hidden when the relay cannot count', () async {
      relays.canCount = false;
      final thread = _thread(10);
      relays.stored.add(thread);
      final cubit = openThreads();
      await _settle();
      cubit.requestCount(thread.id);
      await _settle();

      expect(cubit.state.replyCounts, isEmpty);
      expect(
        relays.queries.expand((q) => q).expand((f) => f.kinds!),
        isNot(contains(EventKind.COMMENT)),
      );
    });

    test('posting sends the title and mentions and shows the thread', () async {
      final cubit = openThreads();
      await _settle();
      final npub = Nip19.encodePubkey(_other);
      final result = await cubit.post(
        title: ' Hello ',
        text: 'Hi nostr:$npub\n',
      );

      expect(result.isAccepted, isTrue);
      expect(relays.sent.single.kind, EventKind.THREAD);
      expect(relays.sent.single.content, 'Hi nostr:$npub');
      expect(relays.sent.single.tags, [
        ['h', 'g'],
        ['title', 'Hello'],
        ['p', _other],
      ]);
      expect(cubit.state.threads.single.event.id, result.event!.id);
    });

    test('a refused thread is not shown', () async {
      relays.sendStatus = GroupSendStatus.refused;
      final cubit = openThreads();
      await _settle();
      final result = await cubit.post(title: 'Hello', text: '');
      expect(result.isAccepted, isFalse);
      expect(cubit.state.threads, isEmpty);
    });

    test('closing cancels the subscription', () async {
      final cubit = openThreads();
      await _settle();
      await cubit.close();
      expect(relays.subscriptions.single.wasCancelled, isTrue);
    });
  });

  group_('one thread', () {
    test('shows replies oldest first with their reactions', () async {
      final thread = _thread(10);
      final late = _reply(thread, 30);
      final early = _reply(thread, 20);
      final unrelated = _reply(_thread(5), 25);
      relays.stored.addAll([
        late,
        early,
        unrelated,
        for (final pubkey in [_me, _other])
          _event(
            EventKind.REACTION,
            40,
            pubkey: pubkey,
            content: '👍',
            tags: [
              ['e', early.id],
            ],
          ),
      ]);
      final cubit = openThread(thread);
      await _settle();

      expect(cubit.state.isLoading, isFalse);
      expect(cubit.state.replies.map((r) => r.event.id), [early.id, late.id]);
      expect(cubit.state.replies.first.reactions.single.count, 2);
    });

    test('loads every page of a long thread', () async {
      final thread = _thread(10);
      relays.stored.addAll([
        for (var i = 1; i <= 230; i++) _reply(thread, 100 + i),
      ]);
      final cubit = openThread(thread);
      await _settle();
      expect(cubit.state.replies, hasLength(230));
      expect(relays.subscriptions, hasLength(1));
    });

    test('live deletions hide replies and the thread', () async {
      final thread = _thread(10);
      final first = _reply(thread, 20);
      final second = _reply(thread, 30);
      relays.stored.addAll([first, second]);
      final cubit = openThread(thread);
      await _settle();
      final live = relays.subscriptions.single;

      live.onEvent(_deletion(first));
      await _settle();
      expect(cubit.state.replies.map((r) => r.event.id), [second.id]);
      expect(cubit.state.isDeleted, isFalse);

      live.onEvent(_deletion(thread));
      await _settle();
      expect(cubit.state.isDeleted, isTrue);
    });

    test('replies always point at the thread', () async {
      final thread = _thread(10);
      relays.stored.add(_reply(thread, 20));
      final cubit = openThread(thread);
      await _settle();
      await cubit.reply(
        'Hello',
        extraTags: [
          ['emoji', 'x', 'https://example.com/x.png'],
        ],
      );

      expect(relays.sent.single.kind, EventKind.COMMENT);
      expect(relays.sent.single.tags, [
        ['h', 'g'],
        ['E', thread.id, group.relay, _other],
        ['K', '11'],
        ['P', _other, group.relay],
        ['e', thread.id, group.relay, _other],
        ['k', '11'],
        ['p', _other, group.relay],
        ['emoji', 'x', 'https://example.com/x.png'],
      ]);
      expect(cubit.state.replies.last.event.content, 'Hello');
    });

    test('the same reaction is sent once', () async {
      final thread = _thread(10);
      final reply = _reply(thread, 20);
      relays.stored.add(reply);
      final cubit = openThread(thread);
      await _settle();

      await Future.wait([cubit.react(reply, '👍'), cubit.react(reply, '👍')]);
      await cubit.react(reply, '👍');
      expect(relays.sent, hasLength(1));
      expect(relays.sent.single.tags, contains(equals(['k', '1111'])));
      expect(cubit.state.replies.single.reactions.single.pubkeys, {_me});
    });

    test('deleting sends a 9005 and only hides the reply when accepted',
        () async {
      final thread = _thread(10);
      final reply = _reply(thread, 20);
      relays.stored.add(reply);
      final cubit = openThread(thread);
      await _settle();

      relays.sendStatus = GroupSendStatus.timeout;
      await cubit.delete(reply);
      expect(cubit.state.replies, hasLength(1));

      relays.sendStatus = GroupSendStatus.accepted;
      await cubit.delete(reply);
      expect(relays.sent.last.kind, EventKind.GROUP_DELETE_EVENT);
      expect(relays.sent.last.tags, contains(equals(['e', reply.id])));
      expect(cubit.state.replies, isEmpty);
    });
  });

  group_('titles and previews', () {
    Event untitled(String content) =>
        _event(EventKind.THREAD, 1, content: content);

    test('the first line stands in for a missing title', () {
      final event = untitled('\nFirst line\nSecond\nthird');
      expect(communityThreadTitle(event), 'First line');
      expect(
        communityThreadPreview(event, nameOf: (_) => ''),
        'Second third',
      );
    });

    test('mentions become names and broken ones stay as text', () {
      final npub = Nip19.encodePubkey(_other);
      expect(
        communityThreadPreview(
          untitled('Title\nHi nostr:$npub and nostr:npub1broken'),
          nameOf: (_) => 'Bob',
        ),
        'Hi @Bob and nostr:npub1broken',
      );
    });
  });
}

void group_(String description, void Function() body) =>
    group(description, body);
