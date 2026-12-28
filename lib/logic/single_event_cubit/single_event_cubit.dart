// ignore_for_file: use_build_context_synchronously

import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nostr_core_enhanced/core/nostr_core_repository.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../common/mixins/later_function.dart';
import '../../common/notifications/notification_tap.dart';
import '../../models/poll_model.dart';
import '../../models/uncensored_notes_models.dart';
import '../../repositories/http_functions_repository.dart';
import '../../repositories/missing_event_finder.dart';
import '../../repositories/nostr_functions_repository.dart';
import '../../routes/navigator.dart';
import '../../utils/bot_toast_util.dart';
import '../../utils/utils.dart';
import '../../views/dm_view/messages_page.dart';
import '../../views/notifications_view/notifications_page.dart';
import '../../views/settings_view/settings_page.dart';
import '../../views/wallet_cashu_view/widgets/cashu_history.dart';
import '../../views/widgets/event_page.dart';

part 'single_event_state.dart';

class SingleEventCubit extends Cubit<SingleEventState> with LaterFunction {
  SingleEventCubit({MissingEventFinder? finder})
      : _finder = finder ?? _createFinder(),
        super(
          const SingleEventState(
            refresh: false,
            sealedNotes: {},
            pollStats: {},
            events: {},
          ),
        );

  static const _firstSearchTimeout = Duration(seconds: 3);
  static const _repeatedNotificationTap = Duration(seconds: 5);
  static const _notificationSearches = 3;
  static const _notificationRetryDelay = Duration(seconds: 2);
  static const _notificationSearchLimit = Duration(seconds: 20);

  static MissingEventFinder _createFinder() {
    final temporaryRelays = TemporaryRelays(
      mainCore: () => nc,
      createCore: () => NostrCore(db: nc.db, loadRemoteCache: false)
        ..authPolicy = (_) => false,
    );

    return MissingEventFinder(
      loadSaved: (reference) async {
        final events = await nc.db.loadEvents(f: reference.filter);
        return events.where(reference.matches).firstOrNull;
      },
      ask: temporaryRelays.ask,
      authorWriteRelays: (pubkey) async {
        final saved = await nc.db.loadUserRelayList(pubkey);
        final list = saved ??
            await temporaryRelays.use(
              DEFAULT_BOOTSTRAP_RELAYS,
              (core) => core.getSingleUserRelayList(pubkey),
            );
        return list?.writes ?? const [];
      },
      searchRelays: () => nostrRepository.getSearchRelays(),
      userRelays: () => currentUserRelayList.urls,
      excludedRelays: () => communitiesRepository.communityRelays(),
    );
  }

  final MissingEventFinder _finder;
  final Set<String> _firstSearches = {};

  final List<String> _needUpdateIds = [];
  final List<String> _needUpdateDTags = [];
  final List<Event> _pendingEvents = [];
  final List<String> _sealedIds = [];
  final _accessTimes = <String, int>{};

  Timer? searchOnStoppedTyping;

  void pruneCache({int maxEntries = 100}) {
    if (state.events.length <= maxEntries) {
      return;
    }

    // Sort by last access time (most recent first)
    final sortedIds = state.events.keys.toList()
      ..sort((a, b) {
        final timeA = _accessTimes[a] ?? 0;
        final timeB = _accessTimes[b] ?? 0;
        return timeB.compareTo(timeA); // Most recent first
      });

    // Keep only the most recently accessed entries
    final keysToKeep = sortedIds.take(maxEntries).toSet();

    final prunedCache = {for (final key in keysToKeep) key: state.events[key]!};

    // Clean up access times for removed entries
    _accessTimes.removeWhere((key, _) => !keysToKeep.contains(key));

    lg.i(
      '🧹 Pruned cache from ${state.events.length} to $maxEntries entries',
    );

    emit(state.copyWith(events: prunedCache));
  }

  Future<Event?> getEvenById({
    required String id,
    required bool isIdentifier,
    List<int>? kinds,
    List<String>? relays,
    String? author,
  }) async {
    _accessTimes[id] = Helpers.now;

    _finder.remember(
      EventReference(
        id: id,
        isAddress: isIdentifier,
        author: author,
        kind: kinds?.length == 1 ? kinds!.first : null,
        relays: relays,
      ),
    );

    final reference = _finder.reference(id, isAddress: isIdentifier);
    final ev = await nc.db.loadEventById(id, isIdentifier);

    if (ev != null && reference.matches(ev)) {
      return ev;
    }

    if (_finder.isPaused(reference)) {
      return null;
    }

    final newEv = _finder.isSearching(reference)
        ? null
        : await NostrFunctionsRepository.getEventById(
            eventId: id,
            isIdentifier: isIdentifier,
            author: isIdentifier ? reference.author : null,
            kinds: kinds,
          );

    if (newEv != null && reference.matches(newEv)) {
      _onEvent(newEv);
      return newEv;
    }

    return _findMissing(reference);
  }

