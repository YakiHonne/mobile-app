import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:convert/convert.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../models/app_models/diverse_functions.dart';
import '../../repositories/localdatabase_repository.dart';
import '../../repositories/nostr_functions_repository.dart';
import '../../utils/utils.dart';
import 'event_queries.dart';

const _emojiListKind = 10030;
const _emojiPackKind = 30030;

class CustomEmoji {
  const CustomEmoji(this.shortcode, this.image, [this.pack]);

  final String shortcode;
  final String image;
  final String? pack;

  static final pattern = RegExp(r':([A-Za-z0-9_-]+):');
  static final _shortcode = RegExp(r'^[A-Za-z0-9_-]+$');

  static bool isValidShortcode(String value) => _shortcode.hasMatch(value);

  String get token => ':$shortcode:';

  CustomEmoji withAvailableShortcode(Map<String, String> imagesByShortcode) {
    var name = shortcode;
    var suffix = 2;
    while (imagesByShortcode.containsKey(name) &&
        imagesByShortcode[name] != image) {
      name = '${shortcode}_${suffix++}';
    }
    return name == shortcode ? this : CustomEmoji(name, image);
  }

  List<String> toTag() => ['emoji', shortcode, image, if (pack != null) pack!];

  static Map<String, CustomEmoji> fromTags(
    Iterable<List<String>> tags, {
    String? pack,
  }) {
    final emojis = <String, CustomEmoji>{};
    for (final tag in tags) {
      if (tag.length >= 3 &&
          tag.first == 'emoji' &&
          _shortcode.hasMatch(tag[1]) &&
          webUri(tag[2]) != null) {
        emojis.putIfAbsent(
          tag[1],
          () => CustomEmoji(
              tag[1], tag[2], pack ?? (tag.length > 3 ? tag[3] : null)),
        );
      }
    }
    return emojis;
  }

  static Set<String> shortcodesIn(String text) => {
        for (final word in text.split(RegExp(r'\s+')))
          if (!word.contains('://'))
            ...pattern.allMatches(word).map((match) => match.group(1)!),
      };

  static Iterable<List<String>> usedTags(
    String text,
    Iterable<CustomEmoji> selected,
  ) {
    final used = shortcodesIn(text);
    final byShortcode = <String, CustomEmoji>{
      for (final emoji in selected) emoji.shortcode: emoji,
    };
    return byShortcode.values
        .where((emoji) => used.contains(emoji.shortcode))
        .map((emoji) => emoji.toTag());
  }
}

class CustomEmojiPack {
  CustomEmojiPack(this.event)
      : address = '30030:${event.pubkey}:${event.dTag}',
        title = [
          eventTag(event, 'title'),
          eventTag(event, 'name'),
          event.dTag,
        ].nonNulls.firstWhere((title) => title.trim().isNotEmpty),
        cover = [
          eventTag(event, 'image'),
          eventTag(event, 'picture'),
        ].whereType<String>().where((url) => webUri(url) != null).firstOrNull;

  final Event event;
  final String address;
  final String title;
  final String? cover;

  late final emojis =
      CustomEmoji.fromTags(event.tags, pack: address).values.toList();

  bool get isSensitive => event.tags.any((tag) =>
      tag.isNotEmpty &&
      (tag.first == 'content-warning' ||
          (tag.length >= 2 &&
              tag.first == 't' &&
              tag[1].toLowerCase().contains('nsfw'))));

  bool matches(String query) =>
      title.toLowerCase().contains(query) ||
      emojis.any((emoji) => emoji.shortcode.toLowerCase().contains(query));
}

typedef EmojiLibrary = ({
  List<CustomEmojiPack> packs,
  Set<String> saved,
  List<CustomEmoji> singles,
  Map<String, List<CustomEmoji>> byPack,
});

class CustomEmojiRepository {
  static const _browseRelays = [
    'wss://relay.primal.net',
    'wss://relay.ditto.pub'
  ];
  static const _listRelays = [..._browseRelays, 'wss://yabu.me'];
  static const _batchSize = 20;
  static const recentPageSize = 30;

