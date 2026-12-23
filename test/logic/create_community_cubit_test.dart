import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/db/db_wrapper.dart';
import 'package:nostr_core_enhanced/db/nostr_cache_manager.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/nostr_core.dart';
import 'package:nostr_core_enhanced/services/groups_list_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/logic/create_community_cubit/create_community_cubit.dart';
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
  GroupsList saved = const GroupsList();

  @override
  GroupsList? get groupsList => saved;

  @override
  Future<GroupsListEditResult> editGroupsList(
    GroupsList Function(GroupsList list) change,
  ) async {
    saved = change(saved);
    return GroupsListEditResult(GroupsListEditStatus.success, list: saved);
  }
}

void main() {
  late FakeCommunityRelay relay;
  late _Repository repository;
  late CreateCommunityCubit cubit;
  late String me;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    localDatabaseRepository = LocalDatabaseRepository();
    final keys = Keychain.generate();
    currentSigner = Bip340EventSigner(keys.private, keys.public);
    me = keys.public;
    nc = _FakeCore();
    relay = await FakeCommunityRelay.start();
    repository = _Repository();
  });

  tearDown(() async {
    await cubit.close();
    await repository.relays.dispose();
    await relay.stop();
  });

  Future<void> ready({bool isInviteOnly = false}) async {
    cubit = CreateCommunityCubit(
      repository: repository,
      hasPlan: () => false,
      defaultRelays: [relay.url],
    )
      ..setName(' Garden Club ')
      ..setAbout('Seeds')
      ..setInviteOnly(isInviteOnly: isInviteOnly);
    await eventually(
      () => cubit.state.relays.first.access != CreateRelayAccess.checking,
    );
  }

  List<String>? tag(Map<String, dynamic> event, String name) =>
      (event['tags'] as List)
          .cast<List<dynamic>>()
          .where((t) => t.first == name)
          .firstOrNull
          ?.cast<String>();

  test('creates, edits in a later second, then saves the list', () async {
    await ready(isInviteOnly: true);
    expect(cubit.state.relays.first.access, CreateRelayAccess.asksOnCreate);
    expect(await cubit.create(), CreateCommunityResult.created);

    expect(relay.written.map((e) => e['kind']), [9007, 9002]);
    final [made, edited] = relay.written;
    final id = tag(made, 'h')![1];
    expect(id, matches(RegExp(r'^[A-Za-z0-9]{16}$')));
    expect(tag(edited, 'h')![1], id);
    expect(
      edited['created_at'] as int,
      greaterThan(made['created_at'] as int),
    );
    expect(tag(edited, 'name'), ['name', 'Garden Club']);
    expect(tag(edited, 'closed'), ['closed']);
    expect(tag(edited, 'restricted'), ['restricted']);
    expect(tag(edited, 'private'), isNull);
    expect(
      tag(edited, 'supported_kinds')!.toSet(),
      {
        'supported_kinds',
        ...['9', '11', '1111', '1068', '1018', '31922', '31923', '31925'],
        ...['9041', '7', '9000', '9001', '9002', '9005', '9008', '9009'],
        ...['9010', '9022'],
      },
    );
    expect(repository.saved.groups.single.name, 'Garden Club');
    expect(repository.saved.groups.single.groupId, GroupId(id, relay.url));
  });

  test('continues the same community after a failed step', () async {
    await ready();
    relay.onWrite = (event) => event['kind'] == 9002
        ? (isAccepted: false, message: 'error: try later')
        : (isAccepted: true, message: '');
    expect(await cubit.create(), CreateCommunityResult.refused);
    final groupId = cubit.state.groupId;
    expect(groupId, isNotNull);
    expect(repository.saved.groups, isEmpty);

    relay.onWrite = (_) => (isAccepted: true, message: '');
    expect(await cubit.create(), CreateCommunityResult.created);
    expect(relay.written.map((e) => e['kind']), [9007, 9002, 9002]);
    expect(cubit.state.groupId, groupId);
  });

  test('a relay that refuses lets the user pick another one', () async {
    await ready();
    relay.onWrite = (_) => (isAccepted: false, message: 'restricted: no');
    expect(await cubit.create(), CreateCommunityResult.refused);
    expect(cubit.state.groupId, isNull);
    expect(cubit.state.isCreating, isFalse);
  });

  test('the relay member list decides who can create', () async {
    relay.stored.add(
      relay.event(13534, pubkey: FakeCommunityRelay.self, tags: [
        ['member', 'd' * 64],
      ]),
    );
    await ready();
    expect(cubit.state.relays.first.access, CreateRelayAccess.needsInvite);
    expect(cubit.state.selectedRelay, isNull);
    expect(cubit.state.step, CreateCommunityStep.basics);

    relay.stored.single['tags'] = [
      ['member', me],
    ];
    await cubit.checkRelay(cubit.state.relays.first.relay);
    expect(cubit.state.relays.first.access, CreateRelayAccess.allowed);
    expect(cubit.state.selectedRelay, cubit.state.relays.first.relay);
  });

  test('the first relay wins unless the user picked another one', () async {
    final second = await FakeCommunityRelay.start();
    addTearDown(second.stop);
    relay.stored.add(
      relay.event(13534, pubkey: FakeCommunityRelay.self, tags: [
        ['member', 'd' * 64],
      ]),
    );
    cubit = CreateCommunityCubit(
      repository: repository,
      hasPlan: () => false,
      defaultRelays: [relay.url, second.url],
    );
    await eventually(
      () => cubit.state.relays
          .every((r) => r.access != CreateRelayAccess.checking),
    );
    final [first, other] = cubit.state.relays;
    expect(first.canSelect, isFalse);
    expect(other.isFromCommunity, isFalse);
    expect(cubit.state.selectedRelay, other.relay);

    relay.stored.clear();
    await cubit.checkRelay(first.relay);
    expect(cubit.state.selectedRelay, first.relay);

    cubit.selectRelay(other.relay);
    await cubit.checkRelay(first.relay);
    expect(cubit.state.selectedRelay, other.relay);
  });

  test('steps need a name and go back one at a time', () async {
    await ready();
    cubit
      ..setName(' ')
      ..next();
    expect(cubit.state.step, CreateCommunityStep.basics);
    cubit
      ..setName('Garden')
      ..next()
      ..next()
      ..next();
    expect(cubit.state.step, CreateCommunityStep.review);
    expect(cubit.back(), isTrue);
    expect(cubit.state.step, CreateCommunityStep.relay);
  });
}
