import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/db/db_wrapper.dart';
import 'package:nostr_core_enhanced/db/nostr_cache_manager.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/nostr_core.dart';
import 'package:nostr_core_enhanced/services/groups_list_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/logic/communities_cubit/communities_cubit.dart';
import 'package:yakihonne/logic/community_room_cubit/community_room_cubit.dart';
import 'package:yakihonne/models/community_models.dart';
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
  GroupsList _list = const GroupsList();
  bool canSave = true;
  final _announced = StreamController<GroupsList?>.broadcast();

  void announce() => _announced.add(_list);

  @override
  Stream<GroupsList?> get listChanges => _announced.stream;

  @override
  GroupsList? get groupsList => _list;

  @override
  Future<GroupsListEditResult> editGroupsList(
    GroupsList Function(GroupsList list) change,
  ) async {
    if (!canSave) {
      return const GroupsListEditResult(GroupsListEditStatus.notLoaded);
    }
    _list = change(_list);
    return GroupsListEditResult(GroupsListEditStatus.success, list: _list);
  }
}

void main() {
  late FakeCommunityRelay relay;
  late _Repository repository;
  late CommunitiesCubit communities;
  late GroupId group;
  late String me;
  CommunityRoomCubit? room;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    localDatabaseRepository = LocalDatabaseRepository();
    final keys = Keychain.generate();
    currentSigner = Bip340EventSigner(keys.private, keys.public);
    me = keys.public;
    nc = _FakeCore();
    nostrRepository = _FakeNostrRepository();
    relay = await FakeCommunityRelay.start();
    group = GroupId('g', relay.url);
    repository = _Repository();
    communities = CommunitiesCubit(repository: repository);
  });

  tearDown(() async {
    await room?.close();
    room = null;
    await communities.close();
    await repository.relays.dispose();
    await relay.stop();
  });

  CommunityRoomCubit open() => room = CommunityRoomCubit(
        groupId: group,
        repository: repository,
        communities: communities,
      );

  void addInfo({
    List<List<String>> flags = const [],
    List<String> members = const [],
    Map<String, String> admins = const {},
  }) {
    relay.stored.addAll([
      relay.event(39000, tags: [
        ['name', 'Garden Club'],
        ...flags,
      ]),
      relay.event(39001, tags: [
        for (final a in admins.entries) ['p', a.key, a.value],
      ]),
      relay.event(39002, tags: [
        for (final m in members) ['p', m],
      ]),
    ]);
  }

  test('a visitor reads a public community, then joins it', () async {
    addInfo(members: ['b' * 64]);
    relay.stored.add(relay.event(9, content: 'Morning!'));
    final cubit = open();
    await eventually(() => cubit.state.messages.isNotEmpty);
    expect(cubit.state.status, CommunityRoomStatus.ready);
    expect(cubit.state.isVisitor, isTrue);
    expect(cubit.state.name, 'Garden Club');
    expect(cubit.state.canPost(9), isFalse);

    relay.onWrite = (event) {
      if (event['kind'] == 9021) {
        relay.push(
          relay.event(39002, tags: [
            ['p', me],
          ]),
        );
      }
      return (isAccepted: true, message: '');
    };
    expect(await cubit.join(), CommunityJoinStatus.joined);
    expect(cubit.state.isMember, isTrue);
    expect(repository.isInList(group), isTrue);
    expect(relay.written.single['kind'], 9021);
  });

  test('opens with what was already downloaded, then refreshes', () async {
    addInfo(members: [me, 'b' * 64]);
    relay.stored.add(relay.event(9, content: 'Morning!'));
    final first = open();
    expect(first.state.status, CommunityRoomStatus.loading);
    await eventually(() => first.state.messages.isNotEmpty);
    await first.close();

    relay.stored
      ..add(
        relay.event(39000, tags: [
          ['name', 'Garden Society'],
        ]),
      )
      ..add(relay.event(9, content: 'While away'));
    final again = open();
    expect(again.state.status, CommunityRoomStatus.ready);
    expect(again.state.name, 'Garden Club');
    expect(again.state.members?.count, 2);
    expect(again.state.isMember, isTrue);
    expect(again.state.messages.single.text, 'Morning!');

    final statuses = <CommunityRoomStatus>{};
    final states = again.stream.listen((s) => statuses.add(s.status));
    await eventually(
      () =>
          again.state.name == 'Garden Society' &&
          again.state.messages.length == 2,
    );
    await states.cancel();
    expect(statuses, {CommunityRoomStatus.ready});
  });

  test('a long absence does not leave a gap in the messages', () async {
    addInfo(members: [me]);
    relay.stored.add(relay.event(9, content: 'old', createdAt: 1600000000));
    final first = open();
    await eventually(() => first.state.messages.isNotEmpty);
    await first.close();

    for (var i = 0; i < 60; i++) {
      relay.stored.add(relay.event(9, content: 'new $i'));
    }
    final again = open();
    expect(again.state.messages.single.text, 'old');
    await eventually(() => again.state.messages.length == 50);
    expect(again.state.messages.any((m) => m.text == 'old'), isFalse);
    expect(again.state.hasOlder, isTrue);
    await again.loadOlder();
    expect(again.state.messages, hasLength(61));
  });

  test('a known community that was deleted is reported as gone', () async {
    addInfo(members: [me]);
    final first = open();
    await eventually(() => first.state.status == CommunityRoomStatus.ready);
    await first.close();
    relay.stored.clear();
    final again = open();
    expect(again.state.status, CommunityRoomStatus.ready);
    await eventually(
      () => again.state.status == CommunityRoomStatus.notFound,
    );
  });

  test('nothing is kept for another account', () async {
    addInfo(members: [me]);
    relay.stored.add(relay.event(9, content: 'Morning!'));
    final first = open();
    await eventually(() => first.state.messages.isNotEmpty);
    final keys = Keychain.generate();
    currentSigner = Bip340EventSigner(keys.private, keys.public);
    await first.close();
    repository.known.clear();
    expect(open().state.messages, isEmpty);
  });

  test('a used invite gives a clear answer and changes nothing', () async {
    addInfo(flags: [
      ['closed'],
      ['restricted'],
    ]);
    final cubit = open();
    await eventually(() => cubit.state.status == CommunityRoomStatus.ready);
    expect(cubit.state.needsInvite, isTrue);
    relay.onWrite =
        (_) => (isAccepted: false, message: 'restricted: group is closed');
    expect(await cubit.join(code: ' x '), CommunityJoinStatus.badInvite);
    expect(
      relay.written.single['tags'],
      contains(equals(['code', 'x'])),
    );
    expect(repository.isInList(group), isFalse);

    relay.onWrite = (_) => (isAccepted: false, message: 'duplicate: member');
    repository.canSave = false;
    expect(await cubit.join(), CommunityJoinStatus.joinedListNotSaved);
  });

  test('a private community stays closed until sign-in', () async {
    relay.isPrivate = true;
    addInfo(
      flags: [
        ['private'],
        ['closed'],
        ['restricted'],
      ],
      members: [me],
    );
    relay.stored.add(relay.event(9, content: 'secret'));
    await repository.setAutoSignIn(relay.url, enabled: false);

    final cubit = open();
    await eventually(() => cubit.state.status == CommunityRoomStatus.locked);
    expect(cubit.state.askToSignIn, isTrue);
    expect(relay.signIns, 0);
    expect(cubit.state.messages, isEmpty);

    expect(await cubit.signIn(), isTrue);
    await eventually(() => cubit.state.messages.isNotEmpty);
    expect(cubit.state.isMember, isTrue);
    expect(cubit.state.messages.single.text, 'secret');
  });

  test('sending, replying and failing', () async {
    addInfo(members: [me]);
    relay.stored.add(relay.event(9, content: 'Morning!'));
    final cubit = open();
    await eventually(() => cubit.state.messages.isNotEmpty);
    final parent = cubit.state.messages.single;

    await cubit.send(' Looking now. ', parent: parent);
    expect(cubit.state.pending, isEmpty);
    expect(cubit.state.messages.first.text, 'Looking now.');
    expect(cubit.state.messages.first.parentId, parent.event.id);
    final sent = relay.written.single;
    expect(sent['tags'], contains(equals(['h', 'g'])));
    expect(
      (sent['tags'] as List)
          .firstWhere((t) => (t as List).first == 'previous'),
      hasLength(greaterThan(1)),
    );

    relay.onWrite = (_) => (isAccepted: false, message: 'blocked: no');
    await cubit.send('again');
    expect(cubit.state.pending.single.status, CommunityPendingStatus.failed);
    expect(cubit.state.messages, hasLength(2));

    relay.onWrite = (_) => (isAccepted: true, message: '');
    await cubit.retry(cubit.state.pending.single);
    expect(cubit.state.pending, isEmpty);
    expect(cubit.state.messages, hasLength(3));
  });

  test('a deletion by another admin removes the message live', () async {
    addInfo(members: [me]);
    final message = relay.event(9, content: 'oops');
    relay.stored.add(message);
    final cubit = open();
    await eventually(() => cubit.state.messages.isNotEmpty);
    await eventually(
      () => relay.received.where((m) => m[0] == 'REQ').length >= 5,
    );
    relay.push(
      relay.event(9005, tags: [
        ['e', message['id'] as String],
      ]),
    );
    await eventually(() => cubit.state.messages.isEmpty);
  });

  test('roles decide who can pin and delete', () async {
    addInfo(admins: {me: 'moderator', 'd' * 64: 'admin'}, members: [me]);
    relay.stored.addAll([
      relay.event(9, content: 'from admin', pubkey: 'd' * 64),
      relay.event(9, content: 'from member'),
    ]);
    final cubit = open();
    await eventually(() => cubit.state.messages.length == 2);
    final state = cubit.state;
    expect(state.canPin(me), isFalse);
    expect(state.canDelete(me, state.messages.first.event), isTrue);
    expect(state.canDelete(me, state.messages.last.event), isFalse);
    expect(state.canPin('d' * 64), isTrue);
  });

  test('older messages load page by page', () async {
    addInfo(members: [me]);
    for (var i = 0; i < 70; i++) {
      relay.stored.add(
        relay.event(9, content: 'm$i', createdAt: 1700000000 + i),
      );
    }
    for (var i = 0; i < 5; i++) {
      relay.stored.add(
        relay.event(
          7,
          content: '🔥',
          pubkey: '$i' * 64,
          createdAt: 1700000002 + i,
          tags: [
            ['e', relay.stored[4]['id'] as String],
          ],
        ),
      );
    }
    final cubit = open();
    await eventually(() => cubit.state.messages.length == 50);
    await cubit.loadOlder();
    expect(cubit.state.messages, hasLength(70));
    expect(cubit.state.hasOlder, isFalse);
    expect(
      cubit.state.messages
          .firstWhere((m) => m.text == 'm1')
          .reactions
          .single
          .count,
      5,
    );
  });

  test('leaving tells the relay and cleans the list', () async {
    addInfo(members: [me]);
    await repository.editGroupsList((l) => l.addGroup(group, name: 'Garden'));
    final cubit = open();
    await eventually(() => cubit.state.isMember);
    expect(await cubit.leave(), CommunityLeaveStatus.left);
    expect(relay.written.single['kind'], 9022);
    expect(repository.groupsList!.tags, isEmpty);
  });

  test('a refused leave is not reported as left', () async {
    addInfo(members: [me]);
    await repository.editGroupsList((l) => l.addGroup(group, name: 'Garden'));
    final cubit = open();
    await eventually(() => cubit.state.isMember);
    relay.onWrite =
        (_) => (isAccepted: false, message: 'blocked: kind not supported');
    expect(await cubit.leave(), CommunityLeaveStatus.refused);
    expect(repository.isInList(group), isTrue);
  });

  test('the list shows names, the newest message and one dot', () async {
    addInfo(members: [me, 'b' * 64]);
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    relay.stored.add(
      relay.event(9, content: 'old', createdAt: now - 1000),
    );
    repository._list = const GroupsList()
        .addGroup(group, name: 'Saved')
        .addGroup(GroupId('gone', 'ws://127.0.0.1:1'), name: 'Offline one');
    repository.announce();

    await eventually(() => communities.entryOf(group) != null);
    CommunityEntry entry() => communities.entryOf(group)!;
    await eventually(
      () =>
          entry().info != null &&
          !communities.state.communities.last.isReachable,
    );
    expect(entry().name, 'Garden Club');
    expect(entry().membersCount, 2);
    expect(entry().lastMessage?.content, 'old');
    expect(communities.state.hasUnread, isFalse);
    final offline = communities.state.communities.last;
    expect(offline.name, 'Offline one');
    expect(offline.isReachable, isFalse);

    await eventually(
      () => relay.received.any(
        (m) => m[0] == 'REQ' && (m[2] as Map).containsKey('since'),
      ),
    );
    relay.push(relay.event(9, content: 'mine', pubkey: me, createdAt: now + 1));
    await eventually(() => entry().lastMessage?.content == 'mine');
    expect(communities.state.hasUnread, isFalse);

    relay.push(relay.event(9, content: 'new', createdAt: now + 2));
    await eventually(() => communities.state.hasUnread);

    await repository.updateSettings((s) => s.withMuted(group, isMuted: true));
    await eventually(() => !communities.state.hasUnread);
    await repository.updateSettings((s) => s.withMuted(group, isMuted: false));
    await eventually(() => communities.state.hasUnread);

    await eventually(() {
      communities.markRead(group, entry().lastMessage);
      return !communities.state.hasUnread;
    });
    expect(
      localDatabaseRepository.getCommunitySettings(me).lastReadOf(group),
      now + 2,
    );
  });

  test('an unknown community is reported', () async {
    final cubit = open();
    await eventually(() => cubit.state.status == CommunityRoomStatus.notFound);
  });
}
