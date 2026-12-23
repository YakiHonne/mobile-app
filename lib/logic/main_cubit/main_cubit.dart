// ignore_for_file: use_build_context_synchronously

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app_links/app_links.dart';
import 'package:convert/convert.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:logger/logger.dart';
import 'package:nostr_core_enhanced/models/metadata.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:share_handler/share_handler.dart';

// Local imports
import '../../common/browser_highlight_share.dart';
import '../../common/community_links.dart';
import '../../common/external_highlight_link.dart';
import '../../common/nip84_highlight.dart';
import '../../initializers.dart';
import '../../models/app_models/diverse_functions.dart';
import '../../models/app_models/extended_model.dart';
import '../../models/article_model.dart';
import '../../models/curation_model.dart';
import '../../models/detailed_note_model.dart';
import '../../models/identity_models.dart';
import '../../models/packs_model.dart';
import '../../models/picture_model.dart';
import '../../models/smart_widgets_components.dart';
import '../../models/video_model.dart';
import '../../repositories/http_functions_repository.dart';
import '../../repositories/nostr_functions_repository.dart';
import '../../routes/navigator.dart';
import '../../utils/bot_toast_util.dart';
import '../../utils/utils.dart';
import '../../views/article_view/article_view.dart';
import '../../views/communities_view/community_page.dart';
import '../../views/curation_view/curation_view.dart';
import '../../views/explore_packs_view/widget/pack_feed_view.dart';
import '../../views/main_view/widgets/feature_tour.dart';
import '../../views/note_view/note_view.dart';
import '../../views/profile_view/profile_view.dart';
import '../../views/relay_feed_view/relay_feed_view.dart';
import '../../views/smart_widgets_view/widgets/smart_widget_checker.dart';
import '../../views/uncensored_notes_view/widgets/un_flashnews_details.dart';
// import '../../views/version_news/app_news_popup.dart';
import '../../views/version_news/new_features_intro.dart';
import '../../views/widgets/fluid_sheet.dart';
import '../../views/widgets/media_components/horizontal_video_view.dart';
import '../../views/widgets/media_components/picture_view.dart';
import '../../views/widgets/media_components/vertical_video_view.dart';
import '../../views/widgets/received_share_intent.dart';
import '../../views/workshop_view/workshop_registration_view.dart';

part 'main_state.dart';

const _mainNavigationViews = <MainViews>{
  MainViews.leading,
  MainViews.media,
  MainViews.wallet,
  MainViews.dms,
  MainViews.notifications,
  MainViews.smartWidgets,
  MainViews.articles,
  MainViews.communities,
};

MainViews _initialMainView(String pubkey) =>
    mainViewFromName(localDatabaseRepository.getLastMainView(pubkey));

@visibleForTesting
MainViews mainViewFromName(String? savedView) {
  for (final view in _mainNavigationViews) {
    if (view.name == savedView) {
      return view;
    }
  }
  return MainViews.leading;
}

class MainCubit extends Cubit<MainState> {
  MainCubit({
    required this.context,
  }) : super(
          MainState(
            mainView: _initialMainView(nostrRepository.currentMetadata.pubkey),
            refresh: false,
            image: nostrRepository.currentMetadata.picture,
            random: '',
            nip05: nostrRepository.currentMetadata.nip05,
            name: nostrRepository.currentMetadata.getName(),
            pubKey: nostrRepository.currentMetadata.pubkey,
            isMyContentShrinked: true,
            isHorizontal: true,
            isCashuWallet: false,
            isConnected: connectivityService.isConnected,
          ),
        ) {
    initView();
    initUniLinks();
    initShareIntent();
    checkCurrentVersionNews();
    _loadUserPreferences();
    _setupSubscriptions();
    _activateMainView(state.mainView, restoreCachedContent: true);
    walletManagerCubit.init();
  }
  // Dependencies
  final BuildContext context;
  bool _externalHighlightOpen = false;

  // Stream subscriptions
  late StreamSubscription currentSignerStream;
  late StreamSubscription homeViewSubcription;
  late StreamSubscription connectivityStream;
  StreamSubscription? _deepLinksSub;
  StreamSubscription? _shareIntentSub;

