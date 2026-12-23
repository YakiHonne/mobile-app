import 'dart:math' as math;

import 'package:nostr_core_enhanced/models/relay_info.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../models/app_models/diverse_functions.dart';
import '../utils/utils.dart';
import 'nostr_functions_repository.dart';
import 'subscriber_communities_repository.dart';

const premiumSource = 'premium';

typedef PremiumMediaPage = ({List<Event> events, int? cursor, bool isLast});

typedef PremiumMediaFetch = Future<List<Event>> Function({
  required List<String> creators,
  required List<String> relays,
  required int limit,
  int? until,
});

final premiumMedia = PremiumMedia();

class PremiumMedia {
  PremiumMedia({
    Future<RelayInfo?> Function(String relay)? infoOf,
    Future<List<String>> Function(String pubkey)? writeRelaysOf,
    Future<bool> Function()? hasPlans,
    PremiumMediaFetch? fetch,
    Future<bool> Function(Event event, List<String> relays)? send,
    this.retryDelay = const Duration(seconds: 1),
  })  : _infoOf = infoOf ?? RelayInfo.get,
        _writeRelaysOf = writeRelaysOf ??
            ((pubkey) => getOutboxRelays(pubkey, showMessage: false)),
        _hasPlans = hasPlans ?? _hasOwnPlans,
        _fetch = fetch ?? _fetchFromRelays,
        _send = send ?? _sendToRelays;

  static const List<int> kinds = [
    EventKind.PICTURE,
    EventKind.VIDEO_HORIZONTAL,
    EventKind.VIDEO_VERTICAL,
  ];

  static const List<List<String>> tags = [
    ['-'],
    ['nip63'],
  ];

  static const int pageSize = 30;
  static const int _maxPages = 3;

  final Future<RelayInfo?> Function(String relay) _infoOf;
  final Future<List<String>> Function(String pubkey) _writeRelaysOf;
  final Future<bool> Function() _hasPlans;
  final PremiumMediaFetch _fetch;
  final Future<bool> Function(Event event, List<String> relays) _send;
  final Duration retryDelay;
  final Map<String, bool> _isPremiumRelay = {};

  Future<bool?> _supportsPremium(String relay) async {
    final known = _isPremiumRelay[relay];
    if (known != null) {
      return known;
    }
    final info = await _infoOf(relay);
    return info == null
        ? null
        : _isPremiumRelay[relay] = info.supportsPremium;
  }

  Future<List<String>> _relaysOf(
    String pubkey, {
    required bool includesUnknown,
  }) async {
    final relays = {
      for (final relay in await _writeRelaysOf(pubkey))
        if (Relay.clean(relay) case final clean?) clean,
    }.toList();
    final supported = await Future.wait(relays.map(_supportsPremium));
    return [
      for (final (index, relay) in relays.indexed)
        if (supported[index] ?? includesUnknown) relay,
    ];
  }

  Future<List<String>> publishRelays() async {
    final me = currentSigner?.getPublicKey();
    if (me == null || !currentSigner!.canSign()) {
      return const [];
    }
    final relays = await _relaysOf(me, includesUnknown: false);
    return relays.isNotEmpty && await _hasPlans() ? relays : const [];
  }

  Future<bool> publish(Event event, List<String> relays) async {
    final isPremium = tags.every(
      (tag) => event.tags.any((t) => t.isNotEmpty && t.first == tag.first),
    );
    if (relays.isEmpty || !isPremium) {
      return false;
    }
    if (await _send(event, relays)) {
      return true;
    }
    await Future<void>.delayed(retryDelay);
    return _send(event, relays);
  }

  Future<PremiumMediaPage> load(List<String> creators, {int? until}) async {
    if (creators.isEmpty) {
      return (events: const <Event>[], cursor: until, isLast: true);
    }
    final relays = {
      for (final list in await Future.wait(
        creators.map((c) => _relaysOf(c, includesUnknown: true)),
      ))
        ...list,
    }.toList();
    if (relays.isEmpty) {
      return (events: const <Event>[], cursor: until, isLast: true);
    }

    final allowed = creators.toSet();
    var cursor = until;
    for (var page = 0; page < _maxPages; page++) {
      final fetched = await _fetch(
        creators: creators,
        relays: relays,
        limit: pageSize,
        until: cursor,
      );
      if (fetched.isEmpty) {
        return (events: const <Event>[], cursor: cursor, isLast: true);
      }
      cursor = fetched.map((e) => e.createdAt).reduce(math.min) - 1;
      final premium = fetched
          .where(
            (e) =>
                kinds.contains(e.kind) &&
                allowed.contains(e.pubkey) &&
                getPremiumStatus(e),
          )
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      if (premium.isNotEmpty) {
        return (events: premium, cursor: cursor, isLast: false);
      }
    }
    return (events: const <Event>[], cursor: cursor, isLast: false);
  }

  static Future<bool> _hasOwnPlans() async =>
      (await subscriberCommunities.ownPlans()).status == OwnPlansStatus.loaded;

  static Future<List<Event>> _fetchFromRelays({
    required List<String> creators,
    required List<String> relays,
    required int limit,
    int? until,
  }) =>
      NostrFunctionsRepository.getEventsAsync(
        kinds: kinds,
        pubkeys: creators,
        relays: relays,
        limit: limit,
        until: until,
        source: EventsSource.all,
        timeout: 2,
      );

  static Future<bool> _sendToRelays(Event event, List<String> relays) =>
      NostrFunctionsRepository.sendEvent(
        event: event,
        setProgress: false,
        relays: relays,
        relyOnUnsentEvents: false,
      );
}
