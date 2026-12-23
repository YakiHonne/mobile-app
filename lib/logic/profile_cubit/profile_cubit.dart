import 'dart:async';
import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../models/app_models/diverse_functions.dart';
import '../../models/creator_subscription_models.dart';
import '../../repositories/http_functions_repository.dart';
import '../../repositories/nostr_functions_repository.dart';
import '../../utils/bot_toast_util.dart';
import '../../utils/utils.dart';

part 'profile_state.dart';

class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit({
    required this.pubkey,
  }) : super(
          ProfileState.intial(pubkey: pubkey),
        ) {
    bookmarksSubscription = nostrRepository.bookmarksStream.listen(
      (bookmarks) {
        if (!isClosed) {
          _emit(
            state.copyWith(
              bookmarks: getBookmarkIds(nostrRepository.bookmarksLists).toSet(),
            ),
          );
        }
      },
    );

    mutesListSubscription = nostrRepository.mutesStream.listen(
      (mm) {
        if (!isClosed) {
          _emit(
            state.copyWith(
              mutes: mm.usersMutes.toList(),
              refresh: !state.refresh,
            ),
          );
        }
      },
    );

    followingsSubscription = nostrRepository.contactListStream.listen(
      (followings) {
        final Set<String>? followingsList =
            canSign() && pubkey == currentSigner!.getPublicKey()
                ? followings.toSet()
                : null;

        if (!isClosed) {
          _emit(
            state.copyWith(
              isFollowingUser: followings.contains(pubkey),
              followings: followingsList?.length,
            ),
          );
        }
      },
    );

    noteDeletionStream = nostrRepository.deletedNotesStream.listen(
      (ids) {
        if (!isClosed) {
          final newContent = List<Event>.from(state.content)
            ..removeWhere((e) => ids.contains(e.id));

          emit(
            state.copyWith(
              content: newContent,
              refresh: true,
            ),
          );
        }
      },
    );

    if (canSign() && pubkey == currentSigner!.getPublicKey()) {
      pinnedNotesSubscription = nostrRepository.pinnedNotesStream.listen(
        (pNotes) {
          pinnedNotes = pNotes;
          if (currentProfileData == ProfileData.pinned) {
            getUserInfos(profileData: ProfileData.pinned);
          }
        },
      );
    }

    setIsFollowedByUser();
  }

  late StreamSubscription followingsSubscription;
  late StreamSubscription bookmarksSubscription;
  late StreamSubscription mutesListSubscription;
  late StreamSubscription noteDeletionStream;
  StreamSubscription? pinnedNotesSubscription;

  final String pubkey;
  String fetchId = '';
  Set<String> requests = {};
  Set<String> pinnedNotes = {};
  Set<String> userWriteRelays = {};
  bool isUserWriteRelaysLoaded = false;
  ProfileData currentProfileData = ProfileData.notes;
  int? lastRawCreatedAt;

  /// Premium tab only — `false` fetches its notes, `true` fetches its articles.
  bool premiumArticlesOnly = false;

  Future<void> setPremiumArticlesOnly(bool value) {
    premiumArticlesOnly = value;

    return getUserInfos(profileData: ProfileData.premium);
  }

  Future<void> getUserWriteRelays() async {
    if (!isUserWriteRelaysLoaded) {
      isUserWriteRelaysLoaded = true;

      final relays = await getOutboxRelays(pubkey, showMessage: false);

      userWriteRelays = relays.toSet();
    }
  }

  Future<void> loadUserRelays() async {
    final list = await nc.getSingleUserRelayList(pubkey);

    if (list != null) {
      _emit(
        state.copyWith(
          userRelays: list.relays.keys.toList(),
        ),
      );
    }
  }

  Future<void> setIsFollowedByUser() async {
    final contactList = await contactListCubit.getContactList(pubkey);

    final isFollowedByUser = !isDisconnected() &&
        (contactList?.contacts.contains(currentSigner!.getPublicKey()) ??
            false);

    _emit(
      state.copyWith(
        isFollowedByUser: isFollowedByUser,
        refresh: !state.refresh,
      ),
    );
  }

  void initView() {
    establishRequiredData();
    getUserInfos();
    subscriptionBadgeCubit.fetchPlan(pubkey);
    fetchCreatorSubscriptionPlans();
  }

  Future<void> fetchCreatorSubscriptionPlans() async {
    if (isClosed) {
      return;
    }

    _emit(state.copyWith(isCreatorSubscriptionLoading: true));

    final events = await NostrFunctionsRepository.getEventsAsync(
      kinds: [30164],
      pubkeys: [pubkey],
      relays: constantRelays.toList(),
      source: EventsSource.all,
    );

    if (isClosed) {
      return;
    }

    final seenPubkeys = <String>{};
    final providers = <CreatorProvider>[];

    for (final event in events) {
      final hasGateway =
          event.tags.any((t) => t.isNotEmpty && t[0] == 'gateway');
      final hasMethod = event.tags.any((t) => t.isNotEmpty && t[0] == 'method');

      if (!hasGateway || !hasMethod) {
        continue;
      }

      final gatewayTag =
          event.tags.firstWhere((t) => t.isNotEmpty && t[0] == 'gateway');
      final uTag = event.tags
          .firstWhere((t) => t.isNotEmpty && t[0] == 'u', orElse: () => []);

      if (gatewayTag.length < 2) {
        continue;
      }

      final gatewayPubkey = gatewayTag[1];
      final url = uTag.length >= 2 ? uTag[1] : '';

      if (seenPubkeys.contains(gatewayPubkey)) {
        continue;
      }

      seenPubkeys.add(gatewayPubkey);
      providers.add(CreatorProvider(pubkey: gatewayPubkey, url: url));
    }

    _emit(
      state.copyWith(
        creatorProviders: providers,
        isCreatorSubscriptionLoading: false,
      ),
    );
  }

  void onRemoveMutedContent(
    String pubkey,
    bool isNotes,
  ) {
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

      _emit(
        state.copyWith(
          content: newContent,
          refresh: !state.refresh,
        ),
      );
    }
  }

  Future<void> setMuteStatus({
    required String pubkey,
    required Function() onSuccess,
  }) async {
    final cancel = BotToastUtils.showLoading();

    final result = await NostrFunctionsRepository.setMuteList(muteKey: pubkey);
    cancel();

    if (result) {
      final hasBeenMuted = isUserMuted(state.user.pubkey);

      BotToastUtils.showSuccess(
        hasBeenMuted
            ? t.userHasBeenMuted.capitalizeFirst()
            : t.userHasBeenUnmuted.capitalizeFirst(),
      );

      onSuccess.call();
    } else {
      BotToastUtils.showUnreachableRelaysError();
    }
  }

  Future<void> shareLink(RenderBox? renderBox) async {
    final res = await externalShearableLink(
      kind: EventKind.METADATA,
      pubkey: '',
      id: state.user.pubkey,
    );

    shareContent(
      text: res,
      subject: 'Check out www.yakihonne.com for me more.',
    );
  }

  Future<void> establishRequiredData() async {
    loadPinnedNotes();
    establishMetadata();
    getFollowingsAndFollowersCount();
    loadContactList();
    loadUserRelays();
  }

  Future<void> loadPinnedNotes() async {
    if (pubkey != currentSigner?.getPublicKey()) {
      final events = await NostrFunctionsRepository.getEventsAsync(
        pubkeys: [pubkey],
        kinds: [EventKind.PINNED_NOTES],
      );

      if (events.isNotEmpty) {
        pinnedNotes = events.first.eTags.toSet();
      }
    } else {
      pinnedNotes = nostrRepository.pinnedNotes;
    }
  }

  Future<void> establishMetadata() async {
    bool isFollowing = false;

    if (canSign()) {
      isFollowing = contactListCubit.contacts.contains(pubkey);
    }

    await getCachedMetadata(isFollowing);
    await getFreshMetadata(isFollowing);
  }

  Future<void> getCachedMetadata(bool isFollowing) async {
    final m = metadataCubit.getMemoryMetadata(pubkey) ??
        await metadataCubit.getAvailableMetadata(pubkey);

    setCurrentMetadata(m, isFollowing);
  }

  Future<void> getFreshMetadata(bool isFollowing) async {
    final metadata = await metadataCubit.getFutureMetadata(
      pubkey,
      forceSearch: true,
    );

    if (metadata != null) {
      setCurrentMetadata(metadata, isFollowing);
    }
  }

  Future<void> setCurrentMetadata(Metadata m, bool isFollowing) async {
    bool isNip05 = state.isNip05;

    if (!state.isNip05 && m.nip05.isNotEmpty) {
      isNip05 = await metadataCubit.isNip05Valid(m);
    }

    _emit(
      state.copyWith(
        isNip05: isNip05,
        user: m,
        refresh: !state.refresh,
        isFollowingUser: isFollowing,
        profileStatus: ProfileStatus.available,
        canBeZapped: (m.lud16.isNotEmpty || m.lud06.isNotEmpty) &&
            canSign() &&
            m.pubkey != currentSigner!.getPublicKey(),
      ),
    );
  }

  Future<void> getUserInfos({
    bool isAdding = false,
    ProfileData profileData = ProfileData.notes,
  }) async {
    await getUserWriteRelays();
    final id = uuid.v4();
    fetchId = id;

    currentProfileData = profileData;
    int? until;

    if (!isAdding) {
      lastRawCreatedAt = null;
      _emit(state.intialData());
    } else {
      _emit(
        state.copyWith(
          loadingState: UpdatingState.progress,
        ),
      );

      // Premium is filtered client side, so page from the last raw event we saw,
      // not from the last kept one.
      until = profileData == ProfileData.premium
          ? lastRawCreatedAt == null
              ? null
              : lastRawCreatedAt! - 1
          : state.content.isEmpty
              ? null
              : state.content.last.createdAt - 1;
    }

    if (profileData == ProfileData.pinned && pinnedNotes.isEmpty) {
      _emit(
        state.copyWith(
          loadingState: UpdatingState.idle,
          isLoading: false,
        ),
      );

      return;
    }

    Future<List<Event>> fetchPage(int? until) =>
        NostrFunctionsRepository.getEventsAsync(
          kinds: [
            if (profileData == ProfileData.notes) ...[
              EventKind.TEXT_NOTE,
              EventKind.REPOST
            ],
            if (profileData == ProfileData.pinned ||
                profileData == ProfileData.replies ||
                profileData == ProfileData.mentions) ...[
              EventKind.TEXT_NOTE,
            ],
            if (profileData == ProfileData.highlights) EventKind.HIGHLIGHT,
            if (profileData == ProfileData.curations) ...[
              EventKind.CURATION_ARTICLES,
              EventKind.CURATION_VIDEOS,
            ],
            if (profileData == ProfileData.videos ||
                profileData == ProfileData.allMedia) ...[
              EventKind.VIDEO_HORIZONTAL,
              EventKind.VIDEO_VERTICAL,
              EventKind.LEGACY_VIDEO_HORIZONTAL,
              EventKind.LEGACY_VIDEO_VERTICAL,
            ],
            if (profileData == ProfileData.pictures ||
                profileData == ProfileData.allMedia) ...[
              EventKind.PICTURE,
            ],
            if (profileData == ProfileData.smartWidgets)
              EventKind.SMART_WIDGET_ENH,
            if (profileData == ProfileData.articles) EventKind.LONG_FORM,
            if (profileData == ProfileData.premium)
              premiumArticlesOnly ? EventKind.LONG_FORM : EventKind.TEXT_NOTE,
          ],
          pTags: profileData == ProfileData.mentions ? [pubkey] : null,
          pubkeys: profileData == ProfileData.mentions ||
                  profileData == ProfileData.pinned
              ? null
              : [pubkey],
          ids: profileData == ProfileData.pinned ? pinnedNotes.toList() : null,
          until: until,
          limit: 100,
          relays: userWriteRelays.toList(),
          source: EventsSource.all,
          timeout: 1,
        );

    Future<List<Event>> fetchAllNotesPage(int? until) async {
      final pages = await Future.wait([
        NostrFunctionsRepository.getEventsAsync(
          kinds: [EventKind.TEXT_NOTE, EventKind.REPOST, EventKind.HIGHLIGHT],
          pubkeys: [pubkey],
          until: until,
          limit: 100,
          relays: userWriteRelays.toList(),
          source: EventsSource.all,
          timeout: 1,
        ),
        NostrFunctionsRepository.getEventsAsync(
          kinds: [EventKind.TEXT_NOTE],
          pTags: [pubkey],
          until: until,
          limit: 100,
          relays: userWriteRelays.toList(),
          source: EventsSource.all,
          timeout: 1,
        ),
        if (pinnedNotes.isNotEmpty)
          NostrFunctionsRepository.getEventsAsync(
            kinds: [EventKind.TEXT_NOTE],
            ids: pinnedNotes.toList(),
            until: until,
            limit: 100,
            relays: userWriteRelays.toList(),
            source: EventsSource.all,
            timeout: 1,
          ),
      ]);
      final unique = <String, Event>{};
      for (final event in pages[0]) {
        unique[event.id] = event;
      }
      for (final event in pages[1]) {
        if (hasMention(content: event.content, pubkey: pubkey)) {
          unique[event.id] = event;
        }
      }
      if (pages.length > 2) {
        for (final event in pages[2]) {
          unique[event.id] = event;
        }
      }
      return unique.values.toList();
    }

    var events = profileData == ProfileData.all
        ? await fetchAllNotesPage(until)
        : await fetchPage(until);
    var handledEvents = handleEvents(events: events, profileData: profileData);
    if (profileData == ProfileData.all) {
      handledEvents = handledEvents.take(100).toList();
    }

    void trackCursor() {
      if (events.isNotEmpty) {
        lastRawCreatedAt =
            events.map((e) => e.createdAt).reduce((a, b) => a < b ? a : b);
      }
    }

    trackCursor();

    // ponytail: premium is filtered client side, so a page can come back with
    // no premium event while older ones exist. Dig a couple of pages deeper
    // before showing an empty feed; beyond that the user pulls up.
    if (profileData == ProfileData.premium) {
      var digs = 0;

      while (handledEvents.isEmpty &&
          events.isNotEmpty &&
          digs < 2 &&
          fetchId == id) {
        digs++;
        events = await fetchPage(lastRawCreatedAt! - 1);
        handledEvents = handleEvents(events: events, profileData: profileData);
        trackCursor();
      }
    }

    if (fetchId == id) {
      // Premium is filtered client side: an empty page doesn't mean the end of
      // the feed, so keep paging as long as the relays returned raw events.
      final noMore = profileData == ProfileData.premium
          ? events.isEmpty
          : handledEvents.isEmpty;

      _emit(
        state.copyWith(
          loadingState: noMore || profileData == ProfileData.pinned
              ? UpdatingState.idle
              : UpdatingState.success,
          content: [...state.content, ...handledEvents],
          isLoading: false,
        ),
      );
    }
  }

  List<Event> handleEvents({
    required List<Event> events,
    required ProfileData profileData,
  }) {
    List<Event> selectedEvents = <Event>[];

    switch (profileData) {
      case ProfileData.all:
        selectedEvents = events;

      case ProfileData.notes:
        for (final e in events) {
          if ((e.kind == EventKind.TEXT_NOTE && e.root == null) ||
              e.kind == EventKind.REPOST) {
            selectedEvents.add(e);
          }
        }

      case ProfileData.mentions:
        for (final e in events) {
          final hasMentionVal = hasMention(content: e.content, pubkey: pubkey);

          if (hasMentionVal) {
            selectedEvents.add(e);
          }
        }

      case ProfileData.replies:
        for (final e in events) {
          if (e.root != null) {
            selectedEvents.add(e);
          }
        }

      case ProfileData.pinned:
        selectedEvents = events;

      case ProfileData.highlights:
        selectedEvents = events;

      case ProfileData.articles:
        selectedEvents = events;
      case ProfileData.curations:
        selectedEvents = events;
      case ProfileData.smartWidgets:
        selectedEvents = events;
      case ProfileData.allMedia:
        selectedEvents = events;
      case ProfileData.videos:
        selectedEvents = events;
      case ProfileData.pictures:
        selectedEvents = events;

      case ProfileData.premium:
        // ponytail: multi-char tags aren't relay indexed, so no #nip63 filter —
        // we scan each page client side.
        for (final e in events) {
          if (e.tags.any((t) => t.isNotEmpty && t.first == 'nip63')) {
            selectedEvents.add(e);
          }
        }
    }

    selectedEvents.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return selectedEvents;
  }

  Future<void> getFollowingsAndFollowersCount() async {
    final counts = await NostrFunctionsRepository.getRcUserInfos(pubkey);

    int followers = counts['followers'] ?? 0;

    if (followers == 0) {
      followers = await HttpFunctionsRepository.getUserFollowers(pubkey);
    }

    if (!isClosed) {
      _emit(
        state.copyWith(
          followers: followers,
        ),
      );
    }
  }

  Future<void> loadContactList() async {
    final contactList = await nc.loadContactList(pubkey);

    if (contactList != null) {
      if (!isClosed) {
        _emit(
          state.copyWith(
            followings: contactList.contacts.length,
            isFollowedByUser: !isDisconnected() &&
                (contactList.contacts.contains(currentSigner!.getPublicKey())),
          ),
        );
      }
    }
  }

  Future<void> addRelay({required String newRelay}) async {
    final String relay = newRelay.removeLastBackSlashes();

    if (state.activeRelays.contains(relay)) {
      BotToastUtils.showError(
        t.relayInUse.capitalizeFirst(),
      );
      return;
    }

    if (!currentUserRelayList.urls.contains(relay) &&
        (await communitiesRepository.communityRelays())
            .contains(GroupId.normalizeRelay(relay))) {
      BotToastUtils.showError(t.communityRelayNotAdded);
      return;
    }

    final cancel = BotToastUtils.showLoading();

    final isSuccessful = await NostrFunctionsRepository.connectToRelay(relay);

    if (isSuccessful) {
      await nc.connect(relay);
      setRelays();
    } else {
      BotToastUtils.showError(
        t.errorConnectingRelay.capitalizeFirst(),
      );
    }

    cancel.call();
  }

  void setRelays() {
    final allRelays = nc.relays();
    final activeRelays = nc.activeRelays();

    if (!isClosed) {
      emit(
        state.copyWith(
          ownRelays: allRelays,
          activeRelays: activeRelays,
        ),
      );
    }
  }

  Future<void> setFollowingState() async {
    final cancel = BotToastUtils.showLoading();

    await NostrFunctionsRepository.setFollowingEvent(
      isFollowingAuthor: state.isFollowingUser,
      targetPubkey: pubkey,
    );

    cancel.call();
  }

  void _emit(ProfileState state) {
    if (!isClosed) {
      emit(state);
    }
  }

  @override
  Future<void> close() {
    followingsSubscription.cancel();
    bookmarksSubscription.cancel();
    mutesListSubscription.cancel();
    noteDeletionStream.cancel();
    pinnedNotesSubscription?.cancel();
    nc.closeRequests(requests.toList());
    return super.close();
  }
}