  // Initialization methods
  void _setupSubscriptions() {
    homeViewSubcription = nostrRepository.homeViewStream.listen(
      (bool hasConnection) {
        updateIndex(MainViews.leading);
      },
    );

    connectivityStream = connectivityService.onConnectivityChanged.listen(
      (bool hasConnection) {
        if (hasConnection) {
          AppInitializer.initRelays();
        }

        emit(state.copyWith(isConnected: hasConnection));
      },
    );

    currentSignerStream = nostrRepository.currentSignerStream.listen(
      (EventSigner? signer) {
        final metadata = nostrRepository.currentMetadata;

        if (!isClosed) {
          if (signer == null) {
            emit(state.copyWith(
              refresh: !state.refresh,
              image: '',
              pubKey: '',
              name: '',
            ));
          } else {
            _loadUserPreferences();
            emit(state.copyWith(
              refresh: !state.refresh,
              image: metadata.picture,
              name: metadata.name,
              nip05: metadata.nip05,
              pubKey: metadata.pubkey,
            ));
          }
        }
      },
    );
  }

  void changeWalletType() {
    final newIsCashu = !state.isCashuWallet;
    emit(state.copyWith(isCashuWallet: newIsCashu));

    if (state.pubKey.isNotEmpty) {
      localDatabaseRepository.setUserWalletType(state.pubKey, newIsCashu);
    }
  }

  void _loadUserPreferences() {
    final pubkey = nostrRepository.currentMetadata.pubkey;
    if (pubkey.isNotEmpty) {
      final isCashu = localDatabaseRepository.getUserWalletType(pubkey);
      emit(state.copyWith(isCashuWallet: isCashu));
    }
  }

  Future<void> initView() async {
    if (currentSigner == null && !isClosed) {
      emit(state.copyWith(
        refresh: !state.refresh,
        image: '',
        pubKey: '',
        name: '',
        nip05: '',
      ));
    }
  }

  Future<void> checkCurrentVersionNews() async {
    // final showNews = localDatabaseRepository.canDisplayVersionNews(appVersion);

    final showTour = kAlwaysShowFeatureTour ||
        localDatabaseRepository.canDisplayFeatureTour();

    if (!showTour) {
      return;
    }

    await Future.delayed(const Duration(seconds: 3));

    if (!context.mounted) {
      return;
    }

    // The features intro takes precedence — it hands off to the spotlight tour.
    final startTour = await showDialog<bool>(
      context: context,
      builder: (context) => const NewFeaturesIntro(),
    );

    if ((startTour ?? false) && context.mounted) {
      await showFeatureTour(context);
    }
  }

  // Share intent
  Future<void> initShareIntent() async {
    final handler = ShareHandlerPlatform.instance;
    final media = await handler.getInitialSharedMedia();

    if (_shareIntentSub == null && media != null) {
      openReceivedShareIntent(media);
    }

    _shareIntentSub = handler.sharedMediaStream.listen((SharedMedia media) {
      openReceivedShareIntent(media);
    });
  }

  void openReceivedShareIntent(SharedMedia media) {
    final sharedContent = media.content;
    if (Platform.isAndroid &&
        sharedContent != null &&
        (media.attachments?.isEmpty ?? true)) {
      final highlight = BrowserHighlightShare.tryParse(sharedContent);
      if (highlight != null && highlight.hasTextFragment) {
        if (context.mounted && !_externalHighlightOpen) {
          _openExternalHighlightLink(
            ExternalHighlightLink(
              selectedText: highlight.selectedText,
              sourceUrl: highlight.sourceUrl,
              context: null,
            ),
            textSelector: highlight.selector,
          );
        }
        return;
      }
    }
    if (sharedContent != null &&
        sharedContent.startsWith('YAKI_NIP84_HIGHLIGHT:')) {
      try {
        final payload = jsonDecode(
          sharedContent.substring('YAKI_NIP84_HIGHLIGHT:'.length),
        ) as Map<String, dynamic>;
        final selectedText = payload['selectedText'] as String?;
        if (selectedText != null && selectedText.trim().isNotEmpty) {
          publishExternalNip84Highlight(
            context: context,
            selectedText: selectedText,
            sourceUrl: payload['sourceUrl'] as String?,
            sourceContent: payload['context'] as String?,
          );
          return;
        }
      } on FormatException {
        // Fall back to the regular share flow if Safari returned bad metadata.
      } on TypeError {
        // Fall back to the regular share flow if Safari returned bad metadata.
      }
    }

    showAppModalSheet(
      context: context,
      builder: (_) {
        return ReceivedShareIntent(media: media);
      },
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    );
  }

  // Deep linking
  Future<void> initUniLinks() async {
    final appLinks = AppLinks();
    final initial = await appLinks.getLatestLinkString();

    if (_deepLinksSub == null && initial != null) {
      if (_handleExternalHighlightLink(Uri.parse(initial))) {
        // The Safari extension link opens a draft, not a Nostr entity.
      } else if (!initial.startsWith('nostr+walletconnect') &&
          !initial.contains('yakihonne.com/lightning-wallet/alby')) {
        final entity = _extractNostrEntity(initial);

        if (entity.isNotEmpty) {
          handleNostrEntity(
            nostrUri: entity,
            uriString: '',
          );
        } else {
          forwardView(
            uriString: initial,
            isNostrScheme: initial.startsWith('nostr:'),
            skipDelay: false,
          );
        }
      }
    }

    _deepLinksSub = appLinks.uriLinkStream.listen(
      (Uri uri) => _handleUriLink(uri),
      onError: (err) => Logger().i(err),
    );
  }

