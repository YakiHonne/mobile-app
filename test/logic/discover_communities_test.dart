import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/services/group_relay_service.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:yakihonne/logic/discover_communities_cubit/discover_communities_cubit.dart';
import 'package:yakihonne/logic/discover_communities_cubit/discover_communities_source.dart';
import 'package:yakihonne/logic/discover_communities_cubit/discover_ranking.dart';

final _maya = 'a' * 64;
final _omar = 'b' * 64;
final _stranger = 'c' * 64;
final _relayKey = 'd' * 64;

const _premium = DiscoverCommunitiesCubit.defaultRelay;
const _other = 'wss://groups.example.org';

Event _event(
  String pubkey,
  int kind,
  List<List<String>> tags, {
  int createdAt = 100,
}) =>
    Event.withoutSignature(
      kind: kind,
      tags: tags,
      content: '',
      pubkey: pubkey,
      createdAt: createdAt,
    );

Event _list(
  String pubkey,
  List<(String, String)> groups, {
  int createdAt = 100,
}) =>
    _event(
      pubkey,
      EventKind.GROUPS_LIST,
      [
        for (final (id, relay) in groups) ['group', id, relay, id],
      ],
      createdAt: createdAt,
    );

Event _metadata(
  String id, {
  String? name,
  int createdAt = 100,
  List<List<String>> flags = const [],
}) =>
    _event(
      _relayKey,
      EventKind.GROUP_METADATA,
      [
        ['d', id],
        if (name != null) ['name', name],
        ...flags,
      ],
      createdAt: createdAt,
    );

GroupInfo _info(
  String id, {
  String relay = _premium,
  String? name = 'Name',
  int createdAt = 100,
  List<List<String>> flags = const [],
}) =>
    GroupInfo.fromEvent(
      _metadata(id, name: name, createdAt: createdAt, flags: flags),
      relay,
    )!;

class _FakeSource implements DiscoverCommunitiesSource {
  final accounts = StreamController<void>.broadcast(sync: true);
  final queries = <String, int>{};
  final gates = <String, Completer<void>>{};

  @override
  String? pubkey = _stranger;

  @override
  List<String> cachedFollows = [_maya, _omar];

  List<Event> lists = [];
  Map<String, List<Event>> events = {};

  @override
  Stream<void> get accountChanges => accounts.stream;

  @override
  Future<List<String>> follows() async => cachedFollows;

  @override
  Future<Set<String>> ownRelays() async => {};

  @override
  Future<List<Event>> listsOf(List<String> authors) async => lists;

  @override
  Future<GroupQueryResult> query(String relay, List<Filter> filters) async {
    queries[relay] = (queries[relay] ?? 0) + 1;
    await gates[relay]?.future;
    final found = events[relay];
    if (found == null) {
      return const GroupQueryResult(GroupQueryStatus.unreachable);
    }
    return GroupQueryResult(
      GroupQueryStatus.complete,
      events: found
          .where((e) => filters.any((f) => f.kinds!.contains(e.kind)))
          .toList(),
    );
  }
}

