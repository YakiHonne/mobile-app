import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/db/nostr_cache_manager.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/nostr_core.dart';
import 'package:nostr_core_enhanced/services/groups_list_service.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/repositories/communities_repository.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';
import 'package:yakihonne/repositories/nostr_functions_repository.dart';
import 'package:yakihonne/utils/utils.dart';

class _FakeDb implements NostrDB {
  List<Event> events = [];

  @override
  Future<List<Event>> loadEvents({
    required Filter f,
    bool includeExpired = true,
    String? currentUser,
    List<String>? relays,
  }) async =>
      events
          .where(
            (e) =>
                f.kinds!.contains(e.kind) && f.authors!.contains(e.pubkey),
          )
          .toList();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCore implements NostrCore {
  _FakeCore(this.db);

  @override
  NostrDB db;

  Map<String, ReadWriteMarker>? published;

  @override
  Future<void> connectNonConnectedRelays(
    Set<String> relays, {
    Duration? connectTimeout,
  }) async {}

  @override
  Future<UserRelayList?> setNip65Relays(
    Map<String, ReadWriteMarker> newRelays,
    List<String> relays,
    EventSigner signer,
    OKCallBack okCallBack,
  ) async {
    published = newRelays;
    return UserRelayList(
      pubkey: signer.getPublicKey(),
      relays: newRelays,
      createdAt: 1,
      refreshedTimestamp: 1,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FlakyRepository extends CommunitiesRepository {
  _FlakyRepository() : super(retryDelays: const [Duration.zero]);

  bool isDown = true;
  GroupsList saved = const GroupsList(
    tags: [
      ['group', 'old', 'wss://groups.example', 'Old'],
    ],
  );
  int attempts = 0;

  @override
  Future<GroupsListEditResult> editGroupsList(
    GroupsList Function(GroupsList list) change,
  ) async {
    attempts++;
    if (isDown) {
      return const GroupsListEditResult(GroupsListEditStatus.notLoaded);
    }
    saved = change(saved);
    return GroupsListEditResult(GroupsListEditStatus.success, list: saved);
  }
}

void main() {
  const community = 'wss://groups.example';
  const own = 'wss://nos.lol';
  const both = {
    own: ReadWriteMarker.readWrite,
    community: ReadWriteMarker.readWrite,
  };

  late _FakeCore core;
  late String pubkey;

  EventSigner newSigner() {
    final keys = Keychain.generate();
    return Bip340EventSigner(keys.private, keys.public);
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    localDatabaseRepository = LocalDatabaseRepository();
    currentSigner = newSigner();
    pubkey = currentSigner!.getPublicKey();
    final db = _FakeDb();
    db.events = [
      Event.withoutSignature(
        kind: EventKind.GROUPS_LIST,
        tags: [
          ['group', 'g', community],
        ],
        content: '',
        pubkey: pubkey,
        createdAt: 10,
      ),
    ];
    core = _FakeCore(db);
    nc = core;
    currentUserRelayList = UserRelayList(
      pubkey: pubkey,
      relays: {own: ReadWriteMarker.readWrite},
      createdAt: 1,
      refreshedTimestamp: 1,
    );
    communitiesRepository = CommunitiesRepository();
  });

  test('a community relay never reaches the relay list by itself', () async {
    final result = await NostrFunctionsRepository.publishRelayList(
      relays: both,
      publishTo: [own],
    );
    expect(result, isNull);
    expect(core.published, isNull);
    expect(await NostrFunctionsRepository.connectToRelay(own), isTrue);
  });

  test('the user can add a community relay from Relays settings', () async {
    final result = await NostrFunctionsRepository.publishRelayList(
      relays: both,
      publishTo: [own],
      addedByUser: [community],
    );
    expect(result?.urls, contains(community));
  });

  test('sign-in is on by default and turning it off is saved', () async {
    expect(communitiesRepository.isAutoSignIn(community), isTrue);
    await communitiesRepository.setAutoSignIn('$community/', enabled: false);
    expect(CommunitiesRepository().isAutoSignIn(community), isFalse);

    final first = currentSigner;
    currentSigner = newSigner();
    expect(communitiesRepository.isAutoSignIn(community), isTrue);

    currentSigner = first;
    await communitiesRepository.setAutoSignIn(community, enabled: true);
    expect(CommunitiesRepository().isAutoSignIn(community), isTrue);
  });

  test('Not now holds until the app is opened again', () async {
    expect(communitiesRepository.shouldAskToSignIn(community), isFalse);
    await communitiesRepository.setAutoSignIn(community, enabled: false);
    expect(communitiesRepository.shouldAskToSignIn(community), isTrue);
    communitiesRepository.declineSignIn(community);
    expect(communitiesRepository.shouldAskToSignIn(community), isFalse);
    expect(CommunitiesRepository().shouldAskToSignIn(community), isTrue);
  });

  test('a change that could not be saved is kept and retried', () async {
    final joined = GroupId('new', community);
    final repository = _FlakyRepository();
    await repository.updateSettings((s) => s.withJoined(joined, 'New'));
    expect(repository.isInList(joined), isTrue);
    expect(repository.isOwnRelay(community), isTrue);

    expect(await repository.saveUnsavedChanges(), isFalse);
    expect(CommunitiesRepository().isInList(joined), isTrue);

    repository.isDown = false;
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(repository.attempts, 2);
    expect(repository.settings.unsavedChanges, isEmpty);
    expect(repository.saved.groups.map((g) => g.name), ['Old', 'New']);

    repository.isDown = true;
    expect(await repository.removeFromList(joined), isFalse);
    expect(repository.isInList(joined), isFalse);
    repository.isDown = false;
    repository.retryUnsavedChanges();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(repository.saved.groups.map((g) => g.name), ['Old']);
  });

  test('only relays of joined communities count as own', () async {
    (core.db as _FakeDb).events = [
      Event.withoutSignature(
        kind: EventKind.GROUPS_LIST,
        tags: [
          ['group', 'g', community],
          ['r', 'wss://browse.example'],
        ],
        content: '',
        pubkey: pubkey,
        createdAt: 10,
      ),
    ];
    await communitiesRepository.loadGroupsList();
    expect(communitiesRepository.isOwnRelay('$community/'), isTrue);
    expect(communitiesRepository.isOwnRelay('wss://browse.example'), isFalse);
  });

  test('another account does not see the previous relays', () async {
    expect(await communitiesRepository.communityRelays(), {community});
    currentSigner = newSigner();
    expect(await communitiesRepository.communityRelays(), isEmpty);
  });
}