  void addReferenceHints(List<List<String>> tags) {
    EventReference.fromTags(tags).forEach(_finder.remember);
  }

  Event? getProviderEvent(String id, r,
      {List<String>? relays, String? author, int? kind}) {
    if (state.events[id] != null) {
      return state.events[id]!;
    }

    getEvent(id, r, relays: relays, author: author, kind: kind);

    return null;
  }

  Future<void> loadEventFromCache(String id, bool r) async {
    final ev = await getCachedEvent(id, r);

    if (ev != null) {
      updateEventsList([ev]);
    }
  }

  Future<Event?> getEvent(
    String id,
    bool r, {
    List<String>? relays,
    String? author,
    int? kind,
  }) async {
    final ev = state.events[id];

    if (ev != null) {
      return ev;
    }

    _finder.remember(
      EventReference(
        id: id,
        isAddress: r,
        author: author,
        kind: kind,
        relays: relays,
      ),
    );

    final event = await nc.db.loadEventById(id, r);

    if (event != null &&
        _finder.reference(id, isAddress: r).matches(event)) {
      updateEventsList([event]);
      return event;
    }

    return _queueForBatchSearch(id, r);
  }

  void _addToBatchSearch(String id, bool r) {
    final reference = _finder.reference(id, isAddress: r);

    if (id.isEmpty ||
        _firstSearches.contains(reference.storeKey) ||
        _finder.isSearching(reference) ||
        _finder.isPaused(reference)) {
      return;
    }

    final pending = r ? _needUpdateDTags : _needUpdateIds;

    if (!pending.contains(id)) {
      pending.add(id);
    }
  }

  Future<Event?> _findMissing(EventReference reference) async {
    final event = await _finder.find(reference);

    if (event != null && !isClosed) {
      _onEvent(event);
    }

    return event;
  }

  Event? _queueForBatchSearch(String id, bool r) {
    _addToBatchSearch(id, r);

    later(
      () {
        _laterCallback.call();
      },
      null,
    );

    return null;
  }

  Future<void> searchEvents(Map<String, bool> events) async {
    for (final ev in events.entries) {
      final id = ev.key;
      final r = ev.value;

      final event = await nc.db.loadEventById(id, r);

      if (event != null) {
        continue;
      }

      _addToBatchSearch(id, r);
    }

    later(
      () {
        _laterCallback.call();
      },
      null,
    );
  }

  Future<Event?> getCachedEvent(String id, bool r) async {
    return nc.db.loadEventById(id, r);
  }

  SealedNote? getSealedEventOverHttp(String id) {
    final event = state.sealedNotes[id];

    if (event != null) {
      return event;
    }

    if (!_sealedIds.contains(id)) {
      _sealedIds.add(id);
    }

    later(_laterSealedCallback, null);

    return null;
  }

  void _laterSealedCallback() {
    if (_sealedIds.isNotEmpty) {
      _laterSealedSearch();
    }
  }

  void _laterCallback() {
    if (_needUpdateIds.isNotEmpty || _needUpdateDTags.isNotEmpty) {
      _laterSearch();
    }

    if (_pendingEvents.isNotEmpty) {
      _handlePendingEvents();
    }
  }

  Future<void> _handlePendingEvents() async {
    await nc.db.saveEvents(_pendingEvents);
    updateEventsList(_pendingEvents);

    _pendingEvents.clear();
  }

  void updateEventsList(List<Event> events) {
    final newEvents = Map<String, Event>.from(state.events);

    for (final e in events) {
      if (isReplaceable(e.kind)) {
        newEvents[e.dTag ?? e.id] = e;
      } else {
        newEvents[e.id] = e;
      }

      _accessTimes[e.id] = Helpers.now;
    }

    if (!isClosed) {
      emit(
        state.copyWith(refresh: !state.refresh, events: newEvents),
      );
    }

    if (newEvents.length >= 150) {
      pruneCache();
    }
  }

  NotificationTap? _pendingNotificationTap;
  NotificationTap? _lastNotificationTap;
  DateTime? _lastNotificationTapAt;
  final Set<NotificationTap> _openingNotificationTaps = {};

  void flushPendingPushNotification() {
    final tap = _pendingNotificationTap;
    if (tap != null) {
      _pendingNotificationTap = null;
      handleNotificationTap(tap);
    }
  }

