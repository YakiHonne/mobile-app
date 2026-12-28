import 'dart:async';
import 'dart:collection';

import 'package:nostr_core_enhanced/core/nostr_core_repository.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

final _hexKey = RegExp(r'^[0-9a-f]{64}$');

class EventReference {
  EventReference({
    required this.id,
    required this.isAddress,
    String? author,
    this.kind,
    Iterable<String>? relays,
  })  : author = _validAuthor(author),
        relays = {...?relays};

  final String id;
  final bool isAddress;
  final String? author;
  final int? kind;
  final Set<String> relays;

  static String? _validAuthor(String? author) {
    final key = author?.toLowerCase();
    return key != null && _hexKey.hasMatch(key) ? key : null;
  }

  static List<EventReference> fromTags(List<List<String>> tags) {
    final references = <EventReference>[];

    for (final tag in tags) {
      if (tag.length < 2 || !const ['e', 'q', 'a'].contains(tag.first)) {
        continue;
      }

      final relays = [if (tag.length > 2 && tag[2].isNotEmpty) tag[2]];
      final value = tag[1];

      if (_hexKey.hasMatch(value)) {
        references.add(
          EventReference(
            id: value,
            isAddress: false,
            author: tag.skip(3).where(_hexKey.hasMatch).firstOrNull,
            relays: relays,
          ),
        );
        continue;
      }

      final address = fromAddress(value, relays: relays);
      if (address != null) {
        references.add(address);
      }
    }

    return references;
  }

  static List<String> relayHints(List<List<String>> tags) => [
        for (final tag in tags)
          if (tag.length > 2 &&
              (tag.first == 'e' || tag.first == 'q') &&
              tag[2].isNotEmpty)
            tag[2],
      ];

  static EventReference? fromAddress(
    String address, {
    Iterable<String>? relays,
  }) {
    final parts = address.split(':');
    final kind = int.tryParse(parts.first);

    if (parts.length < 3 || kind == null) {
      return null;
    }

    return EventReference(
      id: parts.skip(2).join(':'),
      isAddress: true,
      author: parts[1],
      kind: kind,
      relays: relays,
    );
  }

  String get storeKey => isAddress ? 'a:$id' : 'e:$id';

  String get searchKey => isAddress ? 'a:$author:$id' : 'e:$id';

  bool get canBeSearched =>
      id.isNotEmpty && (isAddress ? author != null : _hexKey.hasMatch(id));

  Filter get filter => isAddress
      ? Filter(
          authors: author != null ? [author!] : null,
          kinds: kind != null ? [kind!] : null,
          d: [id],
        )
      : Filter(ids: [id]);

  bool matches(Event event) => isAddress
      ? event.dTag == id &&
          (author == null || event.pubkey == author) &&
          (kind == null || event.kind == kind)
      : event.id == id;

  EventReference merge(EventReference other) {
    if (isAddress &&
        author != null &&
        other.author != null &&
        author != other.author) {
      return other;
    }

    return EventReference(
      id: id,
      isAddress: isAddress,
      author: author ?? other.author,
      kind: kind ?? other.kind,
      relays: {...relays, ...other.relays},
    );
  }
}

typedef RelayAnswer = ({bool isReached, Event? event});

class MissingEventFinder {
  MissingEventFinder({
    required this.loadSaved,
    required this.ask,
    required this.authorWriteRelays,
    required this.searchRelays,
    required this.userRelays,
    required this.excludedRelays,
    this.now = DateTime.now,
    this.maxConcurrent = 4,
  });

  static const maxRelays = 12;
  static const pause = Duration(minutes: 10);
  static const _maxReferences = 1000;

  final Future<Event?> Function(EventReference reference) loadSaved;
  final Future<RelayAnswer> Function(
    EventReference reference,
    List<String> relays,
  ) ask;
  final Future<Iterable<String>> Function(String pubkey) authorWriteRelays;
  final Iterable<String> Function() searchRelays;
  final Iterable<String> Function() userRelays;
  final Future<Iterable<String>> Function() excludedRelays;
  final DateTime Function() now;
  final int maxConcurrent;

  final _references = <String, EventReference>{};
  final _missedAt = <String, DateTime>{};
  final _running = <String, Future<Event?>>{};
  final _waiting = Queue<Completer<void>>();
  int _active = 0;

  void remember(EventReference reference) {
    if (reference.id.isEmpty) {
      return;
    }

    final known = _references.remove(reference.storeKey);
    _references[reference.storeKey] = known?.merge(reference) ?? reference;

    if (_references.length > _maxReferences) {
      _references.remove(_references.keys.first);
    }
  }

  EventReference reference(String id, {required bool isAddress}) {
    final empty = EventReference(id: id, isAddress: isAddress);
    return _references[empty.storeKey] ?? empty;
  }

  bool isSearching(EventReference reference) =>
      _running.containsKey(reference.searchKey);

  bool isPaused(EventReference reference) {
    final missedAt = _missedAt[reference.searchKey];
    return missedAt != null && now().difference(missedAt) < pause;
  }

  Future<Event?> find(EventReference reference, {bool ignorePause = false}) {
    if (!reference.canBeSearched || (!ignorePause && isPaused(reference))) {
      return Future.value();
    }

    remember(reference);

    return _running[reference.searchKey] ??= _run(reference);
  }