  void _handleUriLink(Uri uri) {
    if (_handleExternalHighlightLink(uri)) {
      return;
    }
    final uriString = uri.toString();

    if (uriString.isNotEmpty) {
      if (uriString.startsWith('nostr+walletconnect')) {
        if (context.mounted) {
          walletManagerCubit.addNwc(uriString);
        }
      } else if (uriString.contains('yakihonne.com/lightning-wallet/alby')) {
        if (context.mounted) {
          walletManagerCubit.addAlby(uriString);
        }
      } else {
        final entity = _extractNostrEntity(uriString);

        if (entity.isNotEmpty) {
          handleNostrEntity(
            nostrUri: entity,
            uriString: '',
          );
        } else {
          forwardView(
            uriString: uriString,
            isNostrScheme: uriString.startsWith('nostr:'),
            skipDelay: false,
          );
        }
      }
    }
  }

  bool _handleExternalHighlightLink(Uri uri) {
    if (!ExternalHighlightLink.matches(uri)) {
      return false;
    }
    final highlight = ExternalHighlightLink.tryParse(uri);
    if (highlight != null && context.mounted && !_externalHighlightOpen) {
      _openExternalHighlightLink(highlight);
    }
    // Consume invalid highlight links without sending them to Nostr routing.
    return true;
  }

  Future<void> _openExternalHighlightLink(ExternalHighlightLink highlight,
      {TextFragmentSelector? textSelector}) async {
    _externalHighlightOpen = true;
    try {
      // Initial links can arrive while the main view is still being built.
      await WidgetsBinding.instance.endOfFrame;
      if (!context.mounted) {
        return;
      }
      await publishExternalNip84Highlight(
        context: context,
        selectedText: highlight.selectedText,
        sourceUrl: highlight.sourceUrl,
        sourceContent: highlight.context,
        textSelector: textSelector,
      );
    } finally {
      _externalHighlightOpen = false;
    }
  }

  String _extractNostrEntity(String url) {
    if (url.contains('njump.me') ||
        url.contains('njump.to') ||
        url.contains('iris.to')) {
      return url.split('/').last;
    } else if (url.contains('primal.net')) {
      final uri = Uri.parse(url);
      final segments = uri.pathSegments;

      if (segments.length >= 2 && ['e', 'p', 'a'].contains(segments[0])) {
        return segments[1];
      }
    }

    return '';
  }

  Future<void> forwardView({
    required String uriString,
    required bool isNostrScheme,
    required bool skipDelay,
  }) async {
    if (!skipDelay) {
      await Future.delayed(const Duration(seconds: 2));
    }

    final community = parseCommunityLink(uriString);
    if (community != null) {
      if (context.mounted) {
        openCommunity(
          context,
          community.groupId,
          inviteCode: community.inviteCode,
        );
      }
      return;
    }

    final nostrUri = (isNostrScheme
            ? uriString.split('nostr:').last
            : uriString.split('/').last)
        .trim();

    if (uriString.contains('yakihonne.com/article')) {
      if (nostrUri.startsWith('naddr')) {
        await _handleArticleLink(nostrUri);
      } else {
        await handleNaddrFromNip05(url: uriString);
      }
    } else if (uriString.contains('yakihonne.com/curation')) {
      if (nostrUri.startsWith('naddr')) {
        await _handleCurationLink(nostrUri);
      } else {
        await handleNaddrFromNip05(url: uriString);
      }
    } else if (uriString.contains('yakihonne.com/video')) {
      if (nostrUri.startsWith('naddr')) {
        await _handleVideoLink(nostrUri);
      } else {
        await handleNaddrFromNip05(url: uriString);
      }
    } else if (uriString.contains('yakihonne.com/smart-widget')) {
      if (nostrUri.startsWith('naddr')) {
        await _handleSmartWidgetLink(nostrUri);
      } else {
        await handleNaddrFromNip05(url: uriString);
      }
    } else if (uriString.contains('yakihonne.com/pack/s') ||
        uriString.contains('yakihonne.com/pack/m')) {
      await _handlePackLink(uriString);
    } else if (uriString.contains('yakihonne.com/workshop/registration')) {
      final wid = Uri.parse(uriString).queryParameters['wid'];

      if (wid != null && wid.isNotEmpty && context.mounted) {
        doIfCanSign(
          context: context,
          func: () => showAppModalSheet(
            context: context,
            backgroundColor: Colors.transparent,
            builder: (_) => WorkshopRegistrationView(workshopId: wid),
          ),
        );
      }
    } else if (uriString.contains('yakihonne.com/r/content/')) {
      final uri = Uri.parse(uriString);
      final relay = uri.queryParameters['r'];

      if (relay != null) {
        YNavigator.pushPage(
          context,
          (context) => RelayFeedView(
            relay: relay,
          ),
        );
      }
    } else if (!isNostrScheme && usernameFromYakiUrl(uriString) != null) {
      await _handleUsername(usernameFromYakiUrl(uriString)!);
    } else {
      await handleNostrEntity(
        nostrUri: nostrUri,
        uriString: uriString,
        skipDelay: true,
      );
    }
  }

