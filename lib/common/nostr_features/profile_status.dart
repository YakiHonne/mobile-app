import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../repositories/nostr_functions_repository.dart';
import 'custom_emojis.dart';
import 'event_queries.dart';

const _statusKind = 30315;

DateTime? profileStatusExpiry(Event? event) {
  final timestamp =
      event == null ? null : int.tryParse(eventTag(event, 'expiration') ?? '');
  return timestamp == null || timestamp.abs() > 8640000000000
      ? null
      : DateTime.fromMillisecondsSinceEpoch(timestamp * 1000);
}

bool isProfileStatusVisible(Event? event, DateTime now) {
  if (event == null || event.content.trim().isEmpty) {
    return false;
  }
  final expiration = profileStatusExpiry(event);
  return expiration == null || expiration.isAfter(now);
}

final profileStatuses = ProfileStatusRepository();

class ProfileStatusRepository {
  final _statuses = <String, ValueNotifier<Event?>>{};
  final _pending = <String>{};
  final _requested = <String, DateTime>{};
  Timer? _batch;

  ValueListenable<Event?> watch(String pubkey) =>
      _statuses.putIfAbsent(pubkey, () => ValueNotifier(null));

  void load(String pubkey) {
    if (pubkey.isEmpty) {
      return;
    }
    final now = DateTime.now();
    final lastRequest = _requested[pubkey];
    if (lastRequest != null &&
        now.difference(lastRequest) < const Duration(minutes: 2)) {
      return;
    }
    _requested[pubkey] = now;
    _pending.add(pubkey);
    _batch ??= Timer(const Duration(milliseconds: 150), _flush);
  }

  Future<void> _flush() async {
    _batch = null;
    final authors = _pending.toList();
    _pending.clear();
    try {
      await NostrFunctionsRepository.queryEvents(
        [
          for (var offset = 0; offset < authors.length; offset += 100)
            Filter(
              kinds: [_statusKind],
              authors: authors.skip(offset).take(100).toList(),
              d: const ['general'],
            ),
        ],
        featureRelays(),
        source: EventsSource.relays,
        eventCallBack: (event, _) {
          if (authors.contains(event.pubkey) && isSignedEvent(event)) {
            _accept(event);
          }
        },
      );
    } catch (_) {
      authors.forEach(_requested.remove);
    }
  }

  void _accept(Event event) {
    if (event.kind != _statusKind || event.dTag != 'general') {
      return;
    }
    final status =
        _statuses.putIfAbsent(event.pubkey, () => ValueNotifier(null));
    if (isNewerEvent(event, status.value)) {
      status.value = event;
    }
  }

  Future<bool> publish({
    required EventSigner signer,
    required String message,
    Uri? link,
    DateTime? expires,
    Iterable<CustomEmoji> emojis = const [],
  }) async {
    final pubkey = signer.getPublicKey();
    final latest = await loadLatestEvent(
      kind: _statusKind,
      pubkey: pubkey,
      identifier: 'general',
    );
    final cached = watch(pubkey).value;
    final remote = latest.event;
    final previous =
        remote != null && isNewerEvent(remote, cached) ? remote : cached;
    final event = await Event.genEvent(
      kind: _statusKind,
      content: message,
      signer: signer,
      createdAt: nextEventTimestamp(previous),
      tags: [
        ['d', 'general'],
        if (message.isNotEmpty) ...[
          if (link != null) ['r', link.toString()],
          if (expires != null)
            ['expiration', (expires.millisecondsSinceEpoch ~/ 1000).toString()],
          ...CustomEmoji.usedTags(message, emojis),
        ],
      ],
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
    _accept(event);
    return true;
  }
}