  static final _publishedLists = <String, Event>{};
  static final _publishedPacks = <String, Event>{};
  static final _deletedPacks = <String, Event>{};
  static const _syncInterval = Duration(minutes: 30);
  static const _retryInterval = Duration(minutes: 2);
  static final _libraries =
      <String, ({EmojiLibrary library, DateTime syncAfter})>{};
  static final _loads = <String, Future<EmojiLibrary>>{};
  static final _mutations = <String, Future<void>>{};

  static String? packAddress(String input) {
    final trimmed = input.trim().replaceFirst(RegExp(r'^nostr:'), '');
    if (trimmed.startsWith('naddr1')) {
      try {
        final decoded = Nip19.decodeShareableEntity(trimmed);
        if (decoded['kind'] == _emojiPackKind) {
          final identifier =
              utf8.decode(hex.decode(decoded['special'] as String));
          return packAddress(
              '$_emojiPackKind:${decoded['author']}:$identifier');
        }
      } catch (_) {}
      return null;
    }
    return RegExp(r'^30030:[a-f0-9]{64}:.+$').hasMatch(trimmed)
        ? trimmed
        : null;
  }

  static String _cacheKey(String pubkey) => 'custom_emoji_library_v1_$pubkey';

  static EmojiLibrary? cachedLibrary(String pubkey) {
    final cached = _libraries[pubkey];
    if (cached != null) {
      return cached.library;
    }

    try {
      final raw = prefs.getString(_cacheKey(pubkey));
      if (raw == null) {
        return null;
      }
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final library = _buildLibrary(
        addresses: (data['saved'] as List).cast<String>().toSet(),
        singles: _decodeEmojis(data['singles'] ?? const []),
        packs: _parsePacks(
          (data['packs'] as List).cast<Map<String, dynamic>>().map(
                (json) => Event.fromJson(json, verify: false),
              ),
        ),
      );
      _libraries[pubkey] = (
        library: library,
        syncAfter:
            DateTime.fromMillisecondsSinceEpoch(data['syncAfter'] as int),
      );
      return library;
    } catch (_) {
      return null;
    }
  }

  static Future<EmojiLibrary> load(String pubkey, {bool refresh = false}) {
    final cached = cachedLibrary(pubkey);
    final now = DateTime.now();
    final inFlight = _loads[pubkey];
    if (inFlight != null) {
      return inFlight;
    }
    if (!refresh &&
        cached != null &&
        now.isBefore(_libraries[pubkey]!.syncAfter)) {
      return Future.value(cached);
    }

    late final Future<EmojiLibrary> future;
    future = _load(pubkey, cached).then(
      (library) async {
        if (_loads[pubkey] == future) {
          await _storeLibrary(
              pubkey, library, DateTime.now().add(_syncInterval));
        }
        return cachedLibrary(pubkey) ?? library;
      },
      onError: (Object error, StackTrace stack) {
        final fallback = cachedLibrary(pubkey);
        if (fallback == null) {
          Error.throwWithStackTrace(error, stack);
        }
        if (_loads[pubkey] == future) {
          _libraries[pubkey] = (
            library: fallback,
            syncAfter: DateTime.now().add(_retryInterval),
          );
        }
        return fallback;
      },
    ).whenComplete(() {
      if (_loads[pubkey] == future) {
        _loads.remove(pubkey);
      }
    });
    _loads[pubkey] = future;
    return future;
  }

  static Future<void> _storeLibrary(
    String pubkey,
    EmojiLibrary library,
    DateTime syncAfter,
  ) async {
    _libraries[pubkey] = (library: library, syncAfter: syncAfter);
    try {
      await prefs.setString(
          _cacheKey(pubkey),
          jsonEncode({
            'syncAfter': syncAfter.millisecondsSinceEpoch,
            'saved': library.saved.toList(),
            'singles': library.singles.map((emoji) => emoji.toTag()).toList(),
            'packs': library.packs.map((pack) => pack.event.toJson()).toList(),
          }));
    } catch (_) {
      // Keep the in-memory library if local storage is unavailable.
    }
  }