  Future<void> handleNaddrFromNip05({
    required String url,
  }) async {
    final splits = url.split('/');

    if (splits.length >= 6) {
      final identifier = splits.last;
      final nip05 = splits[splits.length - 2];
      final type = splits[splits.length - 4];

      final pubkey = await metadataCubit.getNip05Pubkey(nip05);

      if (pubkey != null) {
        final kind = type == 'article'
            ? EventKind.LONG_FORM
            : type == 'curation'
                ? EventKind.CURATION_ARTICLES
                : type == 'video'
                    ? EventKind.LEGACY_VIDEO_VERTICAL
                    : EventKind.SMART_WIDGET_ENH;

        final List<int> charCodes = identifier.runes.toList();
        final special = charCodes.map((code) => code.toRadixString(16)).join();

        final naddr = Nip19.encodeShareableEntity(
          'naddr',
          special,
          [],
          pubkey,
          kind,
        );

        if (kind == EventKind.LONG_FORM) {
          await _handleArticleLink(naddr);
          return;
        } else if (kind == EventKind.CURATION_ARTICLES ||
            kind == EventKind.CURATION_VIDEOS) {
          await _handleCurationLink(naddr);
          return;
        } else if (kind == EventKind.LEGACY_VIDEO_HORIZONTAL ||
            kind == EventKind.LEGACY_VIDEO_VERTICAL) {
          await _handleVideoLink(naddr);
          return;
        } else {
          await _handleSmartWidgetLink(naddr);
          return;
        }
      }
    }

    BotToastUtils.showError(gc.t.eventNotFound);
  }

  // Content type handlers
  Future<void> _handleArticleLink(String nostrUri) async {
    String special = '';
    String author = '';
    List<String> relays = [];

    if (nostrUri.startsWith('naddr')) {
      final nostrDecode = Nip19.decodeShareableEntity(nostrUri);

      if (nostrDecode['special'] == null) {
        return;
      }

      final hexCode = hex.decode(nostrDecode['special']);
      author = nostrDecode['author'];
      special = String.fromCharCodes(hexCode);
      relays = List<String>.from(nostrDecode['relays']);
    } else {
      special = nostrUri;
    }

    final event = await getForwardedEvent(
      kinds: <int>[EventKind.LONG_FORM],
      identifier: special,
      pubkey: author,
      relays: relays,
    );

    if (event == null) {
      BotToastUtils.showError(context.t.articleNotFound.capitalizeFirst());
    } else if (!isUserMuted(event.pubkey) && context.mounted) {
      final Article article = Article.fromEvent(event);
      Navigator.pushNamed(context, ArticleView.routeName, arguments: article);
    }
  }

  Future<void> _handleCurationLink(String nostrUri) async {
    if (nostrUri == 'curation') {
      updateIndex(MainViews.media);
      return;
    }

    String author = '';
    String special = '';
    List<String> relays = [];

    if (nostrUri.startsWith('naddr')) {
      final nostrDecode = Nip19.decodeShareableEntity(nostrUri);
      if (nostrDecode['special'] == null) {
        return;
      }

      final hexCode = hex.decode(nostrDecode['special']);
      special = String.fromCharCodes(hexCode);
      author = nostrDecode['author'];
      relays = List<String>.from(nostrDecode['relays']);
    } else {
      special = nostrUri;
    }

    final event = await getForwardedEvent(
      kinds: <int>[EventKind.CURATION_ARTICLES],
      identifier: special,
      pubkey: author,
      relays: relays,
    );

    if (event == null) {
      BotToastUtils.showError(context.t.curationNotFound.capitalizeFirst());
    } else if (!isUserMuted(event.pubkey) && context.mounted) {
      final curation = Curation.fromEvent(event, '');
      Navigator.pushNamed(context, CurationView.routeName, arguments: curation);
    }
  }

