import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/db/db_wrapper.dart';
import 'package:nostr_core_enhanced/db/nostr_cache_manager.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/nostr_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/logic/communities_cubit/communities_cubit.dart';
import 'package:yakihonne/logic/notifications_cubit/notifications_cubit.dart';
import 'package:yakihonne/models/community_notification.dart';
import 'package:yakihonne/models/community_settings.dart';
import 'package:yakihonne/models/mute_model.dart';
import 'package:yakihonne/models/wot_configuration.dart';
import 'package:yakihonne/repositories/communities_repository.dart';
import 'package:yakihonne/repositories/community_notifications.dart';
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
  WotConfiguration getWotConfiguration(String pubkey) => WotConfiguration(
        pubkey: pubkey,
        threshold: 5,
        notifications: false,
        privateMessages: false,
        postActions: false,
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Repository extends CommunitiesRepository {
  GroupsList list = const GroupsList();
  final _announced = StreamController<GroupsList?>.broadcast();

  void announce() => _announced.add(list);

  @override
  Stream<GroupsList?> get listChanges => _announced.stream;

  @override
  GroupsList? get groupsList => list;
}

void main() {
  final other = 'b' * 64;
  late FakeCommunityRelay relay;
  late _Repository repository;
  late CommunityNotifications notifications;
  late String me;
  late int startedAt;
  final delivered = <Event>[];
  var isInFront = true;

  int now() => DateTime.now().millisecondsSinceEpoch ~/ 1000;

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
    repository = _Repository();
    repository.list = const GroupsList()
        .addGroup(GroupId('g', relay.url), name: 'Garden Club')
        .addGroup(GroupId('h', relay.url), name: 'Street Photography');
    delivered.clear();
    startedAt = now() - 10;
  });

  tearDown(() async {
    await notifications.dispose();
    await repository.relays.dispose();
    await relay.stop();
  });

  List<Map<String, dynamic>> filters() => [
        for (final message in relay.received)
          if (message[0] == 'REQ') ...message.skip(2).cast(),
      ];

  Future<void> start({
    CommunityNotificationDelivery? deliver,
    int subscriptions = 1,
  }) async {
    notifications = CommunityNotifications(
      repository: repository,
      startedAt: startedAt,
      nameOf: (_) => null,
      isInFront: () => isInFront,
      deliver: deliver ??
          (event, _) async {
            delivered.add(event);
            return true;
          },
    );
    await eventually(() => filters().length == subscriptions);
  }

  Map<String, dynamic> message(
    String content, {
    String group = 'g',
    int kind = 9,
    String? from,
    int? at,
    bool toMe = true,
    List<List<String>> tags = const [],
  }) =>
      relay.event(
        kind,
        group: group,
        pubkey: from ?? other,
        createdAt: at ?? now(),
        content: content,
        tags: [
          if (toMe) ['p', me],
          ...tags,
        ],
      );

  List<String> contents() => delivered.map((e) => e.content).toList();

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 200));

  test('one subscription per relay asks for mentions and replies', () async {
    await start();
    final filter = filters().single;
    expect(filter['kinds'], [9, 1111]);
    expect((filter['#h'] as List).toSet(), {'g', 'h'});
    expect(filter['#p'], [me]);
    expect(filter['since'], startedAt);
  });

  test('skips own events, muted users, history and repeats', () async {
    final muted = 'd' * 64;
    nostrRepository.muteModel.usersMutes.add(muted);
    relay.stored.add(message('old', at: startedAt - 60));
    await start();

    relay
      ..push(message('own', from: me))
      ..push(message('muted', from: muted))
      ..push(message('not for me', toMe: false));
    final event = message('hello');
    relay
      ..push(event)
      ..push(event);
    await eventually(() => delivered.isNotEmpty);
    await settle();
    expect(contents(), ['hello']);

    await notifications.dispose();
    delivered.clear();
    await start(subscriptions: 2);
    await settle();
    expect(delivered, isEmpty);
  });

  test('a muted community is left out and has no dot', () async {
    final group = GroupId('g', relay.url);
    await repository.updateSettings((s) => s.withMuted(group, isMuted: true));
    await start();
    expect(filters().single['#h'], ['h']);

    final communities = CommunitiesCubit(repository: repository);
    addTearDown(communities.close);
    await repository.updateSettings(
      (s) => s.withLastRead({group: startedAt, GroupId('h', relay.url): 1}),
    );
    repository.announce();
    relay
      ..stored.add(message('in g'))
      ..push(message('in h', group: 'h'));
    await communities.refresh();
    await eventually(() => communities.entryOf(group)?.lastMessage != null);
    expect(communities.entryOf(group)!.isUnread, isFalse);
    await eventually(
      () => communities.entryOf(GroupId('h', relay.url))!.isUnread,
    );
    await settle();
    expect(contents(), ['in h']);
  });

  test('a chat being read does not notify, its threads do', () async {
    final group = GroupId('g', relay.url);
    addTearDown(() => isInFront = true);
    await start();
    await repository.relays.open(group);
    relay
      ..push(message('on screen'))
      ..push(message('in a thread', kind: 1111))
      ..push(message('elsewhere', group: 'h'));
    await eventually(() => delivered.length == 2);
    await settle();
    expect(contents(), ['in a thread', 'elsewhere']);

    isInFront = false;
    relay.push(message('app in the background'));
    await eventually(() => delivered.length == 3);

    isInFront = true;
    await repository.relays.close(group);
    relay.push(message('after leaving'));
    await eventually(() => delivered.length == 4);
  });

  test('unmuting starts from now', () async {
    final group = GroupId('g', relay.url);
    await repository.updateSettings((s) => s.withMuted(group, isMuted: true));
    await start();
    relay.stored.add(message('while muted', at: now() - 3));
    await repository.updateSettings((s) => s.withMuted(group, isMuted: false));
    await eventually(() => filters().length == 2);
    relay.push(message('after'));
    await eventually(() => delivered.isNotEmpty);
    await settle();
    expect(contents(), ['after']);
  });

  test('every message has no p filter, off has no subscription', () async {
    await start();
    await repository.updateSettings(
      (s) => s.withNotifications(CommunityNotificationsMode.every),
    );
    await eventually(() => filters().length == 2);
    expect(filters().last.containsKey('#p'), isFalse);
    relay.push(message('for all', toMe: false));
    await eventually(() => delivered.isNotEmpty);

    await repository.updateSettings(
      (s) => s.withNotifications(CommunityNotificationsMode.off),
    );
    relay.push(message('silent'));
    await settle();
    expect(contents(), ['for all']);
    expect(filters(), hasLength(2));
  });

  test('what came while the app was closed arrives at the next start',
      () async {
    final g = GroupId('g', relay.url);
    await start();
    await eventually(
      () => repository.relays.stateOf(g.relay).isOnline,
    );
    await notifications.saveProgress();
    await notifications.dispose();

    final closedAt = now();
    relay.stored.addAll([
      message('reply while away', at: closedAt + 20),
      message('already read', at: closedAt + 5),
      message('thread while away', at: closedAt + 4, kind: 1111),
      message('before closing', at: closedAt - 100),
    ]);
    await repository
        .updateSettings((s) => s.withLastRead({g: closedAt + 10}));
    startedAt = closedAt + 60;
    await start(subscriptions: 2);
    await eventually(() => delivered.length == 2);
    await settle();
    expect(contents(), unorderedEquals([
      'reply while away',
      'thread while away',
    ]));
  });

  test('catching up is limited to a week', () async {
    await localDatabaseRepository.setCommunityNotificationsUntil(
      me,
      {GroupId('g', relay.url).relay: 1000},
    );
    await start();
    final since = filters().single['since'] as int;
    expect(since, closeTo(now() - 7 * 86400, 5));
  });

  test('tells replies, mentions and messages apart', () {
    CommunityNotificationType typeOf(Map<String, dynamic> json) =>
        CommunityNotification.typeOf(Event.fromJson(json), me);

    notifications = CommunityNotifications(
      repository: repository,
      deliver: (_, __) async => true,
    );
    expect(
      typeOf(message('ok', tags: [
        ['q', '1' * 64, relay.url, me],
      ])),
      CommunityNotificationType.reply,
    );
    expect(
      typeOf(message('ok', tags: [
        ['q', '1' * 64, relay.url, other],
      ])),
      CommunityNotificationType.mention,
    );
    expect(
      typeOf(message('ok', kind: 1111, tags: [
        ['e', '1' * 64, relay.url, me],
      ])),
      CommunityNotificationType.reply,
    );
    expect(
      typeOf(message('hi nostr:${Nip19.encodePubkey(me)}')),
      CommunityNotificationType.mention,
    );
    expect(
      typeOf(message('ok', toMe: false)),
      CommunityNotificationType.message,
    );
  });

  test('reaches the notifications list and survives a restart', () async {
    final cubit = NotificationsCubit();
    addTearDown(cubit.close);
    await start(deliver: cubit.addCommunityEvent);
    cubit.communityEvents = notifications.eventsOf;
    relay.push(message('hello'));
    await eventually(() => cubit.state.events.isNotEmpty);
    expect(cubit.state.isRead, isFalse);

    final event = cubit.state.events.single;
    expect(notifications.of(event)!.groupId, GroupId('g', relay.url));
    expect(notifications.of(event)!.name, 'Garden Club');

    await notifications.dispose();
    await start(deliver: cubit.addCommunityEvent, subscriptions: 2);
    expect(notifications.eventsOf(me).map((e) => e.id), [event.id]);
    cubit.markRead();
    await settle();
    expect(cubit.state.isRead, isTrue);
  });
}
