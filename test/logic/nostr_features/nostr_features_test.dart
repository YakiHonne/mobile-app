import 'dart:convert';

// Used to construct a BOLT11 fixture for the app's decoder.
// ignore: depend_on_referenced_packages
import 'package:bech32/bech32.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/db/nostr_cache_manager.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/nostr_core.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/common/nostr_features/custom_emojis.dart';
import 'package:yakihonne/common/nostr_features/profile_status.dart';
import 'package:yakihonne/common/nostr_features/zap_goals.dart';
import 'package:yakihonne/globals.dart';
import 'package:yakihonne/models/article_model.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final author = _signer(1);
  final provider = _signer(2);
  final sender = _signer(3);

  test('article keeps the complete goal tag through local storage', () async {
    final tag = ['goal', 'goal-id', 'wss://relay.example', 'extension'];
    final event = (await Event.genEvent(
      signer: author,
      kind: EventKind.LONG_FORM,
      content: 'Article',
      tags: [
        ['d', 'article'],
        tag
      ],
    ))!;
    final article = Article.fromJson(Article.fromEvent(event).toJson());

    expect(article.goalTags, [tag]);
  });

  test('a cached article picks up a goal added on web and respects removal',
      () async {
    Future<Event> version(int timestamp, {List<String>? goal}) async =>
        (await Event.genEvent(
          signer: author,
          kind: EventKind.LONG_FORM,
          createdAt: timestamp,
          content: 'Article',
          tags: [
            ['d', 'article'],
            if (goal != null) goal,
          ],
        ))!;

    final earlier = await version(1800000000);
    const relay = 'wss://relay.example';
    final articleAddress = Article.fromEvent(earlier).address;
    final goal = (await ZapGoals.sign(
      ZapGoalDraft(BigInt.from(100), 'Funding goal', null),
      author,
      [relay],
      articleAddress: articleAddress,
    ))!;
    expect(goal.aTags, [articleAddress]);
    final tag = ['goal', goal.id, relay];
    final added = await version(1800000001, goal: tag);
    final removed = await version(1800000002);

    final core = _GoalRelay([added, goal]);
    nc = core;
    currentUserRelayList = UserRelayList(
      pubkey: author.getPublicKey(),
      relays: {},
      createdAt: 0,
      refreshedTimestamp: 0,
    );
    final cached = Article.fromEvent(earlier);
    final lookup = ZapGoals.forArticle(cached);
    expect(ZapGoals.forArticle(cached), same(lookup));
    expect(
        (await lookup.timeout(const Duration(seconds: 2)))?.event.id, goal.id);

    core.events = [removed, goal];
    expect(await ZapGoals.forArticle(Article.fromEvent(added)), isNull);
  });

  test('only emits one tag for each valid, selected shortcode used', () {
    final tags = [
      [
        'emoji',
        'cat-dance',
        'https://example.org/cat.gif',
        '30030:author:pack'
      ],
      ['emoji', 'plain', 'https://example.org/plain.png'],
      ['emoji', 'forged', 'file:///private/photos.png'],
      ['emoji', 'missing-image'],
    ];
    final emojis = CustomEmoji.fromTags(tags);

    expect(
        CustomEmoji.usedTags(
          ':plain: :unknown: :plain: :cat-dance:',
          emojis.values,
        ),
        [tags[0], tags[1]]);
    expect(
      CustomEmoji.usedTags(
        'https://example.org/:plain: :cat-dance:',
        emojis.values,
      ),
      [tags[0]],
    );
    expect(reactionCustomEmoji(Event.partial(kind: 7, content: ':plain:')),
        isNull);
  });

  test('an unavailable emoji list is never overwritten by a pack update',
      () async {
    nc = _OfflineRelay([]);
    currentUserRelayList = UserRelayList(
      pubkey: author.getPublicKey(),
      relays: {},
      createdAt: 0,
      refreshedTimestamp: 0,
    );

    await expectLater(
      CustomEmojiRepository.updatePack(
        author,
        '30030:${author.getPublicKey()}:cats',
        add: true,
      ),
      throwsA(isA<EmojiListUnavailable>()),
    );
  });

  test('custom recents are deduplicated, ordered and scoped to the account',
      () async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    final pubkey = author.getPublicKey();
    final cat = CustomEmoji(
      'cat',
      'https://example.org/cat.gif',
      '30030:$pubkey:cats',
    );
    const wave = CustomEmoji('wave', 'https://example.org/wave.png');

    await CustomEmojiRepository.recordRecent(pubkey, cat);
    await CustomEmojiRepository.recordRecent(pubkey, wave);
    await CustomEmojiRepository.recordRecent(pubkey, cat);
    await prefs.reload();

    expect(
      CustomEmojiRepository.recentEmojis(pubkey).map((emoji) => emoji.toTag()),
      [cat.toTag(), wave.toTag()],
    );
    expect(CustomEmojiRepository.recentEmojis(sender.getPublicKey()), isEmpty);
  });

  test('saved packs open from disk and survive an unavailable relay refresh',
      () async {
    final pubkey = sender.getPublicKey();
    final address = '30030:$pubkey:cats';
    final pack = (await Event.genEvent(
      signer: sender,
      kind: 30030,
      content: '',
      tags: [
        ['d', 'cats'],
        ['title', 'Cats'],
        ['emoji', 'cat', 'https://example.org/cat.gif'],
      ],
    ))!;
    SharedPreferences.setMockInitialValues({
      'custom_emoji_library_v1_$pubkey': jsonEncode({
        'syncAfter': DateTime.now()
            .add(const Duration(minutes: 30))
            .millisecondsSinceEpoch,
        'saved': [address],
        'singles': [],
        'packs': [pack.toJson()],
      }),
    });
    prefs = await SharedPreferences.getInstance();
    final relay = _OfflineRelay([]);
    nc = relay;
    currentUserRelayList = UserRelayList(
      pubkey: pubkey,
      relays: {},
      createdAt: 0,
      refreshedTimestamp: 0,
    );

    final cached = CustomEmojiRepository.cachedLibrary(pubkey)!;
    expect(cached.byPack[address]?.single.token, ':cat:');
    expect(await CustomEmojiRepository.load(pubkey), same(cached));
    expect(relay.connections, 0);

    expect(
        await CustomEmojiRepository.load(pubkey, refresh: true), same(cached));
    expect(await CustomEmojiRepository.load(pubkey), same(cached));
    expect(relay.connections, 1);
  });

  test('a cleared or expired profile status is hidden', () {
    final event = Event.partial(
      kind: 30315,
      content: 'Writing',
      tags: [
        ['d', 'general'],
        ['expiration', '1800000000'],
      ],
    );
    final expiry = DateTime.fromMillisecondsSinceEpoch(1800000000000);
    expect(
        isProfileStatusVisible(
            event, expiry.subtract(const Duration(seconds: 1))),
        isTrue);
    expect(isProfileStatusVisible(event, expiry), isFalse);
    expect(
        isProfileStatusVisible(
          Event.partial(kind: 30315),
          expiry,
        ),
        isFalse);
  });

  test('article goal counts earlier authorized receipts and rejects forgeries',
      () async {
    final article = '${EventKind.LONG_FORM}:${author.getPublicKey()}:article';
    final request = (await Event.genEvent(
      signer: sender,
      kind: EventKind.ZAP_REQUEST,
      content: '',
      createdAt: 1800000000,
      tags: [
        ['p', author.getPublicKey()],
        ['a', article],
        ['amount', '21000'],
      ],
    ))!;
    final description = request.toJsonString();
    final receiptTags = [
      ['p', author.getPublicKey()],
      ['a', article],
      ['description', description],
      ['bolt11', _invoice(description)],
    ];
    Future<Event> receipt(EventSigner signer, int time) async =>
        (await Event.genEvent(
          signer: signer,
          kind: EventKind.ZAP,
          content: '',
          tags: receiptTags,
          createdAt: time,
        ))!;

    final valid = await receipt(provider, 1800000001);
    final forged = await receipt(sender, 1800000001);
    final late = await receipt(provider, 1800000003);
    int? verifiedAmount(Event event, String address) =>
        ZapGoals.verifiedReceipt(
          event,
          provider.getPublicKey(),
          author.getPublicKey(),
          goalId: 'new-goal-id',
          articleAddress: address,
          closedAt: 1800000002,
        )?.millisats;

    expect(verifiedAmount(valid, article), 21000);
    expect(verifiedAmount(forged, article), isNull);
    expect(verifiedAmount(late, article), isNull);
    expect(
        verifiedAmount(
            valid, '${EventKind.LONG_FORM}:${sender.getPublicKey()}:elsewhere'),
        isNull);

    valid.tags[3][1] = _invoice('modified description');
    expect(verifiedAmount(valid, article), isNull);
  });

  test('hasLightningAddress accepts valid lud16/lud06 and rejects empty/bad',
      () {
    final pubkey = author.getPublicKey();
    final words = convertBits(
      utf8.encode('https://example.com/lnurlp/alice'),
      8,
      5,
      true,
    );
    final validLud06 = Bech32Encoder().convert(Bech32('lnurl', words), 1024);

    expect(
      ZapGoals.hasLightningAddress(
        Metadata.empty(pubkey: pubkey).copyWith(lud16: 'alice@yakihonne.com'),
      ),
      isTrue,
    );
    expect(
      ZapGoals.hasLightningAddress(
        Metadata.empty(pubkey: pubkey).copyWith(lud06: validLud06),
      ),
      isTrue,
    );
    expect(
      ZapGoals.hasLightningAddress(Metadata.empty(pubkey: pubkey)),
      isFalse,
    );
    expect(
      ZapGoals.hasLightningAddress(
        Metadata.empty(pubkey: pubkey)
            .copyWith(lud16: 'not-an-address', lud06: 'lnurl1invalid'),
      ),
      isFalse,
    );
  });
}