  Future<void> _handleSmartWidgetLink(String nostrUri) async {
    String special = '';
    String author = '';
    List<String> relays = [];

    if (nostrUri.startsWith('naddr')) {
      final String naddr = nostrUri.split('?').last.replaceAll('naddr=', '');
      final nostrDecode = Nip19.decodeShareableEntity(naddr);

      if (nostrDecode['special'] == null) {
        return;
      }

      final hexCode = hex.decode(nostrDecode['special']);
      author = nostrDecode['author'];
      special = String.fromCharCodes(hexCode);
      relays = List<String>.from(nostrDecode['relays']);
    } else {
      special = nostrUri;
    }

    final event = await getForwardedEvent(
      kinds: <int>[EventKind.SMART_WIDGET_ENH],
      identifier: special,
      pubkey: author,
      relays: relays,
    );

    if (event == null) {
      BotToastUtils.showError(context.t.smartWidgetNotFound.capitalizeFirst());
    } else if (!isUserMuted(event.pubkey) && context.mounted) {
      final smartWidgetModel = SmartWidget.fromEvent(event);

      Navigator.pushNamed(
        context,
        SmartWidgetChecker.routeName,
        arguments: [
          smartWidgetModel.getScheme(),
          smartWidgetModel,
          true,
        ],
      );
    }
  }

  Future<void> _handleVideoLink(String nostrUri) async {
    if (nostrUri == 'video') {
      updateIndex(MainViews.media);
      return;
    }

    String special = '';
    String author = '';
    List<String> relays = [];
    List<int> kinds = [];

    if (nostrUri.startsWith('naddr')) {
      final nostrDecode = Nip19.decodeShareableEntity(nostrUri);
      if (nostrDecode['special'] == null) {
        return;
      }

      final hexCode = hex.decode(nostrDecode['special']);
      special = String.fromCharCodes(hexCode);
      author = nostrDecode['author'];
      relays = List<String>.from(nostrDecode['relays']);
      kinds = <int>[
        EventKind.LEGACY_VIDEO_HORIZONTAL,
        EventKind.LEGACY_VIDEO_VERTICAL
      ];
    } else {
      special = nostrUri;
      kinds = <int>[EventKind.VIDEO_HORIZONTAL, EventKind.VIDEO_VERTICAL];
    }

    final event = await getForwardedEvent(
      kinds: kinds,
      identifier: special,
      pubkey: author,
      relays: relays,
    );

    if (event == null) {
      BotToastUtils.showError(context.t.videoNotFound.capitalizeFirst());
    } else if (!isUserMuted(event.pubkey) && context.mounted) {
      final VideoModel video = VideoModel.fromEvent(event);

      Navigator.pushNamed(
        context,
        video.kind == EventKind.VIDEO_HORIZONTAL
            ? HorizontalVideoView.routeName
            : VerticalVideoView.routeName,
        arguments: <VideoModel>[video],
      );
    }
  }

  Future<void> _handlePackLink(String uriString) async {
    final uri = Uri.parse(uriString);
    final identifier = uri.queryParameters['d'];
    if (identifier == null || identifier.isEmpty) {
      return;
    }

    final kind = uriString.contains('pack/s')
        ? EventKind.STARTER_PACKS
        : EventKind.MEDIA_PACKS;

    final event = await getForwardedEvent(
      kinds: [kind],
      identifier: identifier,
    );

    if (event == null) {
      BotToastUtils.showError(context.t.eventNotFound);
    } else if (!isUserMuted(event.pubkey) && context.mounted) {
      final pack = PacksModel.fromEvent(event);
      YNavigator.pushPage(
        context,
        (context) => PackFeedView(pack: pack),
      );
    }
  }

  Future<void> handleNostrEntity({
    required String nostrUri,
    required String uriString,
    bool skipDelay = false,
  }) async {
    if (!skipDelay) {
      await Future.delayed(const Duration(seconds: 2));
    }

    if (nostrUri.startsWith('nprofile') || nostrUri.startsWith('npub1')) {
      await _handleProfile(nostrUri);
    } else if (nostrUri.startsWith('note1')) {
      await _handleNote(nostrUri);
    } else if (nostrUri.startsWith('nevent')) {
      await _handleEvent(nostrUri, uriString);
    } else if (nostrUri.startsWith('naddr')) {
      await _handleAddress(nostrUri);
    } else if (nostrUri == 'uncensored-notes') {
      updateIndex(MainViews.uncensoredNotes);
    }
  }