  static Future<void> _updateCachedLibrary(
    String pubkey, {
    List<List<String>>? listTags,
    CustomEmojiPack? pack,
  }) async {
    _loads.remove(pubkey);
    final previous = cachedLibrary(pubkey);
    if (previous == null && listTags == null && pack == null) {
      return;
    }
    final addresses =
        listTags == null ? previous?.saved ?? <String>{} : _addresses(listTags);
    final library = _buildLibrary(
      addresses: addresses,
      singles: listTags == null
          ? previous?.singles ?? const []
          : CustomEmoji.fromTags(listTags).values,
      packs: _mergePacks([
        ...?previous?.packs,
        if (pack != null) pack,
      ]).values.where((pack) =>
          addresses.contains(pack.address) || pack.event.pubkey == pubkey),
    );
    await _storeLibrary(
        pubkey, library, DateTime.fromMillisecondsSinceEpoch(0));
  }

  static String _recentKey(String pubkey) => 'custom_emoji_recent_v1_$pubkey';

  static List<CustomEmoji> recentEmojis(String pubkey) {
    try {
      final raw = prefs.getString(_recentKey(pubkey));
      return raw == null ? const [] : _decodeEmojis(jsonDecode(raw));
    } catch (_) {
      return const [];
    }
  }

  static Future<void> recordRecent(String pubkey, CustomEmoji emoji) async {
    final history = [
      emoji,
      ...recentEmojis(pubkey).where((entry) =>
          entry.shortcode != emoji.shortcode ||
          entry.image != emoji.image ||
          entry.pack != emoji.pack),
    ];
    try {
      await prefs.setString(
        _recentKey(pubkey),
        jsonEncode(history.take(28).map((entry) => entry.toTag()).toList()),
      );
    } catch (_) {
      // Saving history should not block emoji selection.
    }
  }

  static List<CustomEmoji> _decodeEmojis(Object data) => [
        for (final tag in (data as List).whereType<List>())
          if (tag.every((part) => part is String))
            ...CustomEmoji.fromTags([tag.cast<String>()]).values,
      ];

  static Iterable<CustomEmoji> loadedEmojis(EmojiLibrary library) sync* {
    yield* library.singles;
    yield* library.byPack.values.expand((emojis) => emojis);
  }

  static Future<EmojiLibrary> _load(String pubkey, EmojiLibrary? cached) async {
    final result = await _readList(pubkey);
    if (result.event == null &&
        (result.answers < 2 ||
            (cached?.saved.isNotEmpty ?? false) ||
            (cached?.singles.isNotEmpty ?? false))) {
      throw StateError('Could not load the emoji list from relays');
    }
    final tags = result.event?.tags ?? const <List<String>>[];
    final addresses = _addresses(tags);
    final hints = [
      for (final tag in tags)
        if (tag.length >= 3 && tag.first == 'a' && addresses.contains(tag[1]))
          if (Relay.clean(tag[2]) case final String hint) hint,
    ];
    final packRelays = featureRelays([..._listRelays, ...hints]);
    final batches = _batches(addresses.toList(), _batchSize)
        .map((batch) => _loadPacks(batch, relays: packRelays));
    final sources = await Future.wait([
      Future.wait(batches)
          .then((batches) => batches.expand((packs) => packs).toList()),
      _ownedPacks(pubkey),
    ]);
    return _buildLibrary(
      addresses: addresses,
      singles: CustomEmoji.fromTags(tags).values,
      packs: _mergePacks([
        ...?cached?.packs.where((pack) =>
            addresses.contains(pack.address) || pack.event.pubkey == pubkey),
        ...sources.expand((packs) => packs),
      ]).values,
    );
  }

