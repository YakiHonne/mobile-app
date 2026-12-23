import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/db/db_wrapper.dart';
import 'package:nostr_core_enhanced/db/nostr_cache_manager.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/nostr_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/common/nostr_features/zap_goals.dart';
import 'package:yakihonne/logic/communities_cubit/communities_cubit.dart';
import 'package:yakihonne/logic/community_events_cubit/community_events_cubit.dart';
import 'package:yakihonne/logic/community_room_cubit/community_room_cubit.dart';
import 'package:yakihonne/models/community_posts.dart';
import 'package:yakihonne/models/mute_model.dart';
import 'package:yakihonne/repositories/communities_repository.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
import 'package:yakihonne/utils/utils.dart';

import '../support/fake_community_relay.dart';

class _FakeDb implements NostrDB {
  @override
  Future<void> flushEventsSeenRelays(DbWrapper db) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCore implements NostrCore {
  @override
  NostrDB db = _FakeDb();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeNostrRepository implements NostrDataRepository {
  @override
  MuteModel muteModel = MuteModel.empty();

  @override
  Stream<MuteModel> get mutesStream => const Stream.empty();

  @override
  Stream<EventSigner?> get currentSignerStream => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Repository extends CommunitiesRepository {
  @override
  Stream<GroupsList?> get listChanges => const Stream.empty();

  @override
  GroupsList? get groupsList => const GroupsList();
}

void main() {
  late FakeCommunityRelay relay;
  late _Repository repository;
  late CommunitiesCubit communities;
  late GroupId group;
  late String me;
  late CommunityRoomCubit room;
  final bob = 'b' * 64;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    localDatabaseRepository = LocalDatabaseRepository();
    final keys = Keychain.generate();
    currentSigner = Bip340EventSigner(keys.private, keys.public);
    me = keys.public;
    currentUserRelayList = UserRelayList(
      pubkey: me,
      relays: {},
      createdAt: 0,
      refreshedTimestamp: 0,
    );
    nc = _FakeCore();
    nostrRepository = _FakeNostrRepository();
    relay = await FakeCommunityRelay.start();
    group = GroupId('g', relay.url);
    repository = _Repository();
    communities = CommunitiesCubit(repository: repository);
  });

  tearDown(() async {
    await room.close();
    await communities.close();
    await repository.relays.dispose();
    await relay.stop();
  });

  Future<void> open({
    bool isMember = true,
    bool isAdmin = false,
    List<int>? kinds,
  }) async {
    relay.stored.addAll([
      relay.event(39000, tags: [
        ['name', 'Garden Club'],
        if (kinds != null) ['supported_kinds', for (final k in kinds) '$k'],
      ]),
      relay.event(39001, tags: [
        if (isAdmin) ['p', me, 'admin'],
      ]),
      relay.event(39002, tags: [
        ['p', bob],
        if (isMember) ['p', me],
      ]),
      relay.event(9, content: 'Morning!'),
    ]);
    room = CommunityRoomCubit(
      groupId: group,
      repository: repository,
      communities: communities,
    );
    await eventually(() => room.state.messages.isNotEmpty);
  }

  List<List<String>> tagsOf(Map<String, dynamic> event) => [
        for (final tag in event['tags'] as List) List<String>.from(tag as List),
      ];

  List<String> tag(Map<String, dynamic> event, String name) =>
      tagsOf(event).firstWhere((t) => t.first == name);

  test('a poll and its votes', () async {
    await open();
    final endsAt = DateTime.now().add(const Duration(days: 3));
    final created = await room.createPoll(
      question: ' Which relay? ',
      options: ['Pyramid', ' ', 'Strfry', 'Pyramid '],
      endsAt: endsAt,
    );
    expect(created!.isAccepted, isTrue);
    final sent = relay.written.single;
    expect(sent['kind'], 1068);
    expect(sent['content'], 'Which relay?');
    expect(tag(sent, 'h'), ['h', 'g']);
    expect(tag(sent, 'previous'), hasLength(2));
    expect(tag(sent, 'relay'), ['relay', group.relay]);
    expect(tag(sent, 'polltype'), ['polltype', 'singlechoice']);
    expect(
      tag(sent, 'endsAt'),
      ['endsAt', '${endsAt.millisecondsSinceEpoch ~/ 1000}'],
    );
    final options = tagsOf(sent).where((t) => t.first == 'option').toList();
    expect(options.map((o) => o[2]), ['Pyramid', 'Strfry']);
    expect(options.map((o) => o[1]).toSet(), hasLength(2));
    expect(room.state.messages.first.event.id, sent['id']);

    final poll = created.event!;
    final first = await room.vote(poll, [options[0][1]]);
    final second = await room.vote(poll, [options[1][1]]);
    expect(first!.isAccepted && second!.isAccepted, isTrue);
    final vote = relay.written.last;
    expect(vote['kind'], 1018);
    expect(vote['content'], '');
    expect(tag(vote, 'h'), ['h', 'g']);
    expect(tag(vote, 'e'), ['e', poll.id]);
    expect(tag(vote, 'response'), ['response', options[1][1]]);
    expect(room.state.messages.first.votes, {
      me: {options[1][1]},
    });

    relay.push(
      relay.event(
        1018,
        createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        tags: [
          ['e', poll.id],
          ['response', options[0][1]],
        ],
      ),
    );
    await eventually(() => room.state.messages.first.votes.length == 2);
    expect(await room.vote(poll, ['unknown']), isNull);
  });

  test('an ended poll takes no votes', () async {
    await open();
    final poll = Event.fromJson(
      relay.event(1068, content: 'Old', tags: [
        ['option', 'x', 'X'],
        ['endsAt', '1700000000'],
      ]),
    );
    expect(await room.vote(poll, ['x']), isNull);
    expect(relay.written, isEmpty);
  });

  test('an event and its answers', () async {
    await open();
    final start = DateTime.now().add(const Duration(days: 2));
    final seconds = start.millisecondsSinceEpoch ~/ 1000;
    final created = await room.createEvent(
      title: ' Meetup ',
      start: start,
      location: 'Online',
      details: 'Bring questions',
    );
    final sent = relay.written.single;
    expect(sent['kind'], 31923);
    expect(sent['content'], 'Bring questions');
    expect(tag(sent, 'title'), ['title', 'Meetup']);
    expect(tag(sent, 'start'), ['start', '$seconds']);
    expect(tag(sent, 'D'), ['D', '${seconds ~/ 86400}']);
    expect(tag(sent, 'location'), ['location', 'Online']);
    expect(tag(sent, 'h'), ['h', 'g']);
    expect(tag(sent, 'previous'), hasLength(2));

    final events = CommunityEventsCubit(
      groupId: group,
      relays: repository.relays,
    );
    addTearDown(events.close);
    await eventually(() => events.state.events.isNotEmpty);

    final event = created!.event!;
    final address = '31923:$me:${tag(sent, 'd')[1]}';
    await room.answer(event, CommunityRsvp.going);
    await room.answer(event, CommunityRsvp.maybe);
    final answer = relay.written.last;
    expect(answer['kind'], 31925);
    expect(
      tagsOf(answer).where((t) => t.first != 'previous'),
      [
        ['h', 'g'],
        ['a', address],
        ['e', event.id],
        ['d', 'rsvp:$address'],
        ['status', 'tentative'],
        ['p', me],
      ],
    );
    expect(room.state.messages.first.answers, {me: CommunityRsvp.maybe});
    await eventually(
      () => events.state.events.single.answers[me] == CommunityRsvp.maybe,
    );
  });

  test('the events tab sorts, shows all-day events and loads old answers',
      () async {
    final now = DateTime.now();
    String at(int days) =>
        '${now.add(Duration(days: days)).millisecondsSinceEpoch ~/ 1000}';
    final day = now.add(const Duration(days: 5));
    relay.stored.addAll([
      for (final (id, days) in [
        ('late', 9),
        ('soon', 1),
        ('older', -9),
        ('recent', -1),
      ])
        relay.event(31923, tags: [
          ['d', id],
          ['title', id],
          ['start', at(days)],
        ]),
      relay.event(31922, tags: [
        ['d', 'day'],
        ['title', 'day'],
        ['start', day.toIso8601String().substring(0, 10)],
      ]),
      relay.event(31925, tags: [
        ['a', '31923:$bob:soon'],
        ['status', 'accepted'],
      ]),
    ]);
    await open(isMember: false);
    final events = CommunityEventsCubit(
      groupId: group,
      relays: repository.relays,
    );
    addTearDown(events.close);
    List<String> titles(Iterable<dynamic> messages) => [
          for (final m in messages) m.event.dTag as String,
        ];
    await eventually(
      () => events.state.events.any((e) => e.answers.isNotEmpty),
    );
    expect(titles(events.state.upcoming(now)), ['soon', 'day', 'late']);
    expect(titles(events.state.past(now)), ['recent', 'older']);
    expect(events.state.upcoming(now).first.answers, {
      bob: CommunityRsvp.going,
    });
  });

  test('a zap goal lists public relays and can be pinned', () async {
    await open(isAdmin: true);
    final closesAt = DateTime.now().add(const Duration(days: 30));
    final created = await room.createGoal(
      ZapGoalDraft(BigInt.from(50000), 'Server costs', closesAt),
    );
    final sent = relay.written.single;
    expect(sent['kind'], 9041);
    expect(sent['content'], 'Server costs');
    expect(tag(sent, 'h'), ['h', 'g']);
    expect(tag(sent, 'amount'), ['amount', '50000000']);
    expect(
      tag(sent, 'closed_at'),
      ['closed_at', '${closesAt.millisecondsSinceEpoch ~/ 1000}'],
    );
    final relays = tag(sent, 'relays').skip(1).toList();
    expect(relays, unorderedEquals(mandatoryRelays));
    expect(relays, isNot(contains(group.relay)));

    expect(await room.setPinned(created!.event!, isPinned: true), isTrue);
    await eventually(() => room.state.activePins(DateTime.now()).isNotEmpty);
    expect(room.state.activePins(closesAt), isEmpty);
  });

  test('visitors and disallowed kinds send nothing', () async {
    await open(isMember: false);
    final poll = Event.fromJson(
      relay.event(1068, tags: [
        ['option', 'x', 'X'],
      ]),
    );
    expect(await room.createPoll(question: 'q', options: ['a', 'b']), isNull);
    expect(await room.vote(poll, ['x']), isNull);
    expect(
      await room.createEvent(title: 'x', start: DateTime(2030)),
      isNull,
    );
    expect(await room.answer(poll, CommunityRsvp.going), isNull);
    expect(
      await room.createGoal(ZapGoalDraft(BigInt.one, 'x', null)),
      isNull,
    );
    expect(relay.written, isEmpty);
  });

  test('supported kinds decide what a member can create', () async {
    await open(kinds: [9, 1068, 1018]);
    expect(await room.createEvent(title: 'x', start: DateTime(2030)), isNull);
    expect(
      (await room.createPoll(question: 'q', options: ['a', 'b']))!.isAccepted,
      isTrue,
    );
  });

  test('an old pinned poll loads its votes', () async {
    final poll = relay.event(1068, content: 'Old', tags: [
      ['option', 'x', 'X'],
    ]);
    relay.stored.addAll([
      poll,
      relay.event(1018, tags: [
        ['e', poll['id'] as String],
        ['response', 'x'],
      ]),
    ]);
    await open();
    final loaded = await room.loadPost(Event.fromJson(poll));
    expect(loaded.votes, {
      bob: {'x'},
    });
  });
}