  Future<void> _handleUsername(String username) async {
    final pubkey = await HttpFunctionsRepository.getUsernamePubkey(username);

    if (pubkey == null || pubkey.isEmpty) {
      BotToastUtils.showError(context.t.userCannotBeFound.capitalizeFirst());
      return;
    }

    await _openProfile(pubkey, []);
  }

  Future<void> _handleProfile(String nostrUri) async {
    String pubkey = '';
    List<String> relays = [];

    if (nostrUri.startsWith('nprofile')) {
      final decode = Nip19.decodeShareableEntity(nostrUri);
      pubkey = decode['special'] ?? '';
      relays = List<String>.from(decode['relays'] ?? const []);
    } else {
      pubkey = Nip19.decodePubkey(nostrUri);
    }

    if (pubkey.isEmpty) {
      return;
    }

    await _openProfile(pubkey, relays);
  }

  Future<void> _openProfile(String pubkey, List<String> relays) async {
    if (isUserMuted(pubkey)) {
      return;
    }

    final user = await metadataCubit.getCachedMetadata(pubkey);

    if (user != null && context.mounted) {
      Navigator.pushNamed(
        context,
        ProfileView.routeName,
        arguments: [user.pubkey],
      );
    } else {
      final event = await getForwardedEvent(
        kinds: <int>[EventKind.METADATA],
        pubkey: pubkey,
        relays: relays,
      );

      if (event == null) {
        BotToastUtils.showError(context.t.userCannotBeFound.capitalizeFirst());
      } else {
        final newUser = Metadata.fromEvent(event);

        if (newUser != null && context.mounted) {
          metadataCubit.saveMetadata(newUser);
          Navigator.pushNamed(
            context,
            ProfileView.routeName,
            arguments: [newUser.pubkey],
          );
        }
      }
    }
  }

  Future<void> _handleNote(String nostrUri) async {
    final id = Nip19.decodeNote(nostrUri);
    final event = await getForwardedEvent(
        kinds: <int>[EventKind.TEXT_NOTE, EventKind.COMMENT], identifier: id);

    if (event == null) {
      BotToastUtils.showError(context.t.noteNotFound.capitalizeFirst());
    } else if (!isUserMuted(event.pubkey) && context.mounted) {
      final note = DetailedNoteModel.fromEvent(event);
      Navigator.pushNamed(context, NoteView.routeName, arguments: [note]);
    }
  }

  Future<void> _handleEvent(String nostrUri, String uriString) async {
    final nostrDecode = Nip19.decodeShareableEntity(nostrUri);

    metadataCubit.requestMetadata(nostrDecode['author'] ?? '');

    final ev = await getForwardedEvent(
      kinds: nostrDecode['kind'] != null ? <int>[nostrDecode['kind']] : null,
      identifier: nostrDecode['special'],
      pubkey: nostrDecode['author'],
      relays: nostrDecode['relays'],
    );

    if (ev == null) {
      BotToastUtils.showError(context.t.eventNotFound.capitalizeFirst());
    } else if (!isUserMuted(ev.pubkey) && context.mounted) {
      final event = ExtendedEvent.fromEv(ev);
      if (event.isFlashNews() &&
          uriString.contains('yakihonne.com/uncensored-notes')) {
        final unFlashNews =
            await HttpFunctionsRepository.getUnFlashNews(event.id);
        if (unFlashNews != null) {
          Navigator.pushNamed(
            context,
            UnFlashNewsDetails.routeName,
            arguments: unFlashNews,
          );
        } else {
          BotToastUtils.showError(
            context.t.verifiedNoteNotFound.capitalizeFirst(),
          );
        }
      } else if (event.kind == EventKind.TEXT_NOTE ||
          event.kind == EventKind.COMMENT) {
        final note = DetailedNoteModel.fromEvent(event);
        Navigator.pushNamed(context, NoteView.routeName, arguments: [note]);
      } else if (event.kind == EventKind.PICTURE) {
        lg.i('event.kind == EventKind.PICTURE');
        final picture = PictureModel.fromEvent(event);
        YNavigator.pushPage(
          context,
          (context) => PictureView(
            picture: picture,
          ),
        );
      } else if (event.kind == EventKind.LONG_FORM) {
        final article = Article.fromEvent(event);
        Navigator.pushNamed(context, ArticleView.routeName, arguments: article);
      } else if (event.kind == EventKind.CURATION_ARTICLES ||
          event.kind == EventKind.CURATION_VIDEOS) {
        final curation = Curation.fromEvent(event, '');

        Navigator.pushNamed(
          context,
          CurationView.routeName,
          arguments: curation,
        );
      } else if (event.kind == EventKind.VIDEO_HORIZONTAL ||
          event.kind == EventKind.VIDEO_VERTICAL) {
        final video = VideoModel.fromEvent(event);
        Navigator.pushNamed(
          context,
          video.kind == EventKind.VIDEO_HORIZONTAL
              ? HorizontalVideoView.routeName
              : VerticalVideoView.routeName,
          arguments: [video],
        );
      } else if (event.kind == EventKind.SMART_WIDGET_ENH) {
        final smartWidget = SmartWidget.fromEvent(event);

        YNavigator.pushPage(
          context,
          (context) => SmartWidgetChecker(
            naddr: smartWidget.getScheme(),
            swm: smartWidget,
            viewMode: true,
          ),
        );
      } else {
        // ponytail: unsupported kind used to fall through silently
        BotToastUtils.showError(context.t.eventNotFound.capitalizeFirst());
      }
    }
  }