  Future<void> handleNotificationTap(NotificationTap tap) async {
    if (tap.opensNothing) {
      return;
    }

    if (!nostrRepository.isMainCubitReady) {
      _pendingNotificationTap = tap;
      return;
    }

    final now = DateTime.now();
    final lastAt = _lastNotificationTapAt;

    if (_openingNotificationTaps.contains(tap) ||
        (tap == _lastNotificationTap &&
            lastAt != null &&
            now.difference(lastAt) < _repeatedNotificationTap)) {
      return;
    }

    _lastNotificationTap = tap;
    _lastNotificationTapAt = now;

    if (tap.type == NotificationType.privateMessage) {
      _openMessages();
    } else if (tap.type == NotificationType.group) {
      _openNotifications();
    } else if (tap.eventId.isNotEmpty) {
      _openingNotificationTaps.add(tap);
      try {
        await _findAndOpenNotificationEvent(tap.eventId);
      } finally {
        _openingNotificationTaps.remove(tap);
      }
    } else {
      final page = settingsPage(tap.screen);

      if (page != null) {
        YNavigator.pushPage(nostrRepository.currentContext(), (_) => page);
      }
    }
  }

  void _openMessages() {
    final context = nostrRepository.currentContext();

    if (YNavigator.canPop(context)) {
      YNavigator.pushPage(context, (_) => const MessagesPage());
    } else {
      nostrRepository.mainCubit.updateIndex(MainViews.dms);
    }
  }

  void _openNotifications() {
    final context = nostrRepository.currentContext();

    if (YNavigator.canPop(context)) {
      YNavigator.pushPage(context, (_) => const NotificationsPage());
    } else {
      nostrRepository.mainCubit.updateIndex(MainViews.notifications);
    }

    notificationsCubit
      ..setIndex(0)
      ..markRead();
  }

  Future<void> _findAndOpenNotificationEvent(String id) async {
    BotToastUtils.showInformation(
      nostrRepository.currentContext().t.fetchingNotificationEvent,
    );

    final event = await findNotificationEvent(
      _finder.reference(id, isAddress: false),
    );

    if (event == null) {
      BotToastUtils.showInformation(
        nostrRepository.currentContext().t.notificationEventNotFound,
      );
      return;
    }

    await _openNotificationEvent(event);
  }

  Future<void> _openNotificationEvent(Event event) async {
    final page = await notificationPage(event);
    final context = nostrRepository.currentContext();

    if (page != null) {
      YNavigator.pushPage(context, (_) => page);
    } else if (event.kind == EventKind.CASHU_NUTZAP) {
      showAdaptiveModal(
        context,
        dialogHeight: 620,
        backgroundColor: Colors.transparent,
        builder: (_) => const CashuHistory(initialIndex: 2),
      );
    } else {
      BotToastUtils.showInformation(context.t.notificationEventNotFound);
    }
  }

  @visibleForTesting
  Future<Widget?> notificationPage(Event event) async {
    final reference = notificationParent(event);

    if (reference != null) {
      final parent = await findNotificationEvent(reference);
      final page = parent == null ? null : eventPage(parent);

      if (page != null) {
        return page;
      }
    }

    return eventPage(event);
  }

  @visibleForTesting
  static EventReference? notificationParent(Event event) {
    List<EventReference> references(String name) => EventReference.fromTags([
          for (final tag in event.tags)
            if (tag.isNotEmpty && tag.first == name) tag,
        ]);

    switch (event.kind) {
      case EventKind.COMMENT:
      case EventKind.CASHU_NUTZAP:
        return references('a').lastOrNull ?? references('e').lastOrNull;
      case EventKind.REACTION:
      case EventKind.REPOST:
      case EventKind.ZAP:
        return EventReference.fromTags([
          for (final tag in event.tags)
            if (tag.isNotEmpty && (tag.first == 'a' || tag.first == 'e')) tag,
        ]).lastOrNull;
    }

    return null;
  }

  @visibleForTesting
  Future<Event?> findNotificationEvent(EventReference reference) async {
    if (!reference.isAddress) {
      final saved = await nc.db.loadEventById(reference.id, false);

      if (saved != null && reference.matches(saved)) {
        return saved;
      }
    }

    var isStopped = false;

    Future<Event?> searchRepeatedly() async {
      for (var search = 1; search <= _notificationSearches; search++) {
        if (search > 1) {
          await Future<void>.delayed(_notificationRetryDelay);
        }

        if (isStopped) {
          break;
        }

        final event = await _searchNotificationEvent(reference);

        if (event != null) {
          _onEvent(event);
          return event;
        }
      }

      return null;
    }

    return searchRepeatedly().timeout(
      _notificationSearchLimit,
      onTimeout: () {
        isStopped = true;
        return null;
      },
    );
  }