class _GoalRelay extends Fake implements NostrCore {
  _GoalRelay(this.events);

  List<Event> events;

  @override
  final NostrDB db = _EmptyGoalCache();

  @override
  List<String> activeRelays() => [];

  @override
  List<String> missingRelays(List<String> currentRelays) => [];

  @override
  Future<String> doQuery(
    List<Filter> filters,
    List<String> relays, {
    int timeOut = 5,
    bool includeExpired = true,
    EventsSource source = EventsSource.cacheFirst,
    void Function()? onFinished,
    void Function(Event, String)? eventCallBack,
    void Function(String, OKEvent, String, List<String>)? eoseCallBack,
    int? startingTimeout,
    Duration? connectTimeout,
  }) async {
    for (final event in events) {
      if (filters
          .any((filter) => filter.kinds?.contains(event.kind) ?? false)) {
        eventCallBack?.call(event, relays.first);
      }
    }
    return 'test-subscription';
  }
}

class _OfflineRelay extends _GoalRelay {
  _OfflineRelay(super.events);

  int connections = 0;

  @override
  Future<void> connectRelays(
    List<String> relays, {
    bool? fromIdleState,
    bool? waitForAuth,
    Duration? connectTimeout,
  }) async {
    connections++;
  }

  @override
  bool isWebSocketOpen(String url) => false;
}

class _EmptyGoalCache extends Fake implements NostrDB {
  @override
  Future<Event?> loadEventById(String id, bool r) async => null;

  @override
  Future<UserRelayList?> loadUserRelayList(String pubkey) async => null;
}

Bip340EventSigner _signer(int n) {
  final privateKey = n.toRadixString(16).padLeft(64, '0');
  return Bip340EventSigner(privateKey, Keychain.getPublicKey(privateKey));
}

String _invoice(String description) {
  final hash = sha256.convert(utf8.encode(description));
  final words = convertBits(hash.bytes, 8, 5, true);
  return Bech32Encoder().convert(
    Bech32('lnbc210n', [
      ...List<int>.filled(7, 0),
      23,
      words.length >> 5,
      words.length & 31,
      ...words,
      ...List<int>.filled(104, 0),
    ]),
    1024,
  );
}
