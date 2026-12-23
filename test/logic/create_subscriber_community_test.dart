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
import 'package:yakihonne/repositories/subscriber_communities_repository.dart';
import 'package:yakihonne/utils/utils.dart';

import '../support/fake_community_relay.dart';
import '../support/fake_subscriber_api.dart';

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
  int edits = 0;

  @override
  GroupsList? get groupsList => saved;

  @override
  Future<GroupsListEditResult> editGroupsList(
    GroupsList Function(GroupsList list) change,
  ) async {
    edits++;
    saved = change(saved);
    return GroupsListEditResult(GroupsListEditStatus.success, list: saved);
  }
}

void main() {
  late FakeCommunityRelay relay;
  late FakePlansRelay plans;
  late _Repository repository;
  late SubscriberCommunitiesRepository subscribers;
  late String me;
  CreateCommunityCubit? cubit;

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
    plans = FakePlansRelay();
    subscribers = SubscriberCommunitiesRepository(
      api: FakeSubscriberApi().api,
      communities: repository,
      fetchPlans: plans.fetch,
      publishPlans: plans.publish,
    );
  });

  tearDown(() async {
    await cubit?.close();
    cubit = null;
    await repository.relays.dispose();
    await relay.stop();
  });

  Future<CreateCommunityCubit> open({bool worksWithSubscriptions = true}) async {
    final opened = cubit = CreateCommunityCubit(
      repository: repository,
      subscribers: subscribers,
      hasPlan: () => false,
      defaultRelays: [relay.url],
      subscriptionRelays: [if (worksWithSubscriptions) relay.url],
    )..setName('Studio');
    await eventually(
      () =>
          opened.state.ownPlans != null &&
          opened.state.relays.first.access != CreateRelayAccess.checking,
    );
    return opened..setForSubscribers();
  }

  List<String> flagsOf(Map<String, dynamic> event) => [
        for (final tag in (event['tags'] as List).cast<List<dynamic>>())
          if (const {'private', 'restricted', 'closed'}.contains(tag.first))
            tag.first as String,
      ];

  group('editing the plans', () {
    final groupId = GroupId('new', 'wss://premium.yakihonne.com');

    test('adds the community and keeps everything else', () async {
      final old = plansEvent(me, createdAt: 50, extra: [
        ['old', 'tag'],
      ]);
      final newest = plansEvent(
        me,
        createdAt: currentUnixTimestampSeconds() + 1000,
        content: 'keep me',
        extra: [
          ['discount', 'lightning', 'p1', '10', 'percentage'],
          ['something', 'we', 'do not', 'know'],
          ['group', 'first', 'wss://premium.yakihonne.com'],
          ['empty'],
        ],
      );
      plans.events.addAll([newest, old]);

      expect(await subscribers.addToPlans(groupId), AddToPlansStatus.added);
      final sent = plans.published.single;
      expect(sent.kind, 30164);
      expect(sent.pubkey, me);
      expect(sent.sig, isNotEmpty);
      expect(sent.content, 'keep me');
      expect(sent.createdAt, newest.createdAt + 1);
      expect(sent.tags, [
        ...newest.tags,
        ['group', 'new', 'wss://premium.yakihonne.com'],
      ]);
    });

    test('is not published again when it is already there', () async {
      plans.events.add(
        plansEvent(me, extra: [
          ['group', 'new', 'premium.yakihonne.com/'],
        ]),
      );
      expect(await subscribers.addToPlans(groupId), AddToPlansStatus.added);
      expect(plans.published, isEmpty);
    });

    test('is not published when the plans cannot be loaded', () async {
      plans
        ..events.add(plansEvent(me))
        ..answered = 0;
      expect(await subscribers.addToPlans(groupId), AddToPlansStatus.notLoaded);
      plans.answered = 2;
      expect(await subscribers.addToPlans(groupId), AddToPlansStatus.notLoaded);
      expect(plans.published, isEmpty);
    });

    test('is not published when there are no plans', () async {
      plans.events.add(plansEvent('b' * 64));
      expect(await subscribers.addToPlans(groupId), AddToPlansStatus.noPlans);
      expect(plans.published, isEmpty);
    });
  });

  group('creating for subscribers', () {
    test('sends every step in order', () async {
      plans.events.add(plansEvent(me));
      final opened = await open();
      expect(opened.state.isForSubscribers, isTrue);
      expect(await opened.create(), CreateCommunityResult.created);

      expect(relay.written.map((e) => e['kind']), [9007, 9002]);
      expect(
        flagsOf(relay.written.last),
        unorderedEquals(['private', 'restricted', 'closed']),
      );
      final groupId = opened.state.groupId!;
      expect(repository.saved.groups.single.groupId, groupId);
      expect(
        plans.published.single.tags.last,
        ['group', groupId.id, groupId.relay],
      );
    });

    test('continues at the plans and never creates twice', () async {
      plans.events.add(plansEvent(me));
      final opened = await open();
      plans.accepts = false;
      expect(await opened.create(), CreateCommunityResult.plansNotUpdated);
      final groupId = opened.state.groupId;
      expect(groupId, isNotNull);
      expect(opened.state.isCreating, isFalse);

      opened.setInviteOnly(isInviteOnly: false);
      expect(opened.state.isForSubscribers, isTrue);

      plans.answered = 0;
      expect(await opened.create(), CreateCommunityResult.plansNotUpdated);
      plans
        ..answered = 5
        ..accepts = true;
      expect(await opened.create(), CreateCommunityResult.created);
      expect(relay.written.map((e) => e['kind']), [9007, 9002]);
      expect(repository.edits, 1);
      expect(plans.published, hasLength(1));
      expect(opened.state.groupId, groupId);
    });

    test('continues at the settings when those failed', () async {
      plans.events.add(plansEvent(me));
      final opened = await open();
      relay.onWrite = (event) => event['kind'] == 9002
          ? (isAccepted: false, message: 'error: try later')
          : (isAccepted: true, message: '');
      expect(await opened.create(), CreateCommunityResult.refused);
      expect(plans.published, isEmpty);
      relay.onWrite = (_) => (isAccepted: true, message: '');
      expect(await opened.create(), CreateCommunityResult.created);
      expect(relay.written.map((e) => e['kind']), [9007, 9002, 9002]);
      expect(plans.published, hasLength(1));
    });

    test('needs own plans', () async {
      final opened = await open();
      expect(opened.state.ownPlans, OwnPlansStatus.none);
      expect(opened.state.isForSubscribers, isFalse);

      plans.events.add(plansEvent(me));
      await opened.loadPlans();
      opened.setForSubscribers();
      expect(opened.state.isForSubscribers, isTrue);
    });

    test('needs a relay that works with subscriptions', () async {
      plans.events.add(plansEvent(me));
      final opened = await open(worksWithSubscriptions: false);
      opened
        ..next()
        ..next();
      expect(opened.state.step, CreateCommunityStep.relay);
      expect(
        opened.state.relayOptions.single.access,
        CreateRelayAccess.noSubscriptions,
      );
      expect(opened.state.canGoOn, isFalse);
      expect(await opened.create(), CreateCommunityResult.stopped);
      expect(relay.written, isEmpty);

      opened.setInviteOnly(isInviteOnly: true);
      expect(opened.state.canGoOn, isTrue);
    });

    test('needs a relay with private communities', () async {
      relay.supportedNips = [11, 29];
      plans.events.add(plansEvent(me));
      final opened = await open();
      expect(
        opened.state.relayOptions.single.access,
        CreateRelayAccess.noSubscriptions,
      );
    });
  });
}