  Future<Event?> _searchNotificationEvent(EventReference reference) async {
    if (nc.activeRelays().isNotEmpty) {
      final event = await NostrFunctionsRepository.getEventById(
        isIdentifier: reference.isAddress,
        eventId: reference.id,
        author: reference.isAddress ? reference.author : null,
        kinds: reference.kind == null ? null : [reference.kind!],
      );

      if (event != null && reference.matches(event)) {
        return event;
      }
    }

    return _finder.find(reference, ignorePause: true);
  }

  Future<void> _laterSearch() async {
    if (_needUpdateIds.isEmpty && _needUpdateDTags.isEmpty) {
      return;
    }

    final references = [
      for (final id in _needUpdateIds) _finder.reference(id, isAddress: false),
      for (final id in _needUpdateDTags) _finder.reference(id, isAddress: true),
    ];
    final ids = List<String>.from(_needUpdateIds);
    final dTags = List<String>.from(_needUpdateDTags);
    final storeKeys = references.map((e) => e.storeKey).toSet();
    final found = <String>{};
    final done = Completer<void>();

    _needUpdateIds.clear();
    _needUpdateDTags.clear();
    _firstSearches.addAll(storeKeys);

    NostrFunctionsRepository.getEvents(ids: ids, dTags: dTags).listen(
      (event) {
        final matching = references.where((e) => e.matches(event));

        if (matching.isNotEmpty) {
          found.addAll(matching.map((e) => e.storeKey));
          _onEvent(event);
        }
      },
      onDone: done.complete,
    );

    await done.future.timeout(_firstSearchTimeout, onTimeout: () {});

    for (final reference in references) {
      if (!found.contains(reference.storeKey) && !isClosed) {
        unawaited(
          _findMissing(
            _finder.reference(reference.id, isAddress: reference.isAddress),
          ),
        );
      }
    }

    _firstSearches.removeAll(storeKeys);
  }

  Future<void> _laterSealedSearch() async {
    if (_sealedIds.isEmpty) {
      return;
    }

    final currentSealedNotes = Map<String, SealedNote>.from(state.sealedNotes);
    final currentSealedIds = List<String>.from(_sealedIds);

    final fetchedSealedNotes =
        await HttpFunctionsRepository.getSealedNotesByIds(
      flashNewsIds: currentSealedIds,
    );

    if (fetchedSealedNotes.isNotEmpty) {
      currentSealedNotes.addAll(fetchedSealedNotes);
      if (!isClosed) {
        emit(
          state.copyWith(
            sealedNotes: currentSealedNotes,
          ),
        );
      }
    }

    _sealedIds.clear();
  }

  Future<void> zapPollSearch(String id, Function() onFinished) async {
    if (id.isEmpty) {
      return;
    }

    final cancel = BotToastUtils.showLoading();

    final currentZapPolls = Map<String, List<PollStat>>.from(state.pollStats);
    final zaps = <String, Event>{};

    NostrFunctionsRepository.getEvents(
      eTags: [id],
      kinds: [EventKind.ZAP],
    ).listen(
      (event) {
        zaps[event.id] = event;
      },
      onDone: () async {
        await Future.delayed(const Duration(seconds: 1));
        final List<PollStat> pollStats = [];

        if (zaps.isNotEmpty) {
          for (final zap in zaps.values.toList()) {
            final stats = getZapByPollStats(zap);

            final createdAt =
                DateTime.fromMillisecondsSinceEpoch(zap.createdAt * 1000);

            pollStats.add(
              PollStat(
                pubkey: stats['pubkey'] ?? '',
                zapAmount: stats['amount'] ?? 0,
                createdAt: createdAt,
                index: stats['index'] ?? -1,
              ),
            );
          }

          currentZapPolls[id] = pollStats;
          if (!isClosed) {
            emit(
              state.copyWith(
                pollStats: currentZapPolls,
              ),
            );
          }
        } else {
          currentZapPolls[id] = [];
          if (!isClosed) {
            emit(
              state.copyWith(
                pollStats: currentZapPolls,
              ),
            );
          }
        }

        onFinished.call();
        cancel.call();
      },
    );
  }

  void _onEvent(Event event) {
    _pendingEvents.add(event);

    later(_laterCallback, null);
  }

  @override
  Future<void> close() {
    disposeLater();
    return super.close();
  }
}