  static EmojiLibrary _buildLibrary({
    required Set<String> addresses,
    required Iterable<CustomEmoji> singles,
    required Iterable<CustomEmojiPack> packs,
  }) {
    final byAddress = {for (final pack in packs) pack.address: pack};
    final ordered = [
      for (final address in addresses)
        if (byAddress[address] case final pack?) pack,
      ...byAddress.values.where((pack) => !addresses.contains(pack.address)),
    ];
    final singleEmojis = singles.take(5000).toList();
    final names = {
      for (final emoji in singleEmojis) emoji.shortcode: emoji.image
    };
    final byPack = <String, List<CustomEmoji>>{};
    var count = singleEmojis.length;
    for (final pack
        in ordered.where((pack) => addresses.contains(pack.address))) {
      final entries = <CustomEmoji>[];
      for (final emoji in pack.emojis) {
        if (count >= 5000) {
          break;
        }
        count++;
        final entry = emoji.withAvailableShortcode(names);
        names[entry.shortcode] = entry.image;
        entries.add(entry);
      }
      if (entries.isNotEmpty) {
        byPack[pack.address] = entries;
      }
    }
    return (
      packs: ordered,
      saved: addresses,
      singles: singleEmojis,
      byPack: byPack
    );
  }

  static Future<List<CustomEmojiPack>> _ownedPacks(String pubkey) async {
    final events = await _query([
      Filter(kinds: [_emojiPackKind], authors: [pubkey]),
      Filter(kinds: [5], authors: [pubkey], k: ['30030']),
    ], featureRelays(_listRelays));
    for (final event
        in events.where((e) => e.kind == 5 && e.pubkey == pubkey)) {
      for (final address in _addresses(event.tags)) {
        if (address.startsWith('30030:$pubkey:') &&
            isNewerEvent(event, _deletedPacks[address])) {
          _deletedPacks[address] = event;
        }
      }
    }
    return _parsePacks([
      ...events.where((e) => e.pubkey == pubkey),
      ..._publishedPacks.values.where((e) => e.pubkey == pubkey),
    ]);
  }

  static Future<({Event? event, int answers, bool received})> _readList(
      String pubkey) async {
    final relays = {...currentUserRelayList.urls, ..._listRelays}
        .map((url) => Relay.clean(url))
        .nonNulls
        .toSet();
    final client = nc;
    await client.connectRelays(
      client.missingRelays(relays.toList()),
      connectTimeout: const Duration(seconds: 2),
    );
    final connected = relays.where(client.isWebSocketOpen).toList();
    Event? latest = _publishedLists[pubkey];
    if (connected.isEmpty) {
      return (event: latest, answers: 0, received: false);
    }
    final answers = <String>{};
    var received = false;
    final complete = Completer<void>();
    final id = client.addSubscription(
      [
        Filter(kinds: [_emojiListKind], authors: [pubkey])
      ],
      connected,
      removeRemoteSignerRelay: false,
      eoseCallBack: (_, ok, relay, __) {
        if (ok.status) {
          answers.add(relay);
        }
        if (answers.length == connected.length && !complete.isCompleted) {
          complete.complete();
        }
      },
      eventCallBack: (event, _) {
        if (event.kind == _emojiListKind &&
            event.pubkey == pubkey &&
            isSignedEvent(event)) {
          received = true;
          if (isNewerEvent(event, latest)) {
            latest = event;
          }
        }
      },
    );
    try {
      await Future.wait([
        Future<void>.delayed(const Duration(milliseconds: 1500)),
        complete.future.timeout(const Duration(seconds: 5), onTimeout: () {}),
      ]);
    } finally {
      await client.closeRequests([id]);
    }
    return (event: latest, answers: answers.length, received: received);
  }

