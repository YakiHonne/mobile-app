import 'dart:async';
import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nostr_core_enhanced/models/app_shared_settings.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/nostr_core.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../models/app_models/diverse_functions.dart';
import '../../models/flash_news_model.dart';
import '../../models/packs_model.dart';
import '../../models/paid_note.dart';
import '../../models/relays_feed.dart';
import '../../repositories/nostr_functions_repository.dart';
import '../../utils/utils.dart';
import '../feed_extra_refresh_controller.dart';
import 'paid_notes_ad_cache.dart';

part 'leading_state.dart';

// =============================================================================
// LEADING CUBIT: State management for the Leading Feed and related features
// =============================================================================
class LeadingCubit extends Cubit<LeadingState> {
  // =============================================================================
  // INITIALIZATION
  // =============================================================================
  LeadingCubit()
      : super(
          LeadingState(
            content: const <Event>[],
            extraContent: const [],
            onContentLoading: true,
            onAddingData: UpdatingState.success,
            media: const <BaseEventModel>[],
            onMediaLoading: true,
            commonFeedTypes: nostrRepository.getLeadingFeedTypes(),
            showSuggestions: nostrRepository.getLeadingShowSuggestions(),
            refresh: false,
            showFollowingListMessage: false,
            selectedSource:
                appSettingsManagerCubit.getNotesSelectedSource().key,
          ),
        ) {
    _initializeStreams();
  }

  static const _initialFeedLimit = 25;
  static const _loadMoreLimit = 50;

  // =============================================================================
  // PROPERTIES
  // =============================================================================
  late StreamSubscription feedStream;
  late StreamSubscription mutesStream;
  late StreamSubscription noteDeletionStream;
  bool delayLeading = true;
  bool _isFeedActive = false;
  bool _isAppResumed = true;
  bool _isRestoringSnapshot = false;
  bool _hasInitialized = false;
  bool _pendingCustomizationRefresh = false;
  Future<void>? _initialization;
  Future<void> _feedSnapshotPersistence = Future<void>.value();
  final extraIds = <String>{};
  int _extraRefreshGeneration = 0;
  int? score;
  late final FeedExtraRefreshController _extraRefreshController =
      FeedExtraRefreshController(onRefresh: _fetchExtraContent);

  final _adCache = PaidNotesAdCache();
  bool _paidNoteAdsRequested = false;
  DateTime? _paidNoteAdsRetryAt;
  int? _paidFeedUntil;
  static const int _adFreshnessMs = 24 * 60 * 60 * 1000;
  static const _adRetryDelay = Duration(minutes: 10);
  static const _minAds = 10;
  static const _maxAds = 20;
  static const _paidPageSize = 100;

  // =============================================================================
  // STREAMS & LISTENERS
  // =============================================================================
  void _initializeStreams() {
    // Listen for app customization changes
    feedStream = nostrRepository.appCustomizationStream.listen(
      (appCustom) async {
        final shouldRefresh = _canRefreshForCustomization;
        if (!isClosed) {
          emit(
            state.copyWith(
              commonFeedTypes: nostrRepository.getLeadingFeedTypes(),
              showSuggestions: nostrRepository.getLeadingShowSuggestions(),
              refresh: shouldRefresh ? !state.refresh : state.refresh,
              onContentLoading: shouldRefresh ? true : null,
            ),
          );
        }

        if (!shouldRefresh) {
          _pendingCustomizationRefresh = true;
          return;
        }

        await Future.delayed(const Duration(seconds: 1));

        if (!_canRefreshForCustomization) {
          _pendingCustomizationRefresh = true;
          return;
        }

        _refreshAfterCustomization();
      },
    );

    // Listen for mutes changes
    mutesStream = nostrRepository.mutesStream.listen(
      (mm) {
        final newContent = List<Event>.from(state.content)
          ..removeWhere(
            (e) => isUserMuted(e.pubkey) || isThreadMutedByEvent(e),
          );

        if (!isClosed) {
          emit(
            state.copyWith(
              content: newContent,
              refresh: true,
            ),
          );
        }
      },
    );

    noteDeletionStream = nostrRepository.deletedNotesStream.listen(
      (ids) {
        lg.i(ids);
        if (!isClosed) {
          final newContent = List<Event>.from(state.content)
            ..removeWhere((e) => ids.contains(e.id));

          emit(
            state.copyWith(
              content: newContent,
              refresh: !state.refresh,
            ),
          );
        }
      },
    );
  }