  Future<void> _handleAddress(String nostrUri) async {
    final community = parseCommunityLink(nostrUri);
    if (community != null) {
      openCommunity(
        context,
        community.groupId,
        inviteCode: community.inviteCode,
      );
      return;
    }

    final Map<String, dynamic> nostrDecode =
        Nip19.decodeShareableEntity(nostrUri);

    if (nostrDecode['special'] == null) {
      BotToastUtils.showError(context.t.eventNotFound.capitalizeFirst());
      return;
    }

    lg.i(nostrDecode);

    metadataCubit.requestMetadata(nostrDecode['author'] ?? '');
    final hexCode = hex.decode(nostrDecode['special']);
    final special = String.fromCharCodes(hexCode);
    final relays = List<String>.from(nostrDecode['relays'] ?? []);

    final event = await getForwardedEvent(
      kinds: nostrDecode['kind'] != null ? <int>[nostrDecode['kind']] : null,
      identifier: special,
      pubkey: nostrDecode['author'],
      relays: relays,
    );

    if (event == null) {
      BotToastUtils.showError(context.t.eventNotFound.capitalizeFirst());
    } else if (!isUserMuted(event.pubkey) && context.mounted) {
      _navigateToContent(event);
    }
  }

  void _navigateToContent(Event event) {
    if (event.kind == EventKind.VIDEO_HORIZONTAL ||
        event.kind == EventKind.VIDEO_VERTICAL) {
      final VideoModel video = VideoModel.fromEvent(event);
      Navigator.pushNamed(
        context,
        video.kind == EventKind.VIDEO_HORIZONTAL
            ? HorizontalVideoView.routeName
            : VerticalVideoView.routeName,
        arguments: <VideoModel>[video],
      );
    } else if (event.kind == EventKind.LONG_FORM) {
      final Article article = Article.fromEvent(event);
      Navigator.pushNamed(context, ArticleView.routeName, arguments: article);
    } else if (event.kind == EventKind.CURATION_ARTICLES ||
        event.kind == EventKind.CURATION_VIDEOS) {
      final Curation curation = Curation.fromEvent(event, '');
      Navigator.pushNamed(context, CurationView.routeName, arguments: curation);
    } else if (event.kind == EventKind.SMART_WIDGET_ENH) {
      final smartWidgetModel = SmartWidget.fromEvent(event);
      Navigator.pushNamed(
        context,
        SmartWidgetChecker.routeName,
        arguments: <Object>[smartWidgetModel.getScheme(), smartWidgetModel],
      );
    } else {
      BotToastUtils.showError(context.t.eventNotRecognized.capitalizeFirst());
    }
  }

  // Event fetching
  Future<Event?> getForwardEvent({
    List<int>? kinds,
    String? identifier,
    String? author,
    List<String>? relays,
  }) async {
    if (identifier != null) {
      final e = await nc.db.loadEventById(
        identifier,
        kinds != null && isReplaceable(kinds.first),
      );

      if (e != null) {
        return e;
      }
    }

    showInformatinMessage(kinds?.first);

    final isIdentifier =
        identifier != null && kinds != null && isReplaceable(kinds.first);

    final ev = await NostrFunctionsRepository.getEventById(
      isIdentifier: isIdentifier,
      author: author,
      eventId: identifier,
      kinds: kinds,
      relays: relays,
    );

    return ev;
  }