  static Future<bool> updatePack(
    EventSigner signer,
    String address, {
    required bool add,
    String? relay,
    CustomEmojiPack? pack,
  }) {
    final pubkey = signer.getPublicKey();
    final previous = _mutations[pubkey] ?? Future<void>.value();
    final result = previous.then((_) async {
      final result = await _readList(pubkey);
      final current = result.event;
      if (!result.received && result.answers < 2) {
        throw const EmojiListUnavailable();
      }
      final tags = [...?current?.tags];
      if (_addresses(tags).contains(address) == add) {
        await _updateCachedLibrary(pubkey, listTags: tags, pack: pack);
        return true;
      }
      if (add) {
        tags.add(['a', address, if (relay != null) relay]);
      } else {
        tags.removeWhere(
            (tag) => tag.length >= 2 && tag.first == 'a' && tag[1] == address);
      }
      final event = await Event.genEvent(
        kind: _emojiListKind,
        signer: signer,
        tags: tags,
        content: current?.content ?? '',
        createdAt: nextEventTimestamp(current),
      );
      if (event == null ||
          !await NostrFunctionsRepository.sendEvent(
            event: event,
            relays: featureWriteRelays(),
            setProgress: false,
            relyOnUnsentEvents: false,
          )) {
        return false;
      }
      _publishedLists[pubkey] = event;
      await _updateCachedLibrary(pubkey, listTags: tags, pack: pack);
      return true;
    });
    final settled =
        result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    _mutations[pubkey] = settled;
    unawaited(settled.whenComplete(() {
      if (_mutations[pubkey] == settled) {
        _mutations.remove(pubkey);
      }
    }));
    return result;
  }

  static String newPackId() {
    const alphabet =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ_abcdefghijklmnopqrstuvwxyz-';
    final random = Random.secure();
    return List.generate(21, (_) => alphabet[random.nextInt(alphabet.length)])
        .join();
  }

  static Future<({CustomEmojiPack pack, String relay})?> publishPack(
    EventSigner signer, {
    required String identifier,
    required String title,
    required List<CustomEmoji> emojis,
    CustomEmojiPack? previous,
  }) async {
    if (title.trim().isEmpty ||
        title.runes.length > 80 ||
        emojis.isEmpty ||
        emojis.length > 200 ||
        emojis.any((emoji) =>
            !CustomEmoji.isValidShortcode(emoji.shortcode) ||
            webUri(emoji.image) == null) ||
        emojis.map((emoji) => emoji.shortcode).toSet().length !=
            emojis.length) {
      throw ArgumentError('Invalid emoji pack');
    }
    final pubkey = signer.getPublicKey();
    final address = '30030:$pubkey:$identifier';
    if (previous != null && previous.address != address) {
      throw ArgumentError('Cannot edit another user’s pack');
    }
    final old = previous == null ? null : await _latestPackForEdit(previous);
    final event = await Event.genEvent(
      signer: signer,
      kind: _emojiPackKind,
      content: old?.content ?? '',
      tags: [
        if (old == null) ...[
          ['d', identifier],
          ['client', 'YakiHonne'],
        ],
        for (final tag in old?.tags ?? const <List<String>>[])
          if (tag.isEmpty || !{'title', 'name', 'emoji'}.contains(tag.first))
            tag,
        ['title', title.trim()],
        for (final emoji in emojis) ['emoji', emoji.shortcode, emoji.image],
      ],
      createdAt: nextEventTimestamp(old),
    );
    if (event == null) {
      return null;
    }
    final relay = await NostrFunctionsRepository.sendEventToRelay(
      event: event,
      relays: featureWriteRelays(),
    );
    if (relay == null) {
      return null;
    }
    final pack = CustomEmojiPack(event);
    _publishedPacks[address] = event;
    await _updateCachedLibrary(pubkey, pack: pack);
    return (pack: pack, relay: relay);
  }

  static Future<Event> _latestPackForEdit(CustomEmojiPack previous) async {
    final result = await loadLatestEvent(
      kind: _emojiPackKind,
      pubkey: previous.event.pubkey,
      identifier: previous.event.dTag,
      relays: featureRelays(_listRelays),
    );
    final latest = result.event;
    return latest != null && isNewerEvent(latest, previous.event)
        ? latest
        : previous.event;
  }

  static Future<bool> deletePack(
      EventSigner signer, CustomEmojiPack pack) async {
    final pubkey = signer.getPublicKey();
    if (pack.event.pubkey != pubkey) {
      return false;
    }
    if (!_isDeleted(pack)) {
      final latest = await _latestPackForEdit(pack);
      final event = await Event.genEvent(
        signer: signer,
        kind: 5,
        content: '',
        tags: [
          ['a', pack.address],
          ['k', '30030'],
        ],
        createdAt: nextEventTimestamp(latest),
      );
      if (event == null ||
          await NostrFunctionsRepository.sendEventToRelay(
                  event: event, relays: featureWriteRelays()) ==
              null) {
        return false;
      }
      _deletedPacks[pack.address] = event;
      await _updateCachedLibrary(pubkey);
    }
    return updatePack(signer, pack.address, add: false);
  }