  // =============================================================================
  // PUBLIC METHODS
  // =============================================================================
  /// Initialize the view with data and suggestions
  Future<void> ensureInitialized({bool restoreSnapshot = false}) =>
      _initialization ??= _initialize(restoreSnapshot: restoreSnapshot);

  Future<void> _initialize({required bool restoreSnapshot}) async {
    final restored = restoreSnapshot && await _restoreCachedFeed();

    if (!restored && delayLeading) {
      await Future.delayed(const Duration(seconds: 1));
    }
    delayLeading = false;

    fetchMedia();

    if (!restored) {
      await buildLeadingFeed(isAdding: false);
    }
    _hasInitialized = true;
    _pendingCustomizationRefresh = false;
  }

  bool get _canRefreshForCustomization =>
      _hasInitialized && _isFeedActive && _isAppResumed && !isClosed;

  void _refreshAfterPendingCustomization() {
    if (!_pendingCustomizationRefresh || !_canRefreshForCustomization) {
      return;
    }

    _refreshAfterCustomization();
  }

  void _refreshAfterCustomization() {
    _pendingCustomizationRefresh = false;
    emit(
      state.copyWith(
        onContentLoading: true,
        refresh: !state.refresh,
      ),
    );
    unawaited(buildLeadingFeed(isAdding: false));
  }

  void setFeedActive(bool active) {
    _isFeedActive = active;
    if (!active) {
      _extraRefreshGeneration++;
    } else {
      _refreshAfterPendingCustomization();
    }
    _extraRefreshController.setFeedActive(active);
  }

  void setAppResumed(bool resumed) {
    _isAppResumed = resumed;
    if (!resumed) {
      _extraRefreshGeneration++;
    } else {
      _refreshAfterPendingCustomization();
    }
    _extraRefreshController.setAppResumed(resumed);
  }

  Future<void> ensurePaidNoteAdsLoaded() async {
    final isDue = _paidNoteAdsRetryAt?.isBefore(DateTime.now()) ?? false;
    if ((_paidNoteAdsRequested && !isDue) || subscriptionCubit.isPremium) {
      return;
    }

    _paidNoteAdsRequested = true;
    _paidNoteAdsRetryAt = null;
    try {
      await fetchPaidNoteAds();
    } catch (_) {
      _paidNoteAdsRequested = false;
    }
  }

  Future<void> fetchPaidNoteAds() async {
    if (subscriptionCubit.isPremium) {
      return;
    }

    final lastFetchedAt =
        await localDatabaseRepository.getPaidNoteAdsLastFetchedAt();
    final isFresh =
        DateTime.now().millisecondsSinceEpoch - lastFetchedAt < _adFreshnessMs;
    if (isFresh && _adCache.rotation.isNotEmpty) {
      _emitAdGate();
      return;
    }

    final seenCounts = await localDatabaseRepository.getPaidNoteAdsSeenCounts();

    try {
      final ads = <Event>[];
      int? until;
      while (ads.length < _minAds) {
        final page = await paidNotesCubit.confirmedPage(
          until: until,
          fetch: (until) => NostrFunctionsRepository.getEventsAsync(
            lTags: [FN_SEARCH_VALUE],
            kinds: [EventKind.TEXT_NOTE],
            limit: _paidPageSize,
            until: until,
          ),
        );
        ads.addAll(page.events);
        if (page.events.isEmpty || page.until == until) {
          break;
        }
        until = page.until;
      }

      if (ads.isNotEmpty) {
        await localDatabaseRepository.setPaidNoteAdsLastFetchedAt(
          DateTime.now().millisecondsSinceEpoch,
        );
      } else {
        _paidNoteAdsRetryAt = DateTime.now().add(_adRetryDelay);
      }
      ads.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      _adCache.setPool(ads.take(_maxAds).toList(), seenCounts);
      _emitAdGate();
    } catch (_) {
      _paidNoteAdsRequested = false;
    }
  }

