import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:responsive_framework/responsive_framework.dart';

import '../../logic/communities_cubit/communities_cubit.dart';
import '../../logic/discover_cubit/discover_cubit.dart';
import '../../logic/dms_cubit/dms_cubit.dart';
import '../../logic/leading_cubit/leading_cubit.dart';
import '../../logic/main_cubit/main_cubit.dart';
import '../../logic/media_cubit/media_cubit.dart';
import '../../logic/notifications_cubit/notifications_cubit.dart';
import '../../logic/theme_cubit/theme_cubit.dart';
import '../../main.dart' show AppConstants;
import '../../models/app_models/diverse_functions.dart';
import '../../repositories/localdatabase_repository.dart' show prefs;
import '../../routes/navigator.dart';
import '../../utils/app_cycle.dart';
import '../../utils/utils.dart';
import '../add_content_view/add_content_view.dart';
import '../add_content_view/add_media_view.dart';
import '../communities_view/communities_view.dart';
import '../communities_view/create_community_page.dart';
import '../discover_view/discover_view.dart' as discover;
import '../discover_view/discover_view.dart' hide LeadingNewContentBox;
import '../dm_view/dm_view.dart';
import '../leading_view/leading_view.dart';
import '../media_view/media_view.dart';
import '../notifications_view/notifications_view.dart';
import '../smart_widgets_view/smart_widgets_search.dart';
import '../wallet_cashu_view/cashu_view.dart';
import '../wallet_view/wallet_view.dart';
import '../widgets/app_icon.dart';
import '../widgets/fluid_blur_container.dart';
import '../widgets/fluid_scaffold.dart';
import 'desktop/desktop_compact_content.dart';
import 'desktop/desktop_density.dart';
import 'desktop/desktop_dm_routing.dart' as dm_routing;
import 'desktop/desktop_dm_workspace.dart';
import 'desktop/desktop_now_playing.dart';
import 'desktop/desktop_pane_split.dart';
import 'widgets/bottom_navigation_bar.dart';
import 'widgets/desktop_sidebar.dart';
import 'widgets/detail_pane.dart';
import 'widgets/drawer_view.dart';
import 'widgets/feature_tour.dart';
import 'widgets/flip_to_share_wrapper.dart';
import 'widgets/main_view_appbar.dart';

class MultiSafeScrollController extends ScrollController {
  MultiSafeScrollController({super.initialScrollOffset});

  @override
  ScrollPosition get position =>
      positions.length <= 1 ? super.position : positions.last;
}

const _kCollapsedPillInset = kGlassNavCollapsedPillWidth + kDefaultPadding / 2;

const _kDrawerAnimation = Duration(milliseconds: 246);

const _kScrollTopFadeDuration = Duration(milliseconds: 180);

Widget _fadeInTab(Widget child) {
  return TweenAnimationBuilder<double>(
    tween: Tween(begin: 0.0, end: 1.0),
    duration: const Duration(milliseconds: 250),
    curve: Curves.easeOut,
    builder: (context, opacity, child) => Opacity(
      opacity: opacity,
      child: child,
    ),
    child: child,
  );
}

final indexMap = {
  MainViews.leading: 0,
  MainViews.media: 1,
  MainViews.wallet: 2,
  MainViews.dms: 3,
  MainViews.notifications: 4,
  MainViews.smartWidgets: 5,
  MainViews.articles: 6,
  MainViews.communities: 7,
};

@visibleForTesting
const mainScrollStorageKeys = [
  'leading',
  'media',
  'wallet',
  'dms',
  'notifications',
  'smartWidgets',
  'articles',
  'communities',
];

class MainView extends HookWidget {
  const MainView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) {
        YakihonneCycle(buildContext: context);

        nostrRepository.mainCubit = MainCubit(context: context);

        WidgetsBinding.instance.addPostFrameCallback((_) {
          singleEventCubit.flushPendingPushNotification();
        });

        return nostrRepository.mainCubit;
      },
      child: const FlipToShareWrapper(
        child: MainViewContent(),
      ),
    );
  }
}

class MainViewContent extends HookWidget {
  const MainViewContent({super.key});