  Future<Event?> _run(EventReference reference) async {
    if (_active >= maxConcurrent) {
      final turn = Completer<void>();
      _waiting.add(turn);
      await turn.future;
    } else {
      _active++;
      await Future<void>.value();
    }

    try {
      return await _search(reference);
    } catch (_) {
      return null;
    } finally {
      _running.remove(reference.searchKey);

      if (_waiting.isEmpty) {
        _active--;
      } else {
        _waiting.removeFirst().complete();
      }
    }
  }

  Future<Event?> _search(EventReference requested) async {
    final stored = _references[requested.storeKey];
    final reference =
        stored?.searchKey == requested.searchKey ? stored! : requested;

    final saved = await loadSaved(reference);
    if (saved != null && reference.matches(saved)) {
      return saved;
    }

    final excluded = {
      for (final relay in await excludedRelays()) _comparable(relay),
    };
    final asked = <String>{};
    bool isReached = false;

    final sources = <FutureOr<Iterable<String>> Function()>[
      () => reference.relays,
      if (reference.author case final author?) () => authorWriteRelays(author),
      searchRelays,
      userRelays,
    ];

    for (final source in sources) {
      if (asked.length >= maxRelays) {
        break;
      }

      final relays = <String>[];

      for (final url in await _relaysOf(source)) {
        final relay = Relay.clean(url);

        if (relay != null &&
            asked.length < maxRelays &&
            !excluded.contains(_comparable(relay)) &&
            asked.add(_comparable(relay))) {
          relays.add(relay);
        }
      }

      if (relays.isEmpty) {
        continue;
      }

      final answer = await ask(reference, relays);
      isReached = isReached || answer.isReached;

      final event = answer.event;
      if (event != null && reference.matches(event)) {
        return event;
      }
    }

    if (isReached) {
      _missedAt.removeWhere((_, at) => now().difference(at) >= pause);
      _missedAt[reference.searchKey] = now();
    }

    return null;
  }

  Future<Iterable<String>> _relaysOf(
    FutureOr<Iterable<String>> Function() source,
  ) async {
    try {
      return await source();
    } catch (_) {
      return const [];
    }
  }

  static String _comparable(String relay) =>
      (Relay.clean(relay) ?? relay).toLowerCase();
}

class TemporaryRelays {
  TemporaryRelays({
    required this.mainCore,
    required this.createCore,
    this.connectTimeout = const Duration(seconds: 3),
    this.answerTimeout = const Duration(seconds: 3),
  });

  final NostrCore Function() mainCore;
  final NostrCore Function() createCore;
  final Duration connectTimeout;
  final Duration answerTimeout;

  final _users = <String, int>{};
  final _connections = <String, Future<void>>{};
  NostrCore? _core;

  Future<RelayAnswer> ask(
    EventReference reference,
    List<String> relays,
  ) async {
    final found = Completer<void>();
    bool isReached = false;
    Event? event;

    void onEvent(Event candidate) {
      if (!reference.matches(candidate)) {
        return;
      }

      if (event == null || event!.createdAt < candidate.createdAt) {
        event = candidate;
      }

      if (!reference.isAddress && !found.isCompleted) {
        found.complete();
      }
    }

    Future<void> askRelay(String relay) => use([relay], (core) async {
          if (found.isCompleted || !core.activeRelays().contains(relay)) {
            return;
          }

          isReached = true;
          final answered = Completer<void>();
          final requestId = core.addSubscriptions(
            {
              relay: [reference.filter],
            },
            eventCallBack: (event, _) => onEvent(event),
            eoseCallBack: (_, __, ___, ____) {
              if (!answered.isCompleted) {
                answered.complete();
              }
            },
          );

          await Future.any([answered.future, found.future])
              .timeout(answerTimeout, onTimeout: () {});
          await core.closeRequests([requestId]);
        });

    await Future.any([
      Future.wait(relays.map(askRelay)),
      found.future,
    ]);

    return (isReached: isReached, event: event);
  }

  Future<T> use<T>(
    List<String> relays,
    Future<T> Function(NostrCore core) action,
  ) async {
    final main = mainCore();

    if (main.getNonConnectedRelays(relays).isEmpty) {
      return action(main);
    }

    final core = _core ??= createCore();

    for (final relay in relays) {
      _users[relay] = (_users[relay] ?? 0) + 1;
    }

    try {
      await Future.wait(relays.map((relay) => _connect(core, relay)));
      return await action(core);
    } finally {
      _release(core, relays);
    }
  }

  Future<void> _connect(NostrCore core, String relay) =>
      _connections[relay] ??= core
          .connect(relay, connectTimeout: connectTimeout)
          .timeout(
            connectTimeout + const Duration(seconds: 1),
            onTimeout: () {},
          );

  void _release(NostrCore core, List<String> relays) {
    final unused = <String>[];

    for (final relay in relays) {
      final users = _users[relay]! - 1;

      if (users > 0) {
        _users[relay] = users;
      } else {
        _users.remove(relay);
        _connections.remove(relay);
        unused.add(relay);
      }
    }

    unawaited(core.closeConnect(unused).catchError((_) => null));

    if (_users.isEmpty) {
      _core = null;
      unawaited(core.dispose().catchError((_) {}));
    }
  }
}