  Future<Event?> getForwardedEvent({
    List<int>? kinds,
    String? identifier,
    String? pubkey,
    List<String>? relays,
  }) async {
    final event = await getForwardEvent(
      author: pubkey,
      identifier: identifier,
      kinds: kinds,
      relays: relays,
    );

    if (event != null) {
      return event;
    }

    if (pubkey != null && pubkey.isNotEmpty) {
      final relayList = await nc.getSingleUserRelayList(pubkey);

      if (relayList != null) {
        final set = relayList.reads.length > 2
            ? relayList.reads.sublist(0, 1).toSet()
            : relayList.reads.toSet();

        if (set.isNotEmpty) {
          BotToastUtils.showInformation(
            context.t.fetchingEventUserRelays.capitalizeFirst(),
          );

          return getForwardEvent(
            author: pubkey,
            identifier: identifier,
            kinds: kinds,
            relays: set.toList(),
          );
        }
      }
    }

    return null;
  }

  void showInformatinMessage(int? kind) {
    String message = '';
    switch (kind) {
      case EventKind.LONG_FORM:
        message = context.t.fetchingArticle.capitalizeFirst();
      case EventKind.CURATION_ARTICLES:
        message = context.t.fetchingCuration.capitalizeFirst();
      case EventKind.CURATION_VIDEOS:
        message = context.t.fetchingCuration.capitalizeFirst();
      case EventKind.VIDEO_HORIZONTAL:
        message = context.t.fetchingVideo.capitalizeFirst();
      case EventKind.VIDEO_VERTICAL:
        message = context.t.fetchingVideo.capitalizeFirst();
      case EventKind.SMART_WIDGET_ENH:
        message = context.t.fetchingSmartWidget.capitalizeFirst();
      case EventKind.TEXT_NOTE:
        message = context.t.fetchingNote.capitalizeFirst();
      case EventKind.METADATA:
        message = context.t.fetchingProfile.capitalizeFirst();
      case EventKind.PICTURE:
        message = context.t.fetchingPicture.capitalizeFirst();
      default:
        message = context.t.fetchingEvent.capitalizeFirst();
    }
    BotToastUtils.showInformation(message);
  }

  // State management
  void toggleVideo() {
    if (!isClosed) {
      emit(state.copyWith(isHorizontal: !state.isHorizontal));
    }
  }

  void toggleMyContentShrink() {
    if (!isClosed) {
      emit(state.copyWith(isMyContentShrinked: !state.isMyContentShrinked));
    }
  }

  void updateIndex(MainViews mainView) {
    if (_mainNavigationViews.contains(mainView)) {
      unawaited(
        localDatabaseRepository.setLastMainView(
          state.pubKey,
          mainView.name,
        ),
      );
    }

    _activateMainView(mainView);

    if (!isClosed) {
      emit(state.copyWith(mainView: mainView));
    }
  }

  void _activateMainView(
    MainViews mainView, {
    bool restoreCachedContent = false,
  }) {
    final isLeading = mainView == MainViews.leading;
    final isMedia = mainView == MainViews.media;
    final isArticles = mainView == MainViews.articles;

    leadingCubit.setFeedActive(isLeading);
    mediaCubit.setFeedActive(isMedia);
    discoverCubit.setFeedActive(isArticles);

    if (isLeading) {
      unawaited(
        leadingCubit.ensureInitialized(
          restoreSnapshot: restoreCachedContent,
        ),
      );
    } else if (isMedia) {
      unawaited(
        mediaCubit.ensureInitialized(
          restoreSnapshot: restoreCachedContent,
        ),
      );
    } else if (isArticles) {
      unawaited(
        discoverCubit.ensureInitialized(
          restoreSnapshot: restoreCachedContent,
        ),
      );
    }

    notificationsCubit.setNotificationView(mainView == MainViews.notifications);
    dmsCubit.isDmsView = mainView == MainViews.dms;

    if (mainView == MainViews.notifications) {
      unawaited(
        notificationsCubit.loadHistory(
          restoreSnapshot: restoreCachedContent,
        ),
      );
      if (notificationsCubit.state.index == 5) {
        unawaited(notificationsCubit.fetchPremiumContent());
      }
    }
  }

  void disconnect() {
    settingsCubit.onLogoutTap(settingsCubit.privateKeyIndex!, onPop: () {});
    if (!isClosed) {
      emit(state.copyWith(
        mainView: MainViews.leading,
        pubKey: '',
      ));
    }
  }

  void setDefault() {
    if (!isClosed) {
      final pubkey = currentSigner?.getPublicKey() ?? '';
      unawaited(
        localDatabaseRepository.setLastMainView(
          pubkey,
          MainViews.leading.name,
        ),
      );
      emit(state.copyWith(
        mainView: MainViews.leading,
        pubKey: pubkey,
      ));
    }
  }

  @override
  Future<void> close() async {
    await currentSignerStream.cancel();
    await homeViewSubcription.cancel();
    await connectivityStream.cancel();
    await _deepLinksSub?.cancel();
    await _shareIntentSub?.cancel();
    return super.close();
  }
}
