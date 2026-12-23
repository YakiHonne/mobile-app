import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/db/db_wrapper.dart';
import 'package:nostr_core_enhanced/db/nostr_cache_manager.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/nostr_core.dart';
import 'package:nostr_core_enhanced/services/groups_list_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/logic/community_settings_cubit/community_settings_cubit.dart';
import 'package:yakihonne/logic/create_community_cubit/create_community_cubit.dart';
import 'package:yakihonne/models/community_settings.dart';
import 'package:yakihonne/repositories/communities_repository.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';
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

class _Repository extends CommunitiesRepository {
  GroupsList list = const GroupsList();
  bool canSave = true;
  int edits = 0;
  final _announced = StreamController<GroupsList?>.broadcast();

  @override
  Stream<GroupsList?> get listChanges => _announced.stream;

  @override
  GroupsList? get groupsList => list;

  @override
  Future<GroupsListEditResult> editGroupsList(
    GroupsList Function(GroupsList list) change,
  ) async {
    edits++;
    if (!canSave) {
      return const GroupsListEditResult(GroupsListEditStatus.notLoaded);
    }
    list = change(list);
    _announced.add(list);
    return GroupsListEditResult(GroupsListEditStatus.success, list: list);
  }
}

void main() {
  const own = 'wss://groups.example.org';
  late FakeCommunityRelay relay;
  late _Repository repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    localDatabaseRepository = LocalDatabaseRepository();
    final keys = Keychain.generate();
    currentSigner = Bip340EventSigner(keys.private, keys.public);
    nc = _FakeCore();
    relay = await FakeCommunityRelay.start();
    repository = _Repository()
      ..list = const GroupsList(
        tags: [
          ['group', 'g', own, 'Garden Club', 'extra'],
          ['r', own],
          ['x', 'kept'],
        ],
        content: 'secret',
      );
  });

  tearDown(() async {
    await repository.relays.dispose();
    await relay.stop();
  });

  CommunitySettingsCubit open() {
    final cubit = CommunitySettingsCubit(
      repository: repository,
      nameOf: (_) => null,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  test('reads relay addresses', () {
    const read = CommunitiesRepository.relayFromAddress;
    expect(read(' Groups.Example.com/ '), 'wss://groups.example.com');
    expect(read('https://groups.example.com'), 'wss://groups.example.com');
    expect(read('ws://127.0.0.1:80'), 'ws://127.0.0.1:80');
    for (final bad in ['', 'hello', 'two words.com', 'wss://']) {
      expect(read(bad), isNull, reason: bad);
    }
  });

  test('settings are saved for each account', () async {
    const every = CommunityNotificationsMode.every;
    const mentions = CommunityNotificationsMode.mentions;
    expect(repository.settings.notifications, mentions);
    expect(
      repository.settings.createRelay,
      CreateCommunityCubit.defaultRelay,
    );
    await repository.updateSettings(
      (s) => s.withNotifications(every).withCreateRelay('$own/'),
    );
    expect(CommunitiesRepository().settings.notifications, every);
    expect(CommunitiesRepository().settings.createRelay, own);

    final keys = Keychain.generate();
    currentSigner = Bip340EventSigner(keys.private, keys.public);
    expect(repository.settings.notifications, mentions);
  });

  test('adding a relay only adds its r tag, and it can be removed', () async {
    final before = repository.list;
    for (final name in ['One', 'Two', 'Three', 'Four']) {
      relay.stored.add(
        relay.event(39000, group: name, tags: [
          ['name', name],
        ]),
      );
    }
    relay.stored.add(
      relay.event(39000, group: 'z', tags: [
        ['name', 'Hidden'],
        ['hidden'],
      ]),
    );
    final cubit = open();

    expect(await cubit.addRelay(relay.url), AddRelayResult.added);
    expect(repository.list.tags, [
      ...before.tags,
      ['r', relay.url],
    ]);
    expect(repository.list.content, 'secret');
    await eventually(() => cubit.state.added.isNotEmpty);
    final names = cubit.state.added.single.names;
    expect(names, hasLength(3));
    expect(names, isNot(contains('Hidden')));
    expect(relay.written, isEmpty);
    expect(await cubit.addRelay('${relay.url}/'), AddRelayResult.alreadyAdded);

    expect(await cubit.removeRelay(relay.url), isTrue);
    expect(repository.list.tags, before.tags);
    expect(repository.list.content, 'secret');
  });

  test('the relay of a joined community is never removed', () async {
    expect(await repository.removeRelay(own), isTrue);
    expect(repository.list.hasRelay(own), isTrue);
  });

  test('nothing is added for a bad address or an unloaded list', () async {
    final cubit = open();
    expect(await cubit.addRelay('hello'), AddRelayResult.badAddress);
    expect(
      await cubit.addRelay('ws://127.0.0.1:1'),
      AddRelayResult.unreachable,
    );
    expect(repository.edits, 0);
    repository.canSave = false;
    expect(await cubit.addRelay(relay.url), AddRelayResult.notSaved);
    expect(repository.list.hasRelay(relay.url), isFalse);
  });

  test('turning automatic sign-in back on signs in at once', () async {
    repository.list = const GroupsList().addGroup(GroupId('g', relay.url));
    final cubit = open();
    await cubit.setAutoSignIn(relay.url, enabled: false);
    await repository.relays.queryRelay(relay.url, [
      Filter(kinds: [39000], limit: 1),
    ]);
    expect(relay.signIns, 0);
    await cubit.setAutoSignIn(relay.url, enabled: true);
    await eventually(() => relay.signIns == 1);
  });

  test('the create page picks the saved relay', () async {
    final second = await FakeCommunityRelay.start();
    addTearDown(second.stop);
    repository.list = const GroupsList();
    await repository.updateSettings((s) => s.withCreateRelay(second.url));
    final cubit = CreateCommunityCubit(
      repository: repository,
      hasPlan: () => false,
      defaultRelays: [relay.url],
    );
    addTearDown(cubit.close);
    await eventually(
      () =>
          cubit.state.relays.length == 2 &&
          cubit.state.relays.every((r) => r.canSelect),
    );
    expect(cubit.state.selectedRelay, second.url);
    cubit.selectRelay(relay.url);
    await cubit.checkRelay(second.url);
    expect(cubit.state.selectedRelay, relay.url);
  });
}