  static Future<Map<String, int>> following(
      String pubkey, List<String> follows) async {
    if (follows.isEmpty) {
      return {};
    }
    final cacheKey = 'emoji_pack_ranking_$pubkey';
    final raw = prefs.getString(cacheKey);
    if (raw != null) {
      try {
        final cache = jsonDecode(raw) as Map<String, dynamic>;
        final now = DateTime.now().millisecondsSinceEpoch;
        if (cache['follows'] == follows.length &&
            now - (cache['timestamp'] as int) <
                const Duration(days: 1).inMilliseconds) {
          return Map<String, int>.from(cache['ranking'] as Map);
        }
      } catch (_) {}
    }
    final latest = <String, Event>{};
    final authors = follows.toSet();
    final events = await _query([
      for (final batch in _batches(authors.toList(), 300))
        Filter(kinds: [_emojiListKind], authors: batch),
    ], _browseRelays, requireResponse: true);
    for (final event in events) {
      if (event.kind == _emojiListKind &&
          authors.contains(event.pubkey) &&
          isNewerEvent(event, latest[event.pubkey])) {
        latest[event.pubkey] = event;
      }
    }
    final counts = <String, int>{};
    for (final event in latest.values) {
      for (final address in _addresses(event.tags)) {
        counts.update(address, (count) => count + 1, ifAbsent: () => 1);
      }
    }
    final sorted = counts.entries.toList()
      ..sort((a, b) => a.value == b.value
          ? a.key.compareTo(b.key)
          : b.value.compareTo(a.value));
    final ranking = Map<String, int>.fromEntries(sorted);
    if (ranking.isNotEmpty) {
      await prefs.setString(
          cacheKey,
          jsonEncode({
            'timestamp': DateTime.now().millisecondsSinceEpoch,
            'follows': follows.length,
            'ranking': ranking,
          }));
    }
    return ranking;
  }

  static Future<List<CustomEmojiPack>> followingPage(
      List<String> addresses) async {
    final packs = _mergePacks(await _loadPacks(
      addresses,
      relays: _browseRelays,
      requireResponse: true,
    ));
    return [
      for (final address in addresses)
        if (packs[address] case final pack? when _isBrowsable(pack)) pack,
    ];
  }

  static Future<({List<CustomEmojiPack> packs, int? until})> recent(
      {int? until}) async {
    final events = await _query([
      Filter(kinds: [_emojiPackKind], limit: recentPageSize, until: until),
    ], _browseRelays, requireResponse: true);
    final versions = events
        .where((event) =>
            event.kind == _emojiPackKind &&
            (until == null || event.createdAt <= until))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final page = versions.take(recentPageSize).toList();
    return (
      packs: _parsePacks(page).where(_isBrowsable).toList(),
      until: page.length == recentPageSize ? page.last.createdAt - 1 : null,
    );
  }

  static Future<List<CustomEmojiPack>> search(
    String input,
    Iterable<CustomEmojiPack> loaded,
    Map<String, int> ranking,
  ) async {
    final address = packAddress(input);
    if (address != null) {
      final packs = await _loadPacks([address], relays: _browseRelays);
      return packs.where(_isBrowsable).toList();
    }
    final query = input.toLowerCase();
    final addresses = ranking.keys
        .where((address) => address.substring(71).toLowerCase().contains(query))
        .toList();
    final results = await Future.wait([
      _query([
        Filter(kinds: [_emojiPackKind], search: input, limit: 40),
      ], const [
        'wss://nostr.wine'
      ]).then(_parsePacks),
      for (final batch in _batches(addresses, _batchSize))
        _loadPacks(batch, relays: _browseRelays),
    ]);
    return _mergePacks([
      ...loaded.where((pack) => pack.matches(query)),
      ...results.expand((packs) => packs),
    ]).values.where(_isBrowsable).toList()
      ..sort((a, b) {
        final aName = a.title.toLowerCase().contains(query);
        final bName = b.title.toLowerCase().contains(query);
        return aName == bName
            ? (ranking[b.address] ?? 0).compareTo(ranking[a.address] ?? 0)
            : (aName ? -1 : 1);
      });
  }

