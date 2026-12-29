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
import 'package:yakihonne/logic/subscriber_community_cubit/subscriber_community_cubit.dart';
import 'package:yakihonne/models/community_settings.dart';
import 'package:yakihonne/models/mute_model.dart';
import 'package:yakihonne/repositories/communities_repository.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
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
  final creator = 'd' * 64;
  final other = 'e' * 64;

  late FakeCommunityRelay relay;
  late FakeSubscriberApi server;
  late FakePlansRelay plans;
  late _Repository repository;
  late SubscriberCommunitiesRepository subscribers;
  late CommunitiesCubit communities;
  late GroupId group;
  late String me;
  CommunityRoomCubit? room;
  SubscriberCommunityCubit? cubit;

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
    server = FakeSubscriberApi();
    plans = FakePlansRelay();
    subscribers = SubscriberCommunitiesRepository(
      api: server.api,
      communities: repository,
      fetchPlans: plans.fetch,
      publishPlans: plans.publish,
    );
    relay.stored.add(
      relay.event(39000, tags: [
        ['name', 'Studio'],
        ['private'],
        ['restricted'],
        ['closed'],
      ]),
    );
  });

  tearDown(() async {
    await cubit?.close();
    await room?.close();
    cubit = null;
    room = null;
    await communities.close();
    await repository.relays.dispose();
    await relay.stop();
  });

  SubscriberCommunityCubit open() {
    final opened = room = CommunityRoomCubit(
      groupId: group,
      repository: repository,
      communities: communities,
    );
    return cubit = SubscriberCommunityCubit(
      room: opened,
      repository: subscribers,
      paymentCheckDelay: const Duration(milliseconds: 5),
      listDelay: const Duration(milliseconds: 20),
    );
  }

  List<List<String>> groupTag() => [
        ['group', group.id, group.relay],
      ];

  void knowCreator() => server.answer(FakeSubscriberApi.creators, {
        'creators': {CommunitySettings.keyOf(group): creator},
      });

  void useCreator({bool hasPrices = true}) {
    knowCreator();
    plans.events.add(
      plansEvent(creator, hasPrices: hasPrices, extra: groupTag()),
    );
  }

  void addLists({List<String> members = const []}) {
    relay
      ..push(relay.event(39001, tags: [
        ['p', creator, 'admin'],
      ]))
      ..push(relay.event(39002, tags: [
        for (final member in members) ['p', member],
      ]));
  }

  Future<SubscriberCommunityCubit> openAt(SubscriberStage stage) async {
    final opened = open();
    await eventually(
      () =>
          opened.state.stage == stage && room!.state.info != null,
    );
    return opened;
  }

  void letInOnJoin() => relay.onWrite = (event) {
        if (event['kind'] == 9021) {
          addLists(members: [me]);
        }
        return (isAccepted: true, message: '');
      };

  section('finding the creator', () {
    test('asks the api without a login and checks the plans', () async {
      useCreator();
      server.setSubscription(other, 'active');
      final opened = await openAt(SubscriberStage.notSubscribed);

      expect(opened.state.creator, creator);
      expect(opened.state.plans!.methods.single.plans.single.amount, '21000');
      expect(server.calls.first.path, FakeSubscriberApi.creators);
      expect(server.calls.first.body, {
        'groups': [
          {'relay': group.relay, 'group_id': 'g'},
        ],
      });
      expect(plans.asked, [
        [creator],
      ]);
      expect(server.logIns, 0);
    });

    test('uses the visible admins instead of the api', () async {
      plans.events.add(plansEvent(creator, extra: groupTag()));
      server.setSubscription(creator, 'active');
      addLists(members: [me]);
      final opened = await openAt(SubscriberStage.member);

      expect(opened.state.creator, creator);
      expect(server.countOf(FakeSubscriberApi.creators), 0);
    });

    test('is invite only when the endpoint is missing or offline', () async {
      await openAt(SubscriberStage.notForSubscribers);
      expect(room!.state.status, CommunityRoomStatus.locked);
      expect(plans.asked, isEmpty);
      await cubit!.close();
      await room!.close();

      server.answer(FakeSubscriberApi.creators, 'nope', status: 404);
      await openAt(SubscriberStage.notForSubscribers);
      expect(cubit!.state.isForSubscribers, isFalse);
    });

    test('is invite only when the newest plans no longer list it', () async {
      knowCreator();
      plans.events.addAll([
        plansEvent(creator, createdAt: 200),
        plansEvent(creator, extra: groupTag()),
        plansEvent(other, createdAt: 300, extra: groupTag()),
      ]);
      await openAt(SubscriberStage.notForSubscribers);
    });

    test('ignores plans of another payment service', () async {
      knowCreator();
      plans.events.add(
        Event.withoutSignature(
          kind: 30164,
          pubkey: creator,
          content: '',
          tags: [
            ['d', 'x'],
            ['gateway', 'x'],
            ['u', 'https://yakihonne.com.evil.example/pay'],
            ...groupTag(),
          ],
        ),
      );
      await openAt(SubscriberStage.notForSubscribers);
    });

    test('checks many communities in groups of 50', () async {
      final groups = [for (var i = 0; i < 51; i++) GroupId('g$i', group.relay)];
      server.answer(FakeSubscriberApi.creators, {
        'creators': {
          CommunitySettings.keyOf(groups[0]): creator,
          CommunitySettings.keyOf(groups[50]): creator,
          CommunitySettings.keyOf(GroupId('unasked', group.relay)): creator,
          CommunitySettings.keyOf(groups[1]): 'not a key',
        },
      });
      plans.events.add(
        plansEvent(creator, extra: [
          ['group', 'g0', group.relay],
        ]),
      );
      expect(await subscribers.subscriberOnesOf(groups), {groups[0]});
      expect(server.countOf(FakeSubscriberApi.creators), 2);
    });
  });

  section('states', () {
    test('no prices', () async {
      useCreator(hasPrices: false);
      server.setSubscription(other, 'active');
      await openAt(SubscriberStage.noPrices);
    });

    test('logged out shows the prices without asking for them', () async {
      useCreator();
      currentSigner = null;
      final opened = await openAt(SubscriberStage.notSubscribed);
      expect(opened.state.connection, SubscriberConnection.loggedOut);
      expect(server.countOf(FakeSubscriberApi.subscriptions), 0);
      expect(await opened.join(), SubscriberJoinResult.stopped);
    });

    test('an expired login is renewed without asking to connect', () async {
      useCreator();
      server.answerInOrder(FakeSubscriberApi.subscriptions, [
        (status: 401, body: {'message': 'The user is logged out'}),
        (
          status: 200,
          body: {
            'subscriptions': [
              {'creator_pubkey': creator, 'display_status': 'active'},
            ],
          },
        ),
      ]);
      await openAt(SubscriberStage.subscribed);
      expect(server.logIns, 1);
    });

    test('a refused login shows the prices as not connected', () async {
      useCreator();
      server.canLogIn = false;
      server.answer(
        FakeSubscriberApi.subscriptions,
        {'message': 'Please log in'},
        status: 401,
      );
      final opened = await openAt(SubscriberStage.notSubscribed);
      expect(opened.state.connection, SubscriberConnection.notConnected);
      expect(server.logIns, 1);
    });

    test('a 401 after a network change logs in and repeats once', () async {
      useCreator();
      server.answerInOrder(FakeSubscriberApi.subscriptions, [
        (status: 401, body: {'message': 'This user has a faulty token.'}),
        (
          status: 200,
          body: {
            'subscriptions': [
              {'creator_pubkey': creator, 'display_status': 'active'},
            ],
          },
        ),
      ]);
      await openAt(SubscriberStage.subscribed);
      expect(server.logIns, 1);
      expect(server.countOf(FakeSubscriberApi.subscriptions), 2);
    });

    test('canceling still counts, past_due does not', () async {
      useCreator();
      server.setSubscription(creator, 'canceling');
      final opened = await openAt(SubscriberStage.subscribed);
      server.setSubscription(creator, 'past_due');
      await opened.refresh();
      expect(opened.state.stage, SubscriberStage.notSubscribed);
    });

    test('a member whose subscription ended sees when', () async {
      useCreator();
      addLists(members: [me]);
      server.setSubscription(creator, 'canceled', next: 1700000000);
      final opened = await openAt(SubscriberStage.ended);
      expect(
        opened.state.endedAt,
        DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000),
      );

      final future =
          DateTime.now().add(const Duration(days: 3)).millisecondsSinceEpoch;
      server.setSubscription(
        creator,
        'canceled',
        cancelAt: future ~/ 1000,
        next: 1700000000,
      );
      await opened.refresh();
      expect(opened.state.stage, SubscriberStage.ended);
      expect(opened.state.endedAt, isNull);

      server.setSubscription(creator, 'active');
      await opened.refresh();
      expect(opened.state.stage, SubscriberStage.member);
    });

    test('someone with a role never sees the ended bar', () async {
      plans.events.add(plansEvent(creator, extra: groupTag()));
      relay.push(relay.event(39001, tags: [
        ['p', creator, 'admin'],
        ['p', me, 'moderator'],
      ]));
      server.answer(FakeSubscriberApi.subscriptions, {
        'subscriptions': <Object>[],
      });
      await openAt(SubscriberStage.member);
    });

    test('a member stays a member when subscriptions cannot be read',
        () async {
      useCreator();
      addLists(members: [me]);
      await openAt(SubscriberStage.member);
    });
  });

  section('joining', () {
    test('sends the code, loads the lists and saves the community', () async {
      useCreator();
      server
        ..setSubscription(creator, 'active')
        ..answer(FakeSubscriberApi.join, {'status': 'code', 'code': 'abc'});
      letInOnJoin();
      final opened = await openAt(SubscriberStage.subscribed);
      final steps = <SubscriberJoinStep>[];
      final listener = opened.stream.listen((s) {
        if (s.isJoining && (steps.isEmpty || steps.last != s.joinStep)) {
          steps.add(s.joinStep);
        }
      });

      expect(await opened.join(), SubscriberJoinResult.joined);
      await listener.cancel();
      expect(steps, SubscriberJoinStep.values);
      expect(opened.state.stage, SubscriberStage.member);
      expect(room!.state.status, CommunityRoomStatus.ready);
      final request = relay.written.single;
      expect(request['kind'], 9021);
      expect(request['pubkey'], me);
      expect(request['tags'], contains(equals(['code', 'abc'])));
      expect(repository.saved.groups.single.groupId, group);
      expect(server.countOf(FakeSubscriberApi.failed), 0);
    });

    test('duplicate counts as joined', () async {
      useCreator();
      server
        ..setSubscription(creator, 'active')
        ..answer(FakeSubscriberApi.join, {'status': 'code', 'code': 'abc'});
      relay.onWrite = (_) {
        addLists(members: [me]);
        return (isAccepted: false, message: 'duplicate: already a member');
      };
      final opened = await openAt(SubscriberStage.subscribed);
      expect(await opened.join(), SubscriberJoinResult.joined);
      expect(server.countOf(FakeSubscriberApi.failed), 0);
    });

    test('waiting is saved until the relay lists the user', () async {
      useCreator();
      server
        ..setSubscription(creator, 'active')
        ..answer(FakeSubscriberApi.join, {'status': 'waiting'});
      final opened = await openAt(SubscriberStage.subscribed);
      expect(await opened.join(), SubscriberJoinResult.waiting);
      expect(opened.state.stage, SubscriberStage.waiting);
      expect(relay.written, isEmpty);
      expect(
        localDatabaseRepository
            .getCommunitySettings(me)
            .waitingCreatorOf(group),
        creator,
      );
      expect(
        localDatabaseRepository
            .getCommunitySettings(other)
            .waitingCreatorOf(group),
        isNull,
      );

      await opened.close();
      await room!.close();
      await openAt(SubscriberStage.waiting);
      await cubit!.close();
      await room!.close();

      addLists(members: [me]);
      await openAt(SubscriberStage.member);
      expect(repository.settings.waitingCreatorOf(group), isNull);
      expect(repository.saved.groups.single.groupId, group);
    });

    test('waiting ends when the subscription ends', () async {
      useCreator();
      await repository.updateSettings((s) => s.withWaiting(group, creator));
      server.setSubscription(creator, 'canceled');
      await openAt(SubscriberStage.notSubscribed);
      expect(repository.settings.waitingCreatorOf(group), isNull);
    });

    test('a code the relay refuses is reported', () async {
      useCreator();
      server
        ..setSubscription(creator, 'active')
        ..answer(FakeSubscriberApi.join, {'status': 'code', 'code': 'old'})
        ..answer(FakeSubscriberApi.failed, {'status': 'waiting'});
      relay.onWrite =
          (_) => (isAccepted: false, message: 'restricted: group is closed');
      final opened = await openAt(SubscriberStage.subscribed);

      expect(await opened.join(), SubscriberJoinResult.waiting);
      expect(opened.state.stage, SubscriberStage.waiting);
      expect(server.calls.last.body, {
        'relay': group.relay,
        'group_id': 'g',
        'code': 'old',
        'reason': 'restricted: group is closed',
      });
      expect(repository.saved.groups, isEmpty);
    });

    test('nobody is put on the list when the report fails', () async {
      useCreator();
      server
        ..setSubscription(creator, 'active')
        ..answer(FakeSubscriberApi.join, {'status': 'code', 'code': 'old'});
      relay.onWrite = (_) => (isAccepted: false, message: 'blocked: no');
      final opened = await openAt(SubscriberStage.subscribed);
      expect(await opened.join(), SubscriberJoinResult.tryAgain);
      expect(opened.state.stage, SubscriberStage.subscribed);
      expect(repository.settings.waiting, isEmpty);
    });

    test('other relay errors are not reported', () async {
      useCreator();
      server
        ..setSubscription(creator, 'active')
        ..answer(FakeSubscriberApi.join, {'status': 'code', 'code': 'abc'});
      relay.onWrite =
          (_) => (isAccepted: false, message: 'rate-limited: slow down');
      final opened = await openAt(SubscriberStage.subscribed);
      expect(await opened.join(), SubscriberJoinResult.tryAgain);
      expect(opened.state.stage, SubscriberStage.subscribed);
      expect(server.countOf(FakeSubscriberApi.failed), 0);
    });

    test('a relay that stops answering lets the user try again', () async {
      useCreator();
      server
        ..setSubscription(creator, 'active')
        ..answer(FakeSubscriberApi.join, {'status': 'code', 'code': 'abc'});
      final opened = await openAt(SubscriberStage.subscribed);
      relay.isSilent = true;
      expect(await opened.join(), SubscriberJoinResult.tryAgain);
      expect(relay.written.single['kind'], 9021);
      expect(opened.state.stage, SubscriberStage.subscribed);
      expect(server.countOf(FakeSubscriberApi.failed), 0);
      expect(repository.settings.waiting, isEmpty);

      relay.isSilent = false;
      letInOnJoin();
      expect(await opened.join(), SubscriberJoinResult.joined);
      expect(server.countOf(FakeSubscriberApi.join), 2);
    });

    test('a 401 logs in and repeats once', () async {
      useCreator();
      server
        ..setSubscription(creator, 'active')
        ..answerInOrder(FakeSubscriberApi.join, [
          (status: 401, body: {'message': 'This user has a faulty token.'}),
          (status: 200, body: {'status': 'waiting'}),
        ]);
      final opened = await openAt(SubscriberStage.subscribed);
      expect(await opened.join(), SubscriberJoinResult.waiting);
      expect(server.logIns, 1);
      expect(server.countOf(FakeSubscriberApi.join), 2);
    });

    test('a second 401 stops there', () async {
      useCreator();
      server
        ..setSubscription(creator, 'active')
        ..answer(FakeSubscriberApi.join, {'message': 'no'}, status: 401);
      final opened = await openAt(SubscriberStage.subscribed);
      expect(await opened.join(), SubscriberJoinResult.notConnected);
      expect(server.countOf(FakeSubscriberApi.join), 2);
      expect(relay.written, isEmpty);
    });

    test('not subscribed goes back to the prices', () async {
      useCreator();
      server
        ..setSubscription(creator, 'active')
        ..answer(
          FakeSubscriberApi.join,
          {'error': 'not_subscribed', 'creator_pubkey': creator},
          status: 403,
        );
      final opened = await openAt(SubscriberStage.subscribed);
      final joining = opened.join();
      await eventually(() => server.countOf(FakeSubscriberApi.join) == 1);
      server.setSubscription(creator, 'canceled');
      expect(await joining, SubscriberJoinResult.notSubscribed);
    });

    test('an endpoint that is not there yet changes nothing', () async {
      useCreator();
      server
        ..setSubscription(creator, 'active')
        ..answer(FakeSubscriberApi.join, 'not found', status: 404);
      final opened = await openAt(SubscriberStage.subscribed);
      expect(await opened.join(), SubscriberJoinResult.tryAgain);
      expect(opened.state.stage, SubscriberStage.subscribed);
      expect(relay.written, isEmpty);
    });

    test('a community taken out of the plans becomes invite only', () async {
      useCreator();
      server
        ..setSubscription(creator, 'active')
        ..answer(
          FakeSubscriberApi.join,
          {'error': 'not_subscriber_community'},
          status: 404,
        );
      final opened = await openAt(SubscriberStage.subscribed);
      expect(await opened.join(), SubscriberJoinResult.stopped);
      expect(opened.state.stage, SubscriberStage.notForSubscribers);
    });
  });

  section('paying', () {
    test('checks until the subscription is there', () async {
      useCreator();
      server.setSubscription(creator, 'canceled');
      final opened = await openAt(SubscriberStage.notSubscribed);
      final before = server.countOf(FakeSubscriberApi.subscriptions);
      final checking = opened.checkPayment();
      expect(opened.state.isCheckingPayment, isTrue);
      await eventually(
        () => server.countOf(FakeSubscriberApi.subscriptions) >= before + 3,
      );
      server.setSubscription(creator, 'active');
      await checking;
      expect(opened.state.stage, SubscriberStage.subscribed);
      expect(opened.state.isCheckingPayment, isFalse);
    });

    test('stops after ten checks', () async {
      useCreator();
      server.setSubscription(creator, 'canceled');
      final opened = await openAt(SubscriberStage.notSubscribed);
      final before = server.countOf(FakeSubscriberApi.subscriptions);
      await opened.checkPayment();
      expect(server.countOf(FakeSubscriberApi.subscriptions), before + 10);
      expect(opened.state.stage, SubscriberStage.notSubscribed);
    });

    test('coming back checks only after a payment was started', () async {
      useCreator();
      server.setSubscription(creator, 'canceled');
      final opened = await openAt(SubscriberStage.notSubscribed);
      final before = server.countOf(FakeSubscriberApi.subscriptions);
      await opened.onResumed();
      expect(server.countOf(FakeSubscriberApi.subscriptions), before);

      opened.onPaymentStarted();
      server.setSubscription(creator, 'active');
      await opened.onResumed();
      expect(opened.state.stage, SubscriberStage.subscribed);
    });
  });
}

void section(String name, void Function() body) => group(name, body);
