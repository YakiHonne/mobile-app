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
import 'package:yakihonne/logic/manage_community_cubit/manage_community_cubit.dart';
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

  @override
  GroupsList? get groupsList => _list;

  @override
  Future<GroupsListEditResult> editGroupsList(
    GroupsList Function(GroupsList list) change,
  ) async {
    _list = change(_list);
    return GroupsListEditResult(GroupsListEditStatus.success, list: _list);
  }
}

void main() {
  late FakeCommunityRelay relay;
  late _Repository repository;
  late CommunitiesCubit communities;
  late CommunityRoomCubit room;
  late ManageCommunityCubit cubit;
  late GroupId group;
  late String me;
  final other = 'b' * 64;
  final third = 'd' * 64;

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
    await cubit.close();
    await room.close();
    await communities.close();
    await repository.relays.dispose();
    await relay.stop();
  });

  List<List<String>> tagsOf(Map<String, dynamic> event) =>
      (event['tags'] as List).map((t) => (t as List).cast<String>()).toList();

  List<String>? tag(Map<String, dynamic> event, String name) =>
      tagsOf(event).where((t) => t.first == name).firstOrNull;

  Map<String, dynamic> sent(int kind) =>
      relay.written.lastWhere((e) => e['kind'] == kind);

  Future<void> open({
    List<List<String>> info = const [],
    Map<String, String>? admins,
    List<String> members = const [],
  }) async {
    final roles = {...admins ?? {me: 'admin'}};
    final people = {...roles.keys, ...members};

    void publishAdmins() => relay.push(
          relay.event(39001, tags: [
            for (final a in roles.entries) ['p', a.key, a.value],
          ]),
        );
    void publishMembers() => relay.push(
          relay.event(39002, tags: [
            for (final m in people) ['p', m],
          ]),
        );

    relay.push(
      relay.event(39000, tags: [
        ['name', 'Garden Club'],
        ...info,
      ]),
    );
    publishAdmins();
    publishMembers();

    relay.onWrite = (event) {
      final tags = tagsOf(event);
      switch (event['kind']) {
        case 9002:
          relay.push(
            relay.event(39000, tags: [
              for (final t in tags)
                if (t.first != 'h' && t.first != 'previous') t,
            ]),
          );
        case 9000:
          for (final p in tags.where((t) => t.first == 'p')) {
            people.add(p[1]);
            p.length > 2 ? roles[p[1]] = p[2] : roles.remove(p[1]);
          }
          publishAdmins();
          publishMembers();
        case 9001:
          for (final p in tags.where((t) => t.first == 'p')) {
            people.remove(p[1]);
            roles.remove(p[1]);
          }
          publishAdmins();
          publishMembers();
        case 9010:
          relay.push(
            relay.event(39005, tags: [
              for (final t in tags)
                if (t.first == 'e' || t.first == 'a') t,
            ]),
          );
      }
      return (isAccepted: true, message: '');
    };

    room = CommunityRoomCubit(
      groupId: group,
      repository: repository,
      communities: communities,
    );
    cubit = ManageCommunityCubit(
      room: room,
      repository: repository,
      updateTimeout: const Duration(seconds: 1),
    );
    await eventually(() => room.state.members != null && room.state.canRead);
  }

  test('changing the name keeps everything else', () async {
    await open(info: [
      ['about', 'Seeds'],
      ['picture', 'https://p'],
      ['banner', 'https://b'],
      ['closed'],
      ['restricted'],
      ['supported_kinds', '9', '7777'],
      ['parent', 'x'],
    ]);
    cubit.setName(' New name ');
    expect(cubit.state.canSaveInfo(room.state.info), isTrue);

    expect(await cubit.saveInfo(), ManageResult.done);
    final event = sent(9002);
    expect(tag(event, 'name'), ['name', 'New name']);
    expect(tag(event, 'about'), ['about', 'Seeds']);
    expect(tag(event, 'picture'), ['picture', 'https://p']);
    expect(tag(event, 'banner'), ['banner', 'https://b']);
    expect(tag(event, 'closed'), isNotNull);
    expect(tag(event, 'restricted'), isNotNull);
    expect(tag(event, 'private'), isNull);
    expect(tag(event, 'parent'), ['parent', 'x']);
    expect(
      tag(event, 'supported_kinds'),
      containsAll(['9', '7777', '9000', '9002', '9008', '9022']),
    );
    expect(room.state.name, 'New name');
    expect(cubit.state.canSaveInfo(room.state.info), isFalse);
  });

  test('starts from the newest info, not the one on screen', () async {
    await open(info: [
      ['about', 'Old'],
    ]);
    relay.stored.add(
      relay.event(39000, tags: [
        ['name', 'Garden Club'],
        ['about', 'Changed by another admin'],
      ]),
    );
    cubit.setName('New name');

    expect(await cubit.saveInfo(), ManageResult.done);
    expect(
      tag(sent(9002), 'about'),
      ['about', 'Changed by another admin'],
    );
  });

  test('switches between public and invite only', () async {
    await open();
    cubit.setInviteOnly(isInviteOnly: true);
    expect(await cubit.saveAccess(), ManageResult.done);
    expect(tag(sent(9002), 'closed'), isNotNull);
    expect(tag(sent(9002), 'restricted'), isNotNull);
    expect(tag(sent(9002), 'supported_kinds'), isNull);
    expect(room.state.needsInvite, isTrue);

    cubit.setInviteOnly(isInviteOnly: false);
    expect(await cubit.saveAccess(), ManageResult.done);
    expect(tag(sent(9002), 'closed'), isNull);
    expect(tag(sent(9002), 'restricted'), isNull);
    expect(room.state.needsInvite, isFalse);
  });

  test('a subscriber community keeps its access', () async {
    await open(info: [
      ['private'],
      ['restricted'],
      ['closed'],
    ]);
    cubit
      ..setInviteOnly(isInviteOnly: false)
      ..setPost(CommunityPostType.polls, isAllowed: false);
    expect(await cubit.saveAccess(), ManageResult.done);
    expect(tag(sent(9002), 'private'), isNotNull);
    expect(tag(sent(9002), 'closed'), isNotNull);
    expect(tag(sent(9002), 'restricted'), isNotNull);
  });

  test('turns kinds of posts off and on', () async {
    await open();
    cubit
      ..setPost(CommunityPostType.polls, isAllowed: false)
      ..setPost(CommunityPostType.reactions, isAllowed: true);
    expect(await cubit.saveAccess(), ManageResult.done);
    final off = tag(sent(9002), 'supported_kinds')!;
    expect(off, containsAll(['9', '7', '31923', '9041', '9002']));
    expect(off, isNot(contains('1068')));
    expect(off, isNot(contains('1018')));
    expect(room.state.info!.allowsKind(1068), isFalse);

    cubit.setPost(CommunityPostType.polls, isAllowed: true);
    expect(await cubit.saveAccess(), ManageResult.done);
    expect(
      tag(sent(9002), 'supported_kinds'),
      containsAll(['1068', '1018']),
    );
  });

  test('adds a member once and never wipes a role', () async {
    await open(admins: {me: 'admin', other: 'moderator'});
    expect(await cubit.addMember(third), ManageResult.done);
    expect(tag(sent(9000), 'p'), ['p', third]);
    expect(room.state.isListed(third), isTrue);

    final writes = relay.written.length;
    expect(await cubit.addMember(other), ManageResult.alreadyMember);
    expect(relay.written.length, writes);
  });

  test('gives and removes a role, then removes the member', () async {
    await open(members: [other]);
    expect(
      await cubit.setRole(other, ManageCommunityCubit.moderatorRole),
      ManageResult.done,
    );
    expect(tag(sent(9000), 'p'), ['p', other, 'moderator']);
    expect(room.state.isModerator(other), isTrue);

    expect(await cubit.setRole(other, null), ManageResult.done);
    expect(tag(sent(9000), 'p'), ['p', other]);
    expect(room.state.isModerator(other), isFalse);

    expect(await cubit.removeMember(other), ManageResult.done);
    expect(tag(sent(9001), 'p'), ['p', other]);
    expect(room.state.isListed(other), isFalse);
  });

  test('a moderator is held to the smaller set of actions', () async {
    await open(
      admins: {me: 'moderator', other: 'admin'},
      members: [third],
    );
    expect(await cubit.setRole(third, 'admin'), ManageResult.notAllowed);
    expect(await cubit.removeMember(other), ManageResult.notAllowed);
    expect(await cubit.deleteCommunity(), ManageResult.notAllowed);
    expect(relay.written, isEmpty);
    expect(await cubit.removeMember(third), ManageResult.done);
  });

  test('nobody changes their own role or removes themselves', () async {
    await open();
    expect(await cubit.setRole(me, null), ManageResult.notAllowed);
    expect(await cubit.removeMember(me), ManageResult.notAllowed);
    expect(relay.written, isEmpty);
  });

  test('a refusal is reported and keeps the edits', () async {
    await open();
    relay.onWrite = (_) => (isAccepted: false, message: 'blocked: no');
    cubit.setName('New name');
    expect(await cubit.saveInfo(), ManageResult.refused);
    expect(cubit.state.name, 'New name');
    expect(cubit.state.isBusy, isFalse);
  });

  test('makes an invite and lists it with the older ones', () async {
    await open(info: [
      ['closed'],
      ['restricted'],
    ]);
    relay.stored.add(
      relay.event(9009, tags: [
        ['code', 'old'],
      ]),
    );
    await cubit.loadInvites();
    expect(cubit.state.invites.map((i) => i.code), ['old']);

    final link = await cubit.createInvite();
    final code = tag(sent(9009), 'code')![1];
    expect(GroupLink.parse(link!)!.inviteCode, code);
    expect(cubit.state.invites.map((i) => i.code), [code, 'old']);

    await cubit.loadInvites();
    expect(cubit.state.invites.map((i) => i.code), [code, 'old']);
    expect(await cubit.linkOf(cubit.state.invites.first), link);
  });

  test('unpins one item and keeps the others', () async {
    await open();
    relay.push(
      relay.event(39005, tags: [
        ['e', '1' * 64],
        ['a', '31923:$other:party'],
      ]),
    );
    await eventually(() => room.state.pins.length == 2);
    expect(
      await cubit.unpin(GroupPin('e', '1' * 64)),
      ManageResult.done,
    );
    expect(tag(sent(9010), 'e'), isNull);
    expect(tag(sent(9010), 'a'), ['a', '31923:$other:party']);
    expect(room.state.pins, [GroupPin('a', '31923:$other:party')]);
  });

  test('deleting takes the community off the list', () async {
    await open();
    await repository.addToList(group, name: 'Garden Club');
    expect(repository.isInList(group), isTrue);
    expect(await cubit.deleteCommunity(), ManageResult.done);
    expect(sent(9008)['kind'], 9008);
    expect(repository.isInList(group), isFalse);
  });
}
