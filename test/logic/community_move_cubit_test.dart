import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/db/db_wrapper.dart';
import 'package:nostr_core_enhanced/db/nostr_cache_manager.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/nostr_core.dart';
import 'package:nostr_core_enhanced/services/group_move_service.dart';
import 'package:nostr_core_enhanced/services/groups_list_service.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/logic/communities_cubit/communities_cubit.dart';
import 'package:yakihonne/logic/community_move_cubit/community_move_cubit.dart';
import 'package:yakihonne/logic/community_room_cubit/community_room_cubit.dart';
import 'package:yakihonne/models/community_settings.dart';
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
  _Repository(this._list, {required GroupMoveService moves, super.followed})
      : super(moves: moves);

  GroupsList _list;
  int edits = 0;
  final _announced = StreamController<GroupsList?>.broadcast();

  @override
  Stream<GroupsList?> get listChanges => _announced.stream;

  @override
  GroupsList? get groupsList => _list;

  @override
  Future<GroupsListEditResult> editGroupsList(
    GroupsList Function(GroupsList list) change,
  ) async {
    edits++;
    _list = change(_list);
    _announced.add(_list);
    return GroupsListEditResult(GroupsListEditStatus.success, list: _list);
  }
}

void main() {
  final admin = Keychain.generate();
  final ann = Keychain.generate();
  final bob = Keychain.generate();

  late FakeCommunityRelay old;
  late FakeCommunityRelay fresh;
  late GroupId from;
  late GroupId to;
  late List<Event> lists;
  late List<List<String>> asked;
  late _Repository repository;
  late CommunitiesCubit communities;
  final open = <Cubit<Object?>>[];

  Event listOf(Keychain keys, List<GroupId> groups) {
    final event = Event.withoutSignature(
      kind: EventKind.GROUPS_LIST,
      tags: [
        for (final g in groups) ['group', g.id, g.relay],
      ],
      content: '',
      pubkey: keys.public,
      createdAt: 10,
    );
    return event..sig = keys.sign(event.id);
  }

  void addInfo(FakeCommunityRelay relay) => relay.stored.addAll([
        relay.event(39000, tags: [
          ['name', 'Garden Club'],
        ]),
        relay.event(39001, tags: [
          ['p', admin.public, 'admin'],
        ]),
      ]);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    localDatabaseRepository = LocalDatabaseRepository();
    final keys = Keychain.generate();
    currentSigner = Bip340EventSigner(keys.private, keys.public);
    nc = _FakeCore();
    nostrRepository = _FakeNostrRepository();
    old = await FakeCommunityRelay.start();
    fresh = await FakeCommunityRelay.start();
    from = GroupId('g', old.url);
    to = GroupId('g', fresh.url);
    addInfo(old);
    addInfo(fresh);
    lists = [];
    asked = [];
    repository = _Repository(
      const GroupsList(tags: [
        ['x', 'keep'],
      ]).addGroup(from, name: 'Garden Club'),
      moves: GroupMoveService(
        fetch: (pubkeys) async {
          asked.add(pubkeys);
          return GroupsListFetchResult(
            events: List.of(lists),
            asked: 1,
            answered: 1,
          );
        },
      ),
      followed: () => [ann.public, bob.public],
    );
    communities = CommunitiesCubit(repository: repository);
  });

  tearDown(() async {
    for (final cubit in open.reversed) {
      await cubit.close();
    }
    open.clear();
    await communities.close();
    await repository.relays.dispose();
    await old.stop();
    await fresh.stop();
  });

  (CommunityRoomCubit, CommunityMoveCubit) enter() {
    final room = CommunityRoomCubit(
      groupId: from,
      repository: repository,
      communities: communities,
    );
    final move = CommunityMoveCubit(room: room, repository: repository);
    open.addAll([room, move]);
    return (room, move);
  }

  test('admins are remembered without opening the community', () async {
    await eventually(
      () => repository.settings.adminsOf(from).contains(admin.public),
    );
    final saved = localDatabaseRepository
        .getCommunitySettings(currentSigner!.getPublicKey());
    expect(saved.adminsOf(from), {admin.public});
  });

  test('a working community is checked once a day', () async {
    enter();
    await eventually(() => repository.settings.moveCheckOf(from) > 0);
    expect(asked, [
      [admin.public],
    ]);

    lists = [
      listOf(admin, [to]),
    ];
    expect(await repository.findMove(from), isNull);
    expect(asked.length, 1);

    await repository.updateSettings((s) => s.withMoveCheck(from, 1));
    expect((await repository.findMove(from))!.to, to);
  });

  test('switching replaces the relay in one change and keeps the rest',
      () async {
    lists = [
      listOf(admin, [to]),
    ];
    await repository.updateSettings(
      (s) => s.withMuted(from, isMuted: true).withLastRead({from: 77}),
    );
    final (_, move) = enter();
    await eventually(() => move.state.move != null);
    expect(fresh.received, isEmpty);

    final status = await move.switchTo(move.state.move!);
    expect(status, CommunitySwitchStatus.switched);
    expect(move.state.move, isNull);
    expect(repository.edits, 1);
    expect(repository.groupsList!.groups.map((g) => g.groupId), [to]);
    expect(repository.groupsList!.tags.first, ['x', 'keep']);
    expect(repository.groupsList!.relays, [to.relay]);
    expect(repository.settings.isMuted(to), isTrue);
    expect(repository.settings.isMuted(from), isFalse);
    expect(repository.settings.lastReadOf(to), 77);
    expect(fresh.written, isEmpty);
  });

  test('nothing changes when the community is not on the new relay', () async {
    fresh.stored.clear();
    lists = [
      listOf(admin, [to]),
    ];
    final (_, move) = enter();
    await eventually(() => move.state.move != null);
    expect(
      await move.switchTo(move.state.move!),
      CommunitySwitchStatus.notThere,
    );
    expect(move.state.move, isNotNull);
    expect(repository.edits, 0);
    expect(repository.isInList(from), isTrue);
  });

  test('when the relay is down, two followed people are enough', () async {
    await eventually(() => repository.settings.adminsOf(from).isNotEmpty);
    await old.stop();
    lists = [
      listOf(ann, [to]),
      listOf(bob, [to]),
    ];
    final (room, move) = enter();
    await eventually(() => move.state.move != null);
    expect(room.state.isRelayDown, isTrue);
    expect(move.state.move!.isByAdmin, isFalse);
  });

  test('a community deleted from its relay asks the admins again', () async {
    await eventually(() => repository.settings.adminsOf(from).isNotEmpty);
    old.stored.clear();
    lists = [
      listOf(admin, [from, to]),
    ];
    expect(await repository.findMove(from, isGone: true), isNotNull);
    lists = [
      listOf(ann, [to]),
      listOf(bob, [to]),
    ];
    expect(await repository.findMove(from, isGone: true), isNull);
  });

  test('an ignored move stays away', () async {
    lists = [
      listOf(admin, [to]),
    ];
    final (_, move) = enter();
    await eventually(() => move.state.move != null);
    await move.ignore();
    expect(move.state.move, isNull);
    expect(await repository.findMove(from, isRelayDown: true), isNull);

    final saved = CommunitySettings.fromJson(repository.settings.toJson());
    expect(saved.isMoveIgnored(from, to), isTrue);
    expect(saved, repository.settings);
  });

  test('communities I am not in are not checked', () async {
    expect(await repository.findMove(to, isRelayDown: true), isNull);
    expect(asked, isEmpty);
  });
}
