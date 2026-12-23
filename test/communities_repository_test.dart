import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/db/nostr_cache_manager.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/nostr_core.dart';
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

  test('sign-in switch is off by default and saved per account', () async {
    expect(communitiesRepository.isAutoSignIn(community), isFalse);
    await communitiesRepository.setAutoSignIn('$community/', enabled: true);
    expect(CommunitiesRepository().isAutoSignIn(community), isTrue);

    final first = currentSigner;
    currentSigner = newSigner();
    expect(communitiesRepository.isAutoSignIn(community), isFalse);

    currentSigner = first;
    await communitiesRepository.setAutoSignIn(community, enabled: false);
    expect(CommunitiesRepository().isAutoSignIn(community), isFalse);
  });

  test('another account does not see the previous relays', () async {
    expect(await communitiesRepository.communityRelays(), {community});
    currentSigner = newSigner();
    expect(await communitiesRepository.communityRelays(), isEmpty);
  });
}