  void _emitAdGate() {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        paidNoteAds: _adCache.hasServableAds ? _adCache.pool : const [],
      ),
    );
  }

  /// Pull-to-refresh / source change: keep the pool, just release the slot
  /// assignments so the feed continues pulling the next queued ads. Only
  /// refetch once the rotation can no longer serve anything (all ads capped).
  void _onFeedRefresh() {
    if (subscriptionCubit.isPremium) {
      return;
    }
    _adCache.clearAssignments();
    if (_adCache.pool.isNotEmpty && !_adCache.hasServableAds) {
      fetchPaidNoteAds();
      return;
    }
    _emitAdGate();
  }

  /// Ad to render at feed slot [index], or null if none left this pass.
  Event? paidNoteAdForIndex(int index) {
    if (subscriptionCubit.isPremium) {
      return null;
    }
    return _adCache.forIndex(
      index,
      onConsumed: () => localDatabaseRepository.setPaidNoteAdsSeenCounts(
        counts: _adCache.seenCounts,
      ),
    );
  }

  void onRemoveMutedContent(String pubkey) {
    if (!isClosed) {
      final newContent = List<Event>.from(state.content)
        ..removeWhere((e) {
          if (e.kind == EventKind.REPOST) {
            try {
              final repost = Event.fromJson(jsonDecode(e.content));

              return repost.pubkey == pubkey;
            } catch (_) {
              return false;
            }
          } else {
            return e.pubkey == pubkey;
          }
        });

      emit(
        state.copyWith(
          content: newContent,
          refresh: !state.refresh,
        ),
      );
    }
  }

  /// Clear the current data and reset state for the given source
  /// Clear all content and reset state for a given source
  void clearData(AppContentSource source) {
    _extraRefreshGeneration++;
    extraIds.clear();
    _extraRefreshController.setHasContent(false);
    if (!isClosed) {
      emit(
        state.copyWith(
          content: [],
          onAddingData: UpdatingState.success,
          onContentLoading: true,
          selectedSource: source,
          showFollowingListMessage: false,
          extraContent: [],
        ),
      );
    }
  }

  /// Fetch media content for the leading view
  /// Fetch media content for the leading view
  Future<void> fetchMedia() async {
    final content = await NostrFunctionsRepository.buildExploreFeedFromGeneric(
      exploreType: ExploreType.articles,
      limit: 5,
    );

    if (!isClosed) {
      emit(
        state.copyWith(
          media: content,
          onMediaLoading: false,
        ),
      );
    }
  }

  /// Manage extra content
  void getExtra() {
    _extraRefreshController.setHasContent(state.content.isNotEmpty);
    if (state.content.isNotEmpty && _isFeedActive && _isAppResumed) {
      unawaited(_fetchExtraContent());
    }
  }

  Future<bool> _restoreCachedFeed() async {
    final owner = currentSigner?.getPublicKey() ?? '';
    final savedIds = localDatabaseRepository.getMainViewFeedSnapshot(
      owner,
      'leading',
    );
    if (savedIds.isEmpty) {
      return false;
    }

    try {
      final cachedEvents = await NostrFunctionsRepository.getCachedEventsByIds(
        savedIds,
      );
      if (cachedEvents.isEmpty || isClosed) {
        return false;
      }

      final eventsById = {for (final event in cachedEvents) event.id: event};
      final orderedEvents =
          savedIds.map((id) => eventsById[id]).whereType<Event>().toList();
      final content = applyNotesFilter(orderedEvents, removeMuted: true);
      if (appSettingsManagerCubit.state.selectedNotesSource.value ==
          SOURCE_PAID) {
        content.removeWhere(
          (event) => !paidNotesCubit.isPaid(paidClaimOf(event)),
        );
      }
      if (content.isEmpty) {
        return false;
      }

      _isRestoringSnapshot = true;
      emit(
        state.copyWith(
          content: content,
          onContentLoading: false,
          onAddingData: UpdatingState.success,
        ),
      );
      _isRestoringSnapshot = false;

      getExtra();
      return true;
    } catch (error) {
      _isRestoringSnapshot = false;
      lg.i('Unable to restore the cached leading feed: $error');
      return false;
    }
  }

  @override
  void onChange(Change<LeadingState> change) {
    super.onChange(change);
    if (_isRestoringSnapshot || change.nextState.content.isEmpty) {
      return;
    }

    final currentIds =
        change.currentState.content.map((event) => event.id).toList();
    final nextIds = change.nextState.content.map((event) => event.id).toList();
    if (currentIds.length == nextIds.length &&
        currentIds.asMap().entries.every(
              (entry) => nextIds[entry.key] == entry.value,
            )) {
      return;
    }

    final owner = currentSigner?.getPublicKey() ?? '';
    final ids = change.nextState.content.map((event) => event.id).toList();
    _feedSnapshotPersistence = _feedSnapshotPersistence.then((_) async {
      await localDatabaseRepository.setMainViewFeedSnapshot(
        owner,
        'leading',
        ids,
      );
    });
  }

  Future<void> _fetchExtraContent() async {
    if (isClosed || state.content.isEmpty) {
      return;
    }
    final generation = _extraRefreshGeneration;

    final first = state.extraContent.isNotEmpty
        ? state.extraContent.first
        : state.content.first;
    final currentSelectedSource =
        appSettingsManagerCubit.getNotesSelectedSource();
    final f = appSettingsManagerCubit.getSelectedNotesFilter();
    final since = first.createdAt + 1;

    List<Event> content = [];
    if (currentSelectedSource.key == AppContentSource.community) {
      content = await getLeadingFeedCommunityEvents(
        since: since,
        limit: 20,
        f: f,
        isExtra: true,
      );
    } else if (currentSelectedSource.key == AppContentSource.packs) {
      content = await getLeadingFeedPacksEvents(
        since: since,
        limit: 20,
      );
    } else {
      content = await getLeadingFeedRelayEvents(
        since: since,
        limit: 20,
        f: f,
      );
    }

    if (isClosed || generation != _extraRefreshGeneration) {
      return;
    }

    content.removeWhere((event) {
      final exists = extraIds.contains(event.id);
      if (!exists) {
        extraIds.add(event.id);
      }
      return exists;
    });

    if (content.isNotEmpty && !isClosed) {
      emit(
        state.copyWith(
          extraContent: [...content, ...state.extraContent],
          onAddingData: UpdatingState.success,
        ),
      );
    }
  }

  Future<void> appendExtra(Function scrollToPosition) async {
    final allContent = [
      ...state.extraContent,
      ...state.content,
    ];

    if (!isClosed) {
      extraIds.clear();

      emit(
        state.copyWith(
          content: [],
          extraContent: [],
        ),
      );

      scrollToPosition.call();
      // await Future.delayed(const Duration(milliseconds: 300));
      emit(
        state.copyWith(
          content: allContent,
        ),
      );
    }
  }

  void resetExtra() {
    _extraRefreshController.reset();
  }

  // =============================================================================
  // FEED BUILDING METHODS
  // =============================================================================
  /// Build the leading feed based on the selected source
  Future<void> buildLeadingFeed({
    required bool isAdding,
  }) async {
    final currentSelectedSource =
        appSettingsManagerCubit.getNotesSelectedSource();

    if (!isAdding) {
      _onFeedRefresh();
      clearData(currentSelectedSource.key);
    } else {
      if (!isClosed) {
        emit(
          state.copyWith(
            onAddingData: UpdatingState.progress,
          ),
        );
      }
    }

    if (currentSelectedSource.key == AppContentSource.community) {
      await buildLeadingFeedFromCommunity(
        isAdding: isAdding,
      );
    } else if (currentSelectedSource.key == AppContentSource.packs) {
      await buildLeadingFeedFromPacks(
        isAdding: isAdding,
      );
    } else {
      await buildLeadingFeedFromRelays(
        isAdding: isAdding,
      );
    }

    getExtra();
  }

  Future<void> buildLeadingFeedFromPacks({
    required bool isAdding,
  }) async {
    final f = appSettingsManagerCubit.getSelectedNotesFilter();
    final val = appSettingsManagerCubit.state.selectedNotesSource.value;

    if (val is PacksModel) {
      final until = (!isAdding && f.to != null)
          ? f.to
          : state.content.isNotEmpty
              ? state.content.last.createdAt - 1
              : null;
      final events = await getLeadingFeedPacksEvents(
        until: until,
        limit: isAdding ? _loadMoreLimit : _initialFeedLimit,
      );

      if (!isClosed) {
        emit(
          state.copyWith(
            content: events,
            onContentLoading: false,
            onAddingData:
                events.isEmpty ? UpdatingState.idle : UpdatingState.success,
          ),
        );
      }
    }
  }

  /// Build the leading feed from community sources
  ///
  /// If [isAdding] is true, appends to existing content, otherwise replaces it
  /// Build the leading feed from community sources
  Future<void> buildLeadingFeedFromCommunity({
    required bool isAdding,
  }) async {
    final f = appSettingsManagerCubit.getSelectedNotesFilter();
    final until = (!isAdding && f.to != null)
        ? f.to
        : state.content.isNotEmpty
            ? state.content.last.createdAt - 1
            : null;

    final events = await getLeadingFeedCommunityEvents(
      f: f,
      until: until,
      limit: isAdding ? _loadMoreLimit : _initialFeedLimit,
    );

    if (!isClosed) {
      emit(
        state.copyWith(
          content: events,
          onContentLoading: false,
          onAddingData:
              events.isEmpty ? UpdatingState.idle : UpdatingState.success,
        ),
      );
    }
  }

  Future<List<Event>> getLeadingFeedCommunityEvents({
    required NotesFilter f,
    int? until,
    int? since,
    int? limit,
    bool isExtra = false,
  }) async {
    List<Event> content = [];
    final source = appSettingsManagerCubit.state.selectedNotesSource;
    List<String>? pubkeys;

    final type = source.value == SOURCE_GLOBAL
        ? CommonFeedTypes.global
        : source.value == SOURCE_RECENT
            ? CommonFeedTypes.recent
            : source.value == SOURCE_RECENT_WITH_REPLIES
                ? CommonFeedTypes.recentWithReplies
                : source.value == SOURCE_TRENDING
                    ? CommonFeedTypes.trending
                    : source.value == SOURCE_PAID
                        ? CommonFeedTypes.paid
                        : source.value == 'nip84_highlights'
                            ? CommonFeedTypes.nip84Highlights
                            : CommonFeedTypes.widgets;

    final usePubkeys = type == CommonFeedTypes.recent ||
        type == CommonFeedTypes.recentWithReplies ||
        f.postedBy.isNotEmpty;

    if (usePubkeys) {
      Set<String> contacts = {};

      if (f.postedBy.isNotEmpty) {
        contacts = f.postedBy.toSet();
      } else {
        contacts = canSign()
            ? (await contactListCubit.contactsAsync()).toSet()
            : <String>{};

        if (contacts.length <= 5) {
          final yakiContacts =
              (await contactListCubit.loadContactList(yakihonneHex))
                      ?.contacts
                      .toSet() ??
                  {};

          emit(state.copyWith(showFollowingListMessage: true));

          contacts.addAll(yakiContacts);
        }
      }

      pubkeys = [
        ...contacts,
        if (canSign() && f.postedBy.isEmpty) currentSigner!.getPublicKey(),
      ];
    }

    final isPaidFeed = type == CommonFeedTypes.paid;
    Future<List<Event>> fetch(int? until) =>
        NostrFunctionsRepository.buildLeadingRelaysFeed(
          until: until,
          limit: isPaidFeed ? _paidPageSize : limit ?? 51,
          type: type,
          pubkeys: pubkeys,
          since: since ?? f.from,
          includeExpired: false,
          relays:
              type == CommonFeedTypes.trending ? DEFAULT_TRENDING_RELAYS : null,
        );

    if (!isPaidFeed) {
      content = await fetch(until);
    } else if (isExtra) {
      content = (await paidNotesCubit.confirmed(await fetch(until))).events;
    } else {
      final shownIds = {for (final event in state.content) event.id};
      final page = await paidNotesCubit.confirmedPage(
        until: shownIds.isEmpty ? until : _paidFeedUntil ?? until,
        fetch: fetch,
        retryNow: shownIds.isEmpty,
      );
      _paidFeedUntil = page.until;
      content =
          page.events.where((event) => !shownIds.contains(event.id)).toList();
    }

    final filtered = applyNotesFilter(content);

    return isExtra ? filtered : processEvents(state.content, filtered);
  }

  /// Build the leading feed from relay sources
  ///
  /// If [isAdding] is true, appends to existing content, otherwise replaces it
  /// Build the leading feed from relay sources
  Future<void> buildLeadingFeedFromRelays({
    required bool isAdding,
  }) async {
    final f = appSettingsManagerCubit.getSelectedNotesFilter();

    final until = (!isAdding && f.to != null)
        ? f.to
        : state.content.isNotEmpty
            ? state.content.last.createdAt - 1
            : null;

    final filtered = await getLeadingFeedRelayEvents(
      f: f,
      until: until,
      limit: isAdding ? _loadMoreLimit : _initialFeedLimit,
    );

    if (!isClosed) {
      emit(
        state.copyWith(
          content: [...state.content, ...filtered].capFeed(),
          onContentLoading: false,
          onAddingData:
              filtered.isEmpty ? UpdatingState.idle : UpdatingState.success,
        ),
      );
    }
  }

  Future<List<Event>> getLeadingFeedRelayEvents({
    required NotesFilter f,
    int? until,
    int? since,
    int? limit,
  }) async {
    final val = appSettingsManagerCubit.state.selectedNotesSource.value;

    final content = await NostrFunctionsRepository.getLeadingRelayData(
      relays: val != null
          ? val is String
              ? [val]
              : val is UserRelaySet
                  ? val.relays
                  : []
          : [],
      includeExpired: false,
      until: until,
      limit: 50,
      since: since,
    );

    return applyNotesFilter(content, removeMuted: true);
  }

  Future<List<Event>> getLeadingFeedPacksEvents({
    int? until,
    int? since,
    int? limit,
  }) async {
    final val = appSettingsManagerCubit.state.selectedNotesSource.value;

    if (val is PacksModel) {
      final pubkeys = val.pubkeys.toList();
      final content = await NostrFunctionsRepository.getLeadingPacksData(
        until: until,
        limit: limit,
        since: since,
        pubkeys: pubkeys,
        includeExpired: false,
      );

      return applyNotesFilter(content, removeMuted: true);
    } else {
      return [];
    }
  }

  // =============================================================================
  // EVENT PROCESSING
  // =============================================================================
  /// Process and merge older and newer events, handling deletions and replacements
  List<Event> processEvents(List<Event> olderEvents, List<Event> newEvents) {
    final Map<String, Event> olderEventsById = {
      for (final event in olderEvents) event.id: event
    };

    final Map<String, List<Event>> olderEventsByETag = {};

    for (final event in olderEvents) {
      for (final eTag in event.eTags) {
        olderEventsByETag.putIfAbsent(eTag, () => []).add(event);
      }
    }

    final List<Event> result = List.from(olderEvents);
    final Set<String> idsToRemove = {};
    final Map<String, Event> processedNewEventsById = {};
    final Map<String, List<Event>> processedNewEventsByETag = {};

    for (final newEvent in newEvents) {
      if (newEvent.kind == 6) {
        final eTag = newEvent.eTags.isNotEmpty ? newEvent.eTags.first : null;
        if (eTag != null) {
          if (olderEventsById.containsKey(eTag) &&
              olderEventsById[eTag]!.kind == 1) {
            idsToRemove.add(eTag);
          }

          if (processedNewEventsById.containsKey(eTag) &&
              processedNewEventsById[eTag]!.kind == 1) {
            idsToRemove.add(eTag);
          }

          if (olderEventsByETag.containsKey(eTag)) {
            for (final event in olderEventsByETag[eTag]!) {
              if (event.kind == 6) {
                idsToRemove.add(event.id);
              }
            }
          }

          if (processedNewEventsByETag.containsKey(eTag)) {
            for (final event in processedNewEventsByETag[eTag]!) {
              if (event.kind == 6) {
                idsToRemove.add(event.id);
              }
            }
          }
        }
      }

      result.add(newEvent);
      processedNewEventsById[newEvent.id] = newEvent;

      for (final eTag in newEvent.eTags) {
        processedNewEventsByETag.putIfAbsent(eTag, () => []).add(newEvent);
      }
    }

    result.retainWhere((event) => !idsToRemove.contains(event.id));

    return result;
  }

  // =============================================================================
  // LIFECYCLE MANAGEMENT
  // =============================================================================
  /// Clean up resources when the cubit is closed
  @override
  Future<void> close() {
    _extraRefreshGeneration++;
    feedStream.cancel();
    mutesStream.cancel();
    noteDeletionStream.cancel();
    _extraRefreshController.dispose();
    // Note: score is an int, not a StreamSubscription
    return super.close();
  }

  // =============================================================================
  // FILTERING & NOTES HELPER METHODS
  // =============================================================================
  /// Filters a list of [Event]s using the current appSettingsManagerCubit filter.
  ///
  /// Returns only events that pass all filter criteria. If no filter is selected, returns [content] unchanged.
  List<Event> applyNotesFilter(
    List<Event> content, {
    bool removeMuted = false,
  }) {
    if (canSign() && removeMuted) {
      content.removeWhere(
        (element) => isUserMuted(element.pubkey),
      );
    }

    final s = appSettingsManagerCubit.state;
    if (s.selectedNotesFilter.isEmpty) {
      return content;
    }
    final filter = s.notesFilters[s.selectedNotesFilter];
    if (filter == null) {
      return content;
    }
    return content.where((ev) => _canBeAdded(ev, filter)).toList();
  }

  /// Determines if an [Event] passes all filter criteria.
  /// Returns true if it passes included/excluded words, postedBy, and onlyMedia checks.
  bool _canBeAdded(Event ev, NotesFilter filter) {
    final content = _concatenateEventContent(ev);
    return _checkIncludedWords(content, filter.includedKeywords) &&
        _checkExcludedWords(content, filter.excludedKeywords) &&
        _checkPostedBy(ev.pubkey, filter.postedBy) &&
        _checkOnlyMedia(ev.content, filter.onlyMedia);
  }

  /// Concatenates event content and tags for keyword filtering.
  String _concatenateEventContent(Event ev) {
    return '${ev.content} - ${ev.tags.map((e) => e.length > 1 ? e[1] : '').join(' - ')}'
        .toLowerCase();
  }

  /// Returns true if all [words] are found in [content]. If [words] is empty, returns true.
  bool _checkIncludedWords(String content, List<String> words) {
    if (words.isEmpty) {
      return true;
    }
    return words.any((word) => content.contains(word.toLowerCase()));
  }

  /// Returns true if none of [words] are found in [content]. If [words] is empty, returns true.
  bool _checkExcludedWords(String content, List<String> words) {
    if (words.isEmpty) {
      return true;
    }
    return words.every((word) => !content.contains(word.toLowerCase()));
  }

  /// Returns true if [pubkeys] is empty or [pubkey] is in [pubkeys].
  bool _checkPostedBy(String pubkey, List<String> pubkeys) {
    if (pubkeys.isEmpty) {
      return true;
    }
    return pubkeys.contains(pubkey);
  }

  /// Returns true if [onlyMedia] is false, or if true, [content] contains media.
  bool _checkOnlyMedia(String content, bool onlyMedia) {
    if (!onlyMedia) {
      return true;
    }
    return hasMedia(content);
  }
}