  static bool _isBrowsable(CustomEmojiPack pack) =>
      pack.emojis.isNotEmpty &&
      !pack.isSensitive &&
      !isUserMuted(pack.event.pubkey);

  static bool _isDeleted(CustomEmojiPack pack) =>
      (_deletedPacks[pack.address]?.createdAt ?? -1) > pack.event.createdAt;

  static Future<List<CustomEmojiPack>> _loadPacks(
    List<String> addresses, {
    required List<String> relays,
    bool requireResponse = false,
  }) async {
    if (addresses.isEmpty) {
      return [];
    }
    final requested = addresses.toSet();
    final filters = <String, List<String>>{};
    for (final address in addresses) {
      (filters[address.substring(6, 70)] ??= []).add(address.substring(71));
    }
    final events = await _query([
      for (final entry in filters.entries)
        Filter(kinds: [_emojiPackKind], authors: [entry.key], d: entry.value),
    ], relays, requireResponse: requireResponse);
    return _parsePacks([
      ...events,
      for (final address in addresses)
        if (_publishedPacks[address] case final event?) event,
    ]).where((pack) => requested.contains(pack.address)).toList();
  }

  static Future<List<Event>> _query(List<Filter> filters, List<String> relays,
      {bool requireResponse = false}) async {
    var answered = false;
    final events = <String, Event>{};
    await NostrFunctionsRepository.queryEvents(
      filters,
      relays,
      source: EventsSource.relays,
      closeRelaysOnFinish: false,
      timeOut: 3,
      connectTimeout: const Duration(seconds: 2),
      eoseCallBack: (_, ok, __, ___) => answered |= ok.status,
      eventCallBack: (event, _) {
        if (!events.containsKey(event.id) && isSignedEvent(event)) {
          events[event.id] = event;
        }
      },
    );
    if (requireResponse && events.isEmpty && !answered) {
      throw StateError('No emoji discovery relay responded');
    }
    return events.values.toList();
  }

  static List<CustomEmojiPack> _parsePacks(Iterable<Event> events) =>
      _mergePacks([
        for (final event in events)
          if (event.kind == _emojiPackKind &&
              (event.dTag?.trim().isNotEmpty ?? false))
            CustomEmojiPack(event),
      ]).values.toList();

  static Map<String, CustomEmojiPack> _mergePacks(
      Iterable<CustomEmojiPack> packs) {
    final newest = <String, CustomEmojiPack>{};
    for (final pack in packs) {
      if (isNewerEvent(pack.event, newest[pack.address]?.event)) {
        newest[pack.address] = pack;
      }
    }
    newest.removeWhere((_, pack) => _isDeleted(pack));
    return newest;
  }

  static Set<String> _addresses(List<List<String>> tags) => {
        for (final tag in tags)
          if (tag.length >= 2 &&
              tag.first == 'a' &&
              tag[1].startsWith('30030:') &&
              packAddress(tag[1]) != null)
            tag[1],
      };

  static Iterable<List<T>> _batches<T>(List<T> items, int size) sync* {
    for (var start = 0; start < items.length; start += size) {
      yield items.sublist(start, min(start + size, items.length));
    }
  }
}

class EmojiListUnavailable implements Exception {
  const EmojiListUnavailable();
}

CustomEmoji? reactionCustomEmoji(Event? event) {
  if (event == null) {
    return null;
  }
  final match = CustomEmoji.pattern.matchAsPrefix(event.content);
  if (match == null || match.end != event.content.length) {
    return null;
  }
  return CustomEmoji.fromTags(event.tags)[match.group(1)];
}