void main() {
  group('FollowsCommunities', () {
    test('uses only the newest list of each followed person', () {
      final result = FollowsCommunities.fromLists(
        [
          _list(_maya, [('old', _premium)], createdAt: 10),
          _list(_maya, [('new', _premium)], createdAt: 20),
          _list(_omar, [('new', 'WSS://Premium.yakihonne.com/')]),
          _list(_stranger, [('new', _premium)]),
        ],
        [_maya, _omar],
      );

      expect(result.followers, {
        GroupId('new', _premium): [_maya, _omar],
      });
    });

    test('orders relays by the number of people using them', () {
      final result = FollowsCommunities.fromLists(
        [
          _list(_maya, [('a', _other), ('b', _other), ('c', _premium)]),
          _list(_omar, [('c', _premium)]),
        ],
        [_maya, _omar],
      );

      expect(result.relays, [_premium, _other]);
      expect(result.idsOn(_other), ['a', 'b']);
    });

    test('skips broken and unencrypted relay addresses', () {
      final result = FollowsCommunities.fromLists(
        [
          _list(_maya, [('a', 'wss://%zz')]),
          _list(_omar, [('b', 'ws://plain.example.org'), ('c', _other)]),
        ],
        [_maya, _omar],
      );

      expect(result.followers.keys, [GroupId('c', _other)]);
    });
  });

  test('discoverRelays keeps the order, the limit and no duplicates', () {
    final relays = discoverRelays(
      own: ['wss://Mine.example.org/', _premium],
      defaultRelay: _premium,
      follows: [_premium, for (var i = 0; i < 10; i++) 'wss://r$i.example.org'],
    );

    expect(relays.length, 8);
    expect(relays.take(3), [
      'wss://mine.example.org',
      _premium,
      'wss://r0.example.org',
    ]);
  });

  group('rankCommunities', () {
    test('splits without duplicates and sorts both sections', () {
      final ranked = rankCommunities(
        infos: [
          _info('one', createdAt: 300),
          _info('two'),
          _info('fresh', createdAt: 500),
          _info('older', createdAt: 200),
          _info('older', relay: _other, createdAt: 250),
          _info('fresh', createdAt: 400),
        ],
        membersCounts: {GroupId('two', _premium): 9},
        followers: {
          GroupId('one', _premium): [_maya],
          GroupId('two', _premium): [_maya, _omar],
          GroupId('missing', _premium): [_maya],
        },
      );

      expect(ranked.followed.map((c) => c.groupId.id), ['two', 'one']);
      expect(ranked.followed.first.membersCount, 9);
      expect(ranked.newest.map((c) => c.groupId), [
        GroupId('fresh', _premium),
        GroupId('older', _other),
        GroupId('older', _premium),
      ]);
      expect(ranked.newest.first.info.createdAt, 500);
    });

    test('leaves hidden, nameless and deleted ones out of both sections', () {
      const deletedFlags = [
        ['private'],
        ['closed'],
        ['restricted'],
      ];
      final ranked = rankCommunities(
        infos: [
          for (final prefix in ['followed', 'newest']) ...[
            _info('$prefix-hidden', flags: const [
              ['hidden'],
            ]),
            _info('$prefix-nameless', name: null),
            _info('$prefix-blank', name: '  '),
            _info('$prefix-deleted', name: '[deleted]', flags: deletedFlags),
            _info('$prefix-shown', name: 'Not [deleted]'),
          ],
        ],
        membersCounts: const {},
        followers: {
          for (final id in ['hidden', 'nameless', 'blank', 'deleted', 'shown'])
            GroupId('followed-$id', _premium): [_maya],
        },
      );

      expect(ranked.followed.map((c) => c.groupId.id), ['followed-shown']);
      expect(ranked.newest.map((c) => c.groupId.id), ['newest-shown']);
    });
  });

  group('DiscoverCommunitiesCubit', () {
    late _FakeSource source;
    late DiscoverCommunitiesCubit cubit;

    setUp(() {
      source = _FakeSource()
        ..lists = [
          _list(_maya, [('b', _other)]),
        ]
        ..events = {
          _premium: [_metadata('a', name: 'A')],
          _other: [
            _metadata('b', name: 'B'),
            _event(_relayKey, EventKind.GROUP_MEMBERS, [
              ['d', 'b'],
              ['p', _maya],
              ['p', _omar],
            ]),
          ],
        };
      cubit = DiscoverCommunitiesCubit(source: source);
    });

    tearDown(() => cubit.close());

    test('shows a fast relay before a slow one answers', () async {
      source.gates[_other] = Completer();
      final loading = cubit.ensureLoaded();
      await pumpEventQueue();

      expect(cubit.state.newest.single.name, 'A');
      expect(cubit.state.followed, isEmpty);
      expect(cubit.state.isLoading, isTrue);

      source.gates[_other]!.complete();
      await loading;

      expect(cubit.state.followed.single.name, 'B');
      expect(cubit.state.followed.single.membersCount, 2);
      expect(cubit.state.isLoading, isFalse);
    });

    test('loads once and keeps results when a refresh finds nothing', () async {
      await cubit.ensureLoaded();
      final queries = source.queries[_premium];
      await cubit.ensureLoaded();
      expect(source.queries[_premium], queries);

      source.events = {};
      await cubit.refresh();
      expect(cubit.state.newest.single.name, 'A');
      expect(cubit.state.isLoading, isFalse);
    });

    test('starts over for another account and drops late answers', () async {
      source.gates[_premium] = Completer();
      final first = cubit.ensureLoaded();
      await pumpEventQueue();
      final late = source.gates.remove(_premium)!;

      source
        ..pubkey = _omar
        ..cachedFollows = []
        ..events = {
          _premium: [_metadata('c', name: 'C')],
        };
      source.accounts.add(null);
      await pumpEventQueue();
      expect(cubit.state.newest.single.name, 'C');
      expect(cubit.state.followed, isEmpty);

      source.events = {
        _premium: [_metadata('late', name: 'Late')],
      };
      late.complete();
      await first;
      expect(cubit.state.newest.single.name, 'C');
    });

    test('does not load for an account change before it was shown', () async {
      source.accounts.add(null);
      await pumpEventQueue();
      expect(source.queries, isEmpty);
    });
  });
}