  @override
  Widget build(BuildContext context) {
    final mainState = context.watch<MainCubit>().state;
    final density = useMemoized(
      () => isDesktopPlatform ? DesktopDensityController(prefs) : null,
    );
    useEffect(() => density?.dispose, [density]);
    final resumeOwner = mainState.pubKey;
    final selectedConversation = useMemoized(
      () => ValueNotifier<String?>(null),
      [resumeOwner],
    );
    useEffect(() {
      if (!isDesktopPlatform) {
        return selectedConversation.dispose;
      }
      void openConversation(String pubkey) {
        selectedConversation.value = pubkey;
        context.read<MainCubit>().updateIndex(MainViews.dms);
      }

      dm_routing.openDesktopConversation = openConversation;
      return () {
        if (identical(dm_routing.openDesktopConversation, openConversation)) {
          dm_routing.openDesktopConversation = null;
        }
        selectedConversation.dispose();
      };
    }, [selectedConversation]);
    useEffect(() {
      if (isDesktopPlatform) {
        videoControllerManagerCubit
            .clearDesktopVideoForAccount(currentSigner?.getPublicKey());
      }
      return null;
    }, [resumeOwner]);
    final mainScrollControllers = useMemoized(
      () => [
        for (final key in mainScrollStorageKeys)
          MultiSafeScrollController(
            initialScrollOffset:
                localDatabaseRepository.getMainViewScrollPosition(
              resumeOwner,
              key,
            ),
          ),
      ],
      [resumeOwner],
    );

    useEffect(() {
      return () {
        for (final controller in mainScrollControllers) {
          controller.dispose();
        }
      };
    }, [mainScrollControllers]);

    final barsVisible = useState(true);
    // Drives the fade-out/jump/fade-in used to "scroll" to top from deep in
    // a feed. 0 = fully visible, 1 = faded out.
    final scrollTopFade = useAnimationController(
      duration: _kScrollTopFadeDuration,
    );
    // Published by the glass nav bar so the new-content pill can drop into the
    // gap between the collapsed tab pill and the "+" pill.
    final navCollapsed = useState(false);
    final isGlass = context.watch<ThemeCubit>().state.isFluid;

    // The tour pins these on screen while it measures its targets.
    useEffect(() {
      mainBarsVisible = barsVisible;
      return () => mainBarsVisible = null;
    }, [barsVisible]);

    // Read current view index at hook level (outside BlocBuilder)
    final currentIndex = indexMap[mainState.mainView] ?? 0;
    final lifecycleState = useAppLifecycleState();
    final appIsResumed =
        lifecycleState == null || lifecycleState == AppLifecycleState.resumed;

    final scrollSaveTimers = useMemoized(
      () => List<Timer?>.filled(mainScrollControllers.length, null),
      [mainScrollControllers],
    );

    void saveScrollPosition(int index, {bool immediately = false}) {
      if (index != currentIndex) {
        return;
      }

      final controller = mainScrollControllers[index];
      if (!controller.hasClients) {
        return;
      }

      final offset = controller.position.pixels;
      if (!offset.isFinite) {
        return;
      }

      scrollSaveTimers[index]?.cancel();
      if (immediately) {
        unawaited(
          localDatabaseRepository.setMainViewScrollPosition(
            resumeOwner,
            mainScrollStorageKeys[index],
            offset < 0 ? 0 : offset,
          ),
        );
      } else {
        scrollSaveTimers[index] = Timer(
          const Duration(milliseconds: 300),
          () => unawaited(
            localDatabaseRepository.setMainViewScrollPosition(
              resumeOwner,
              mainScrollStorageKeys[index],
              offset < 0 ? 0 : offset,
            ),
          ),
        );
      }
    }

    useEffect(() {
      final listeners = <VoidCallback>[];
      for (var index = 0; index < mainScrollControllers.length; index++) {
        final currentIndex = index;
        void listener() => saveScrollPosition(currentIndex);
        listeners.add(listener);
        mainScrollControllers[index].addListener(listener);
      }

      return () {
        for (var index = 0; index < mainScrollControllers.length; index++) {
          mainScrollControllers[index].removeListener(listeners[index]);
          scrollSaveTimers[index]?.cancel();
        }
      };
    }, [mainScrollControllers, resumeOwner, currentIndex]);

    useEffect(() {
      if (lifecycleState == AppLifecycleState.inactive ||
          lifecycleState == AppLifecycleState.paused ||
          lifecycleState == AppLifecycleState.hidden) {
        saveScrollPosition(currentIndex, immediately: true);
      }
      return null;
    }, [lifecycleState, resumeOwner, currentIndex]);

    final savedScrollOffsets = useMemoized(
      () => [
        for (final key in mainScrollStorageKeys)
          localDatabaseRepository.getMainViewScrollPosition(resumeOwner, key),
      ],
      [resumeOwner],
    );
    final previousScrollTab = useRef(currentIndex);

    useEffect(() {
      if (previousScrollTab.value != currentIndex) {
        previousScrollTab.value = currentIndex;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          saveScrollPosition(currentIndex, immediately: true);
        });
      }
      return null;
    }, [currentIndex, resumeOwner]);

    final visitedTabs = useState<Set<int>>({currentIndex});
    final isFirstVisit = !visitedTabs.value.contains(currentIndex);
    final effectiveVisitedTabs =
        isFirstVisit ? {...visitedTabs.value, currentIndex} : visitedTabs.value;

    final settledGlassIndex = useState(currentIndex);
    final smartWidgetsReady = useState(false);

    useEffect(() {
      leadingCubit.setAppResumed(appIsResumed);
      mediaCubit.setAppResumed(appIsResumed);
      discoverCubit.setAppResumed(appIsResumed);
      return null;
    }, [appIsResumed]);

    useEffect(() {
      return () {
        leadingCubit.setFeedActive(false);
        mediaCubit.setFeedActive(false);
        discoverCubit.setFeedActive(false);
      };
    }, const []);

    useEffect(() {
      if (isFirstVisit) {
        visitedTabs.value = effectiveVisitedTabs;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          settledGlassIndex.value = currentIndex;
        });
      } else {
        settledGlassIndex.value = currentIndex;
      }

      leadingCubit.setFeedActive(currentIndex == indexMap[MainViews.leading]);
      mediaCubit.setFeedActive(currentIndex == indexMap[MainViews.media]);
      discoverCubit.setFeedActive(currentIndex == indexMap[MainViews.articles]);

      return null;
    }, [currentIndex]);

    // Scroll listener — valid here since we're inside a HookWidget.build
    useEffect(() {
      // Desktop's chrome is docked, so there is nothing to hide on scroll —
      // and a mouse wheel would make it twitch.
      if (!isGlass || isDesktopPlatform) {
        return null;
      }
      final safeIndex = currentIndex.clamp(0, mainScrollControllers.length - 1);
      final controller = mainScrollControllers[safeIndex];

      void listener() {
        // Not `hasClients`: that still passes with two attached scrollables,
        // and `position` throws "Too many elements" on those.
        if (controller.positions.length != 1) {
          return;
        }
        final dir = controller.position.userScrollDirection;
        if (dir == ScrollDirection.reverse && barsVisible.value) {
          barsVisible.value = false;
        } else if (dir == ScrollDirection.forward && !barsVisible.value) {
          barsVisible.value = true;
        }
      }

      controller.addListener(listener);
      barsVisible.value = true;
      return () => controller.removeListener(listener);
    }, [currentIndex, isGlass]);

    return BlocBuilder<MainCubit, MainState>(
      buildWhen: (previous, current) =>
          previous.isConnected != current.isConnected ||
          previous.mainView != current.mainView,
      builder: (context, state) {
        final currentIndex = indexMap[state.mainView] ?? 0;
        final isGlass = context.read<ThemeCubit>().state.isFluid;

        Future<void> onScrollTop() async {
          // Re-tapping the active tab (or the app bar) also brings the bars —
          // and with them the source-filter row — back if a scroll hid them.
          barsVisible.value = true;
          final controller = mainScrollControllers[currentIndex];
          if (!controller.hasClients || controller.offset == 0.0) {
            return;
          }

          // No smooth scroll at all: any visible scroll motion reads as
          // sloppy from deep in a feed, so fade out, snap to top, fade back
          // in instead of animating the scroll offset.
          await scrollTopFade.forward();
          if (controller.hasClients) {
            controller.jumpTo(0.0);
          }
          await scrollTopFade.reverse();
        }

        final showFab = state.mainView == MainViews.leading ||
            state.mainView == MainViews.media ||
            state.mainView == MainViews.communities;

        final body = FadeTransition(
          opacity: Tween<double>(begin: 1, end: 0).animate(scrollTopFade),
          child: SafeArea(
            top: !isGlass,
            bottom: !isGlass,
            child: IndexedStack(
              index: currentIndex,
              children: [
                if (effectiveVisitedTabs.contains(0))
                  BlocBuilder<LeadingCubit, LeadingState>(
                    builder: (context, feedState) => _ResumeMainScrollPosition(
                      key: ValueKey('leading-${mainState.pubKey}'),
                      controller: mainScrollControllers[0],
                      savedOffset: savedScrollOffsets[0],
                      isReady: !feedState.onContentLoading,
                      child: LeadingView(
                        key: const PageStorageKey('leading'),
                        scrollController: mainScrollControllers[0],
                        barsVisible: barsVisible,
                      ),
                    ),
                  )
                else
                  const SizedBox.shrink(),
                if (effectiveVisitedTabs.contains(1))
                  _fadeInTab(
                    BlocBuilder<MediaCubit, MediaState>(
                      builder: (context, feedState) =>
                          _ResumeMainScrollPosition(
                        key: ValueKey('media-${mainState.pubKey}'),
                        controller: mainScrollControllers[1],
                        savedOffset: savedScrollOffsets[1],
                        isReady: !feedState.onLoading,
                        child: _BackToHome(
                          isActive: state.mainView == MainViews.media,
                          child: MediaView(
                            key: const PageStorageKey('media'),
                            scrollController: mainScrollControllers[1],
                            barsVisible: barsVisible,
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  const SizedBox.shrink(),
                if (effectiveVisitedTabs.contains(2))
                  _fadeInTab(
                    BlocBuilder<MainCubit, MainState>(
                      builder: (context, state) => isDesktopPlatform
                          ? DesktopCompactContent(child: _walletWidget(state))
                          : _walletWidget(state),
                    ),
                  )
                else
                  const SizedBox.shrink(),
                if (effectiveVisitedTabs.contains(3))
                  _fadeInTab(
                    BlocBuilder<DmsCubit, DmsState>(
                      builder: (context, dmsState) => _ResumeMainScrollPosition(
                        key: ValueKey('dms-${mainState.pubKey}'),
                        controller: mainScrollControllers[3],
                        savedOffset: savedScrollOffsets[3],
                        isReady: dmsState.dmDataState == DmDataState.enabled &&
                            !dmsState.isLoadingHistory &&
                            (dmsState.dmSessionDetails.isNotEmpty ||
                                savedScrollOffsets[3] <= 0),
                        child: isDesktopPlatform
                            ? DesktopDmWorkspace(
                                selected: selectedConversation,
                                list: DmsView(
                                  key: const PageStorageKey('dms'),
                                  scrollController: mainScrollControllers[3],
                                ),
                              )
                            : DmsView(
                                key: const PageStorageKey('dms'),
                                scrollController: mainScrollControllers[3],
                              ),
                      ),
                    ),
                  )
                else
                  const SizedBox.shrink(),
                if (effectiveVisitedTabs.contains(4))
                  _fadeInTab(
                    BlocBuilder<NotificationsCubit, NotificationsState>(
                      builder: (context, notificationState) =>
                          _ResumeMainScrollPosition(
                        key: ValueKey('notifications-${mainState.pubKey}'),
                        controller: mainScrollControllers[4],
                        savedOffset: savedScrollOffsets[4],
                        isReady: notificationState.index == 5
                            ? !notificationState.isPremiumLoading &&
                                (notificationState.premiumEvents.isNotEmpty ||
                                    savedScrollOffsets[4] <= 0)
                            : !notificationState.isLoading &&
                                (notificationState.events.isNotEmpty ||
                                    savedScrollOffsets[4] <= 0),
                        child: isDesktopPlatform
                            ? DesktopCompactContent(
                                child: NotificationsView(
                                  key: const PageStorageKey('notifications'),
                                  barsVisible: barsVisible,
                                  scrollController: mainScrollControllers[4],
                                ),
                              )
                            : NotificationsView(
                                key: const PageStorageKey('notifications'),
                                barsVisible: barsVisible,
                                scrollController: mainScrollControllers[4],
                              ),
                      ),
                    ),
                  )
                else
                  const SizedBox.shrink(),
                if (effectiveVisitedTabs.contains(5))
                  _fadeInTab(
                    _ResumeMainScrollPosition(
                      key: ValueKey('smartwidgets-${mainState.pubKey}'),
                      controller: mainScrollControllers[5],
                      savedOffset: savedScrollOffsets[5],
                      isReady: smartWidgetsReady.value,
                      child: SmartWidgetsSearch(
                        key: const PageStorageKey('smartwidgets'),
                        scrollController: mainScrollControllers[5],
                        onReadyChanged: (ready) {
                          if (smartWidgetsReady.value != ready) {
                            smartWidgetsReady.value = ready;
                          }
                        },
                      ),
                    ),
                  )
                else
                  const SizedBox.shrink(),
                if (effectiveVisitedTabs.contains(6))
                  _fadeInTab(
                    BlocBuilder<DiscoverCubit, DiscoverState>(
                      builder: (context, feedState) =>
                          _ResumeMainScrollPosition(
                        key: ValueKey('articles-${mainState.pubKey}'),
                        controller: mainScrollControllers[6],
                        savedOffset: savedScrollOffsets[6],
                        isReady: !feedState.onLoading,
                        child: DiscoverView(
                          key: const PageStorageKey('discover'),
                          barsVisible: barsVisible,
                          scrollController: mainScrollControllers[6],
                        ),
                      ),
                    ),
                  )
                else
                  const SizedBox.shrink(),
                if (effectiveVisitedTabs.contains(7))
                  _fadeInTab(
                    BlocBuilder<CommunitiesCubit, CommunitiesState>(
                      bloc: communitiesCubit,
                      builder: (context, communitiesState) =>
                          _ResumeMainScrollPosition(
                        key: ValueKey('communities-${mainState.pubKey}'),
                        controller: mainScrollControllers[7],
                        savedOffset: savedScrollOffsets[7],
                        isReady: !communitiesState.isLoading &&
                            communitiesState.communities.isNotEmpty,
                        child: _BackToHome(
                          isActive: state.mainView == MainViews.communities,
                          child: CommunitiesView(
                            key: const PageStorageKey('communities'),
                            scrollController: mainScrollControllers[7],
                            barsVisible: barsVisible,
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  const SizedBox.shrink(),
              ],
            ),
          ),
        );

        // Desktop shell: a floating glass rail replaces the bottom nav and the
        // hamburger drawer at once, and the content column is capped so the
        // feed keeps a readable measure on a wide monitor. The 7 IndexedStack
        // views are untouched.
        if (isDesktopPlatform) {
          return DesktopDensityScope(
            controller: density!,
            child: Scaffold(
              // The rail and the content panel both begin below the titlebar
              // strip, which the glass background shows through. removePadding
              // stops the SafeAreas inside from reserving it a second time.
              body: Padding(
                padding: EdgeInsets.only(top: kMacTitlebarInset),
                child: MediaQuery.removePadding(
                  context: context,
                  removeTop: true,
                  child: Row(
                    children: [
                      DesktopSidebar(
                        onScrollTop: onScrollTop,
                        compact: MediaQuery.of(context).size.width <
                            kSidebarCollapseWidth,
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(
                            top: kDefaultPadding / 1.5,
                            bottom: kDefaultPadding / 1.5,
                            right: kDefaultPadding / 1.5,
                          ),
                          // Same floating glass surface as the rail, filling the
                          // space the rail leaves.
                          child: DesktopContentArea(
                            player: const DesktopNowPlayingBar(),
                            content: FluidBlurContainer(
                              sigma: 20,
                              borderRadius: kDesktopWorkspaceRadius,
                              child: DesktopPaneSplit(
                                preferences: prefs,
                                label: context.t.desktopResizePanes,
                                mainBuilder: (feedWidth) => _PanelScope(
                                  width: feedWidth,
                                  child: Stack(
                                    children: [
                                      body,
                                      Positioned(
                                        left: 0,
                                        right: 0,
                                        bottom: kDefaultPadding,
                                        child: _FluidNewContentOverlay(
                                          key: ValueKey(state.mainView),
                                          mainView: state.mainView,
                                          scrollController:
                                              mainScrollControllers[
                                                  currentIndex.clamp(
                                                      0,
                                                      mainScrollControllers
                                                              .length -
                                                          1)],
                                          barsVisible: barsVisible,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                sideBuilder: (paneWidth) => _PanelScope(
                                  width: paneWidth,
                                  child: const DetailPane(),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        final glassScrollController = mainScrollControllers[
            settledGlassIndex.value.clamp(0, mainScrollControllers.length - 1)];

        final glassBody = MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(platformBrightness: Theme.of(context).brightness),
          child: GlassContentAwareScope(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            child: GlassScaffold(
              // Sampling off: the edge fade repaints the scaffold colour
              // directly instead of a captured texture frozen at the old
              // theme, so it tracks theme changes immediately.
              enableBackgroundSampling: false,
              bottomEdgeFade: true,
              topEdgeFade: true,
              contentAwareBrightness: true,
              // The main tabs do not host text inputs. Keeping the shell at
              // its full height prevents an IME inset from leaving a blank
              // keyboard-sized area on Android builds that report it late.
              resizeToAvoidBottomInset: false,
              bottomBarHeight: kBottomNavigationBarHeight + kDefaultPadding / 2,
              appBar: FluidMainViewAppBar(
                isConnected: state.isConnected,
                scrollControllers: mainScrollControllers,
                onClicked: onScrollTop,
              ),
              bottomBar: Center(
                child: ConstrainedBox(
                  constraints:
                      const BoxConstraints(maxWidth: kMaxBottomBarWidth),
                  child: LiquidGlassBottomNavigationBar(
                    key: TourKeys.navBar,
                    onClicked: onScrollTop,
                    scrollController: glassScrollController,
                    isCollapsed: navCollapsed,
                  ),
                ),
              ),
              bodyOverlays: [
                // New content pill. Expanded it floats above the nav bar;
                // collapsed it drops to bar level and insets either side so
                // it sits in the gap between the tab pill and the "+".
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  left: navCollapsed.value ? _kCollapsedPillInset : 0,
                  right: navCollapsed.value ? _kCollapsedPillInset : 0,
                  bottom: _newContentPillBottom(
                    context,
                    collapsed: navCollapsed.value,
                  ),
                  // Capped and centered like the bar itself, so the collapsed
                  // pill still lands in the gap between the tab pill and the
                  // "+" instead of drifting into a tablet's empty gutter.
                  child: Center(
                    child: ConstrainedBox(
                      constraints:
                          const BoxConstraints(maxWidth: kMaxBottomBarWidth),
                      child: _FluidNewContentOverlay(
                        key: ValueKey(state.mainView),
                        mainView: state.mainView,
                        scrollController: glassScrollController,
                        barsVisible: barsVisible,
                      ),
                    ),
                  ),
                ),
              ],
              body: body,
            ),
          ),
        );

        return isGlass
            ? ValueListenableBuilder<bool>(
                valueListenable: mainDrawerOpen,
                builder: (context, drawerOpen, _) => PopScope(
                  canPop: !drawerOpen,
                  onPopInvokedWithResult: (didPop, _) {
                    if (!didPop) {
                      mainDrawerOpen.value = false;
                    }
                  },
                  child: Stack(
                    children: [
                      // Drawer sits behind the body; the body slides right to
                      // reveal it. The drawer itself eases in with a light
                      // zoom + slide, and reverses on close.
                      Align(
                        alignment: Alignment.centerLeft,
                        child: AnimatedSlide(
                          duration: _kDrawerAnimation,
                          curve: Curves.fastOutSlowIn,
                          offset: Offset(drawerOpen ? 0 : -0.15, 0),
                          child: AnimatedScale(
                            duration: _kDrawerAnimation,
                            curve: Curves.fastOutSlowIn,
                            alignment: Alignment.centerLeft,
                            scale: drawerOpen ? 1 : 0.92,
                            child: AnimatedOpacity(
                              duration: _kDrawerAnimation,
                              opacity: drawerOpen ? 1 : 0,
                              child: const MainViewDrawer(),
                            ),
                          ),
                        ),
                      ),
                      AnimatedSlide(
                        duration: _kDrawerAnimation,
                        curve: Curves.fastOutSlowIn,
                        offset: Offset(
                          drawerOpen
                              ? kMainDrawerWidth /
                                  MediaQuery.sizeOf(context).width
                              : 0,
                          0,
                        ),
                        child: Stack(
                          children: [
                            glassBody,
                            // Scrim: dims (or in dark mode, lifts) the pushed
                            // body, and takes the tap that closes the drawer.
                            Positioned.fill(
                              child: IgnorePointer(
                                ignoring: !drawerOpen,
                                child: AnimatedOpacity(
                                  duration: _kDrawerAnimation,
                                  curve: Curves.fastOutSlowIn,
                                  opacity: drawerOpen ? 1 : 0,
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => mainDrawerOpen.value = false,
                                    child: ColoredBox(
                                      color: Theme.of(context)
                                          .scaffoldBackgroundColor
                                          .withValues(alpha: 0.5),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : Scaffold(
                key: mainScaffoldKey,
                // Text entry lives in pushed pages and sheets, which handle
                // their own insets. Do not resize the persistent main shell.
                resizeToAvoidBottomInset: false,
                bottomNavigationBar:
                    MainViewBottomNavigationBar(onClicked: onScrollTop),
                floatingActionButton: showFab
                    ? _createContent(context, state.mainView)
                    : const SizedBox(),
                appBar: MainViewAppBar(
                  isConnected: state.isConnected,
                  scrollControllers: mainScrollControllers,
                  onClicked: onScrollTop,
                ),
                drawer: const MainViewDrawer(),
                onDrawerChanged: (isOpened) {
                  if (isOpened && canSign()) {
                    unawaited(walletManagerCubit.ensureBtcInFiat());
                    if (state.isCashuWallet) {
                      unawaited(cashuWalletManagerCubit.ensureInitialized());
                    }
                  }
                },
                body: body,
              );
      },
    );
  }

  Widget _walletWidget(MainState state) {
    if (state.isCashuWallet) {
      return const CashuWalletView(
        key: PageStorageKey('cashu'),
      );
    } else {
      return InternalWalletsView(
        key: const PageStorageKey('wallet'),
      );
    }
  }

  double _newContentPillBottom(BuildContext context,
      {required bool collapsed}) {
    if (collapsed) {
      final safeBottom = defaultTargetPlatform == TargetPlatform.android
          ? MediaQuery.of(context).padding.bottom
          : 0.0;
      return safeBottom + kDefaultPadding;
    }
    return fluidBottomBarInset(context, above: kDefaultPadding / 2);
  }

  RepaintBoundary _createContent(BuildContext context, MainViews mainView) {
    final isMedia = mainView == MainViews.media;

    return RepaintBoundary(
      child: GestureDetector(
        key: TourKeys.create,
        onLongPress: () {
          doIfCanSign(
            func: () {
              HapticFeedback.mediumImpact();

              final addContent = AddContentView(
                contentType: AppContentType.values.firstWhere(
                  (e) =>
                      e.name ==
                      nostrRepository
                          .currentAppCustomization?.writingContentType,
                  orElse: () => AppContentType.note,
                ),
              );

              final addMedia = AddMediaView();

              YNavigator.pushPage(
                context,
                (_) => isMedia ? addMedia : addContent,
              );
            },
            context: context,
          );
        },
        child: FloatingActionButton(
          backgroundColor: Theme.of(context).primaryColor,
          shape: const CircleBorder(),
          heroTag: 'content_creation',
          child: AppIcon(
            isMedia ? FeatureIcons.mediaAdd : FeatureIcons.addRaw,
            size: isMedia ? 25 : 22,
            color: kWhite,
          ),
          onPressed: () {
            if (mainView == MainViews.communities) {
              HapticFeedback.mediumImpact();
              openCreateCommunity(context);
              return;
            }
            doIfCanSign(
              func: () {
                HapticFeedback.mediumImpact();
                HapticFeedback.mediumImpact();

                final addContent = AddContentView();

                final addMedia = AddMediaView();

                YNavigator.pushPage(
                  context,
                  (_) => isMedia ? addMedia : addContent,
                );
              },
              context: context,
            );
          },
        ),
      ),
    );
  }
}

class _BackToHome extends StatelessWidget {
  const _BackToHome({required this.isActive, required this.child});

  final bool isActive;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (isDesktopPlatform) {
      return child;
    }
    return PopScope(
      canPop: !isActive,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && isActive) {
          nostrRepository.mainCubit.updateIndex(MainViews.leading);
        }
      },
      child: child,
    );
  }
}

class _PanelScope extends StatelessWidget {
  const _PanelScope({
    required this.width,
    required this.child,
  });

  final double width;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);

    return MediaQuery(
      data: mq.copyWith(size: Size(width, mq.size.height)),
      child: ResponsiveBreakpoints.builder(
        breakpoints: AppConstants.responsiveBreakpoints,
        child: child,
      ),
    );
  }
}

class _ResumeMainScrollPosition extends HookWidget {
  const _ResumeMainScrollPosition({
    super.key,
    required this.controller,
    required this.savedOffset,
    required this.isReady,
    required this.child,
  });

  final ScrollController controller;
  final double savedOffset;
  final bool isReady;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final restored = useState(false);

    useEffect(() {
      if (!isReady || savedOffset <= 0 || restored.value) {
        return null;
      }

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!controller.hasClients || restored.value) {
          return;
        }

        final position = controller.position;
        if (position.userScrollDirection != ScrollDirection.idle) {
          return;
        }

        controller.jumpTo(
          savedOffset.clamp(position.minScrollExtent, position.maxScrollExtent),
        );
        restored.value = true;
      });
      return null;
    }, [isReady, savedOffset, controller]);

    return child;
  }
}

class _FluidNewContentOverlay extends HookWidget {
  const _FluidNewContentOverlay({
    super.key,
    required this.mainView,
    required this.scrollController,
    required this.barsVisible,
  });

  final MainViews mainView;
  final ScrollController scrollController;
  final ValueNotifier<bool> barsVisible;

  @override
  Widget build(BuildContext context) {
    if (mainView == MainViews.leading) {
      final isShowing = useState(leadingCubit.state.extraContent.isNotEmpty);

      return BlocConsumer<LeadingCubit, LeadingState>(
        listenWhen: (p, c) => p.extraContent != c.extraContent,
        listener: (context, state) {
          isShowing.value = state.extraContent.isNotEmpty;
        },
        builder: (context, state) {
          return LeadingNewContentBox(
            extraContent: state.extraContent,
            isShowing: isShowing,
            onClicked: () {
              barsVisible.value = true;
              leadingCubit.appendExtra(() {
                scrollController.jumpTo(0);
              });
            },
          );
        },
      );
    }

    if (mainView == MainViews.media) {
      final isShowing = useState(mediaCubit.state.extraContent.isNotEmpty);

      return BlocConsumer<MediaCubit, MediaState>(
        listenWhen: (p, c) => p.extraContent != c.extraContent,
        listener: (context, state) {
          isShowing.value = state.extraContent.isNotEmpty;
        },
        builder: (context, state) {
          return discover.LeadingNewContentBox(
            extraContent: state.extraContent,
            isShowing: isShowing,
            onClicked: () {
              barsVisible.value = true;
              mediaCubit.appendExtra();
              scrollController.jumpTo(0);
            },
          );
        },
      );
    }

    if (mainView == MainViews.articles) {
      final isShowing = useState(discoverCubit.state.extraContent.isNotEmpty);

      return BlocConsumer<DiscoverCubit, DiscoverState>(
        listenWhen: (p, c) => p.extraContent != c.extraContent,
        listener: (context, state) {
          isShowing.value = state.extraContent.isNotEmpty;
        },
        builder: (context, state) {
          return discover.LeadingNewContentBox(
            extraContent: state.extraContent,
            isShowing: isShowing,
            onClicked: () {
              barsVisible.value = true;
              discoverCubit.appendExtra();
            },
          );
        },
      );
    }

    return const SizedBox.shrink();
  }
}
