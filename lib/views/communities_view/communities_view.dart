import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:responsive_framework/responsive_framework.dart';

import '../../logic/discover_communities_cubit/discover_communities_cubit.dart';
import '../../repositories/subscriber_communities_repository.dart';
import '../../utils/utils.dart';
import '../widgets/adaptive_smart_refresher.dart';
import '../widgets/classic_footer.dart';
import '../widgets/fluid_scaffold.dart';
import 'widgets/community_common.dart';
import 'widgets/discover_communities_list.dart';
import 'widgets/your_communities_list.dart';

final ValueNotifier<int> communitiesTabIndex = ValueNotifier<int>(0);

class CommunitiesView extends HookWidget {
  const CommunitiesView({
    super.key,
    required this.scrollController,
    required this.barsVisible,
  });

  static const double _maxContentWidth = 720;
  static const double _maxTabsWidth = 400;
  static const double _desktopTabsTop = kDefaultPadding / 1.25;
  static const double _glassTabsPadding = 20;

  final ScrollController scrollController;
  final ValueNotifier<bool> barsVisible;

  @override
  Widget build(BuildContext context) {
    final index = useValueListenable(communitiesTabIndex);
    final tabController = useTabController(
      initialLength: 2,
      initialIndex: communitiesTabIndex.value,
    );
    final refreshController = useMemoized(RefreshController.new);
    final discoverCubit = useMemoized(
      () => DiscoverCommunitiesCubit(
        findForSubscribers: subscriberCommunities.subscriberOnesOf,
      ),
    );
    final isVisible = Visibility.of(context);
    useStream(useMemoized(() => nostrRepository.currentSignerStream));

    useEffect(() => refreshController.dispose, [refreshController]);
    useEffect(() => discoverCubit.close, [discoverCubit]);

    useEffect(() {
      void onTab() {
        if (communitiesTabIndex.value != tabController.index) {
          communitiesTabIndex.value = tabController.index;
        }
      }

      void onIndex() {
        if (tabController.index != communitiesTabIndex.value) {
          tabController.animateTo(communitiesTabIndex.value);
        }
        barsVisible.value = true;
        if (scrollController.hasClients) {
          scrollController.jumpTo(0);
        }
      }

      tabController.addListener(onTab);
      communitiesTabIndex.addListener(onIndex);
      return () {
        tabController.removeListener(onTab);
        communitiesTabIndex.removeListener(onIndex);
      };
    }, [tabController, scrollController, barsVisible]);

    useEffect(() {
      if (isVisible && index == 1) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!discoverCubit.isClosed) {
            discoverCubit.ensureLoaded();
          }
        });
      }
      return null;
    }, [isVisible, index, discoverCubit]);

    Future<void> refresh() async {
      try {
        await (communitiesTabIndex.value == 1
            ? discoverCubit.refresh()
            : communitiesCubit.refresh());
      } finally {
        if (context.mounted) {
          refreshController.refreshCompleted();
        }
      }
    }

    final theme = Theme.of(context);
    final mediaPadding = MediaQuery.paddingOf(context);
    final width = MediaQuery.sizeOf(context).width;
    final side = ResponsiveBreakpoints.of(context).isMobile
        ? kDefaultPadding / 2
        : math.max(kDefaultPadding, (width - _maxContentWidth) / 2);
    final tabs = SizedBox(
      width: math.min(width * 0.8, _maxTabsWidth),
      child: CommunityTabs(
        controller: tabController,
        labels: [context.t.cmYours, context.t.cmDiscover],
      ),
    );

    final list = Material(
      type: MaterialType.transparency,
      child: AdaptiveSmartRefresher(
        controller: refreshController,
        header: const RefresherClassicHeader(),
        onRefresh: refresh,
        showDesktopRefresh: false,
        child: CustomScrollView(
          controller: scrollController,
          slivers: [
            if (isDesktopPlatform)
              const SliverToBoxAdapter(
                child: SizedBox(
                  height: _desktopTabsTop + CommunityTabs.height,
                ),
              )
            else if (isFluid())
              SliverToBoxAdapter(
                child: SizedBox(height: mediaPadding.top + kToolbarHeight),
              )
            else
              SliverToBoxAdapter(
                child: TabBar(
                  controller: tabController,
                  dividerHeight: 0,
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicatorColor: theme.primaryColor,
                  labelStyle: theme.textTheme.bodyMedium!.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  tabs: [
                    Tab(text: context.t.cmYours),
                    Tab(text: context.t.cmDiscover),
                  ],
                ),
              ),
            const SliverToBoxAdapter(
              child: SizedBox(height: kDefaultPadding / 2),
            ),
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: side),
              sliver: index == 1
                  ? DiscoverCommunitiesList(cubit: discoverCubit)
                  : const YourCommunitiesList(),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: isFluid() && !isDesktopPlatform
                    ? fluidBottomBarInset(
                        context,
                        above: CommunityTabs.height + kDefaultPadding,
                      )
                    : kDefaultPadding * 4,
              ),
            ),
          ],
        ),
      ),
    );

    if (isDesktopPlatform) {
      return Stack(
        children: [
          Positioned.fill(child: list),
          Positioned(
            left: kDefaultPadding / 2,
            right: kDefaultPadding / 2,
            top: _desktopTabsTop - (isFluid() ? _glassTabsPadding : 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: kDefaultPadding / 2,
              children: [
                Flexible(child: tabs),
                DesktopRefreshButton(
                  controller: refreshController,
                  compact: true,
                ),
              ],
            ),
          ),
        ],
      );
    }
    if (!isFluid()) {
      return list;
    }

    return Stack(
      children: [
        Positioned.fill(child: list),
        Positioned(
          left: kDefaultPadding / 2,
          right: kDefaultPadding / 2,
          bottom: fluidBottomBarInset(context),
          child: Align(child: tabs),
        ),
      ],
    );
  }
}
