import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:pull_down_button/pull_down_button.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:responsive_framework/responsive_framework.dart';

import '../../logic/explore_packs_cubit/explore_packs_cubit.dart';
import '../../models/packs_model.dart';
import '../../routes/navigator.dart';
import '../../utils/utils.dart';
import '../explore_relays_view/explore_relays_view.dart';
import '../profile_view/widgets/profile_fast_access.dart';
import '../widgets/adaptive_smart_refresher.dart';
import '../widgets/app_icon.dart';
import '../widgets/classic_footer.dart';
import '../widgets/common_thumbnail.dart';
import '../widgets/content_manager/dicover_settings_views/relay_settings_view.dart';
import '../widgets/custom_icon_buttons.dart';
import '../widgets/empty_list.dart';
import '../widgets/fluid_blur_container.dart';
import '../widgets/fluid_pull_down_button.dart';
import '../widgets/fluid_scaffold.dart';
import '../widgets/tag_container.dart';
import 'widget/pack_feed_view.dart';
import 'widget/pack_info_view.dart';

class ExplorePacksView extends StatefulWidget {
  const ExplorePacksView({super.key});

  @override
  State<ExplorePacksView> createState() => _ExplorePacksViewState();
}

class _ExplorePacksViewState extends State<ExplorePacksView> {
  final refreshController = RefreshController();
  final scrollController = ScrollController();
  ExploreTab selectedTab = ExploreTab.starterPacks;

  bool get isStarterPack => selectedTab == ExploreTab.starterPacks;

  void onTabSelected(BuildContext context, ExploreTab tab) {
    setState(() => selectedTab = tab);
    if (tab != ExploreTab.relayOrbits) {
      context.read<ExplorePacksCubit>().getPacks(isStarterPack: isStarterPack);
    }
  }

  void onRefresh({required Function onInit}) {
    refreshController.resetNoData();
    onInit.call();
    refreshController.refreshCompleted();
  }

  @override
  void dispose() {
    refreshController.dispose();
    scrollController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = ResponsiveBreakpoints.of(context).largerThan(MOBILE);

    return BlocProvider(
      create: (context) => ExplorePacksCubit(),
      child: FluidScaffold(
        title: context.t.explore.capitalizeFirst(),
        body: Builder(builder: (context) {
          final tabs = ExploreTabs(
            selected: selectedTab,
            onSelected: (tab) => onTabSelected(context, tab),
          );

          if (selectedTab == ExploreTab.relayOrbits) {
            return ExploreRelaysView(header: tabs);
          }

          final state = context.watch<ExplorePacksCubit>().state;
          return Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: kDefaultPadding / 2),
            child: AdaptiveSmartRefresher(
              desktopHasResults: !state.isLoading && state.packs.isNotEmpty,
              controller: refreshController,
              enablePullUp: true,
              scrollController: scrollController,
              header: MaterialClassicHeader(
                color: Theme.of(context).primaryColor,
                offset: fluidScaffoldTopInset(context),
              ),
              footer: const RefresherClassicFooter(),
              onLoading: () => context
                  .read<ExplorePacksCubit>()
                  .getPacks(isAdding: true, isStarterPack: isStarterPack),
              onRefresh: () => onRefresh(
                onInit: () => context
                    .read<ExplorePacksCubit>()
                    .getPacks(isStarterPack: isStarterPack),
              ),
              child: BlocBuilder<ExplorePacksCubit, ExplorePacksState>(
                builder: (context, state) {
                  return CustomScrollView(
                    slivers: [
                      tabs,
                      if (state.isLoading)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.all(kDefaultPadding * 2),
                            child: SpinKitCircle(
                              color: Theme.of(context).primaryColor,
                              size: 30,
                            ),
                          ),
                        )
                      else if (state.packs.isEmpty)
                        SliverToBoxAdapter(
                          child: EmptyList(
                            description: context.t.noPacksFoundDesc,
                            title: context.t.noPacksFound,
                            icon: FeatureIcons.search,
                          ),
                        )
                      else if (isDesktopPlatform)
                        DesktopPaneSliverGridBuilder(
                          builder: (context, columns) =>
                              buildMasonryGrid(state.packs, columns: columns),
                        )
                      else if (isTablet)
                        buildMasonryGrid(state.packs)
                      else
                        buildSliverList(state.packs)
                    ],
                  );
                },
              ),
            ),
          );
        }),
      ),
    );
  }

  SliverMasonryGrid buildMasonryGrid(List<PacksModel> packs,
      {int columns = 2}) {
    return SliverMasonryGrid.count(
      crossAxisCount: columns,
      mainAxisSpacing: kDefaultPadding / 2,
      crossAxisSpacing: kDefaultPadding / 2,
      itemBuilder: (context, index) {
        final pack = packs[index];
        return PackCard(pack: pack, enableBrowse: true);
      },
      childCount: packs.length,
    );
  }

  SliverList buildSliverList(List<PacksModel> packs) {
    return SliverList.separated(
      separatorBuilder: (context, index) => const SizedBox(
        height: kDefaultPadding / 4,
      ),
      itemBuilder: (context, index) {
        final pack = packs[index];
        return PackCard(pack: pack, enableBrowse: true);
      },
      itemCount: packs.length,
    );
  }
}

class PackCard extends HookWidget {
  const PackCard({
    super.key,
    required this.pack,
    required this.enableBrowse,
    this.hasActions = false,
    this.onEdit,
    this.onDelete,
  });

  final PacksModel pack;
  final bool enableBrowse;
  final bool hasActions;
  final Function()? onEdit;
  final Function()? onDelete;

  @override
  Widget build(BuildContext context) {
    final column = Column(
      children: [
        _packHeader(context),
        const Divider(
          thickness: 0.5,
        ),
        _packFollows(),
        if (enableBrowse) ...[
          const Divider(
            thickness: 0.5,
          ),
          _browsePack(context),
        ]
      ],
    );

    return GestureDetector(
      onTap: hasActions
          ? null
          : () {
              showAdaptiveModal(
                context,
                dialogHeight: 620,
                builder: (_) {
                  return PackInfoView(
                    pack: pack,
                  );
                },
                backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              );
            },
      child: isFluid()
          ? FluidCardContainer(
              borderRadius: 15,
              child: column,
            )
          : Container(
              padding: const EdgeInsets.all(kDefaultPadding / 2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(
                  kDefaultPadding / 2,
                ),
                color: Theme.of(context).cardColor,
                border: Border.all(
                  color: Theme.of(context).dividerColor,
                  width: 0.5,
                ),
              ),
              child: column,
            ),
    );
  }

  GestureDetector _browsePack(BuildContext context) {
    return GestureDetector(
      onTap: () {
        YNavigator.pushPage(
          context,
          (_) => BlocProvider.value(
            value: context.read<ExplorePacksCubit>(),
            child: PackFeedView(pack: pack),
          ),
        );
      },
      behavior: HitTestBehavior.translucent,
      child: SizedBox(
        child: Row(
          spacing: kDefaultPadding / 4,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              context.t.browsePack,
              style: Theme.of(context).textTheme.labelLarge!.copyWith(
                    color: Theme.of(context).primaryColorDark,
                  ),
            ),
            AppIcon(
              FeatureIcons.shareExternal,
              size: 15,
              color: Theme.of(context).primaryColorDark,
            ),
          ],
        ),
      ),
    );
  }

  Widget _packFollows() {
    return CommonUsersRow(
      commonPubkeys: pack.pubkeys,
      useOthers: true,
    );
  }

  Row _packHeader(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CommonThumbnail(
          // ponytail: cap so 10% of a tablet's width doesn't become a huge avatar
          image: pack.image,
          width: 10.w.clamp(0.0, 56.0),
          height: 10.w.clamp(0.0, 56.0),
          radius: kDefaultPadding / 2,
          isRound: true,
        ),
        const SizedBox(
          width: kDefaultPadding / 2,
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                pack.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                pack.description.isNotEmpty
                    ? pack.description
                    : context.t.noDescription,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium!.copyWith(
                      color: Theme.of(context).highlightColor,
                    ),
              ),
            ],
          ),
        ),
        const SizedBox(
          width: kDefaultPadding / 4,
        ),
        if (hasActions) _buildActions(context) else _buildExpandButton(context),
      ],
    );
  }

  Widget _buildActions(BuildContext context) {
    return FluidPullDownButton(
      animationBuilder: (context, state, child) {
        return child;
      },
      routeTheme: PullDownMenuRouteTheme(
        backgroundColor: Theme.of(context).cardColor,
      ),
      itemBuilder: (context) {
        final textStyle = Theme.of(context).textTheme.labelLarge;

        return [
          PullDownMenuItem(
            onTap: onEdit,
            title: context.t.edit.capitalizeFirst(),
            itemTheme: PullDownMenuItemTheme(
              textStyle: textStyle,
            ),
            iconWidget: AppIcon(
              FeatureIcons.editArticle,
              color: Theme.of(context).primaryColorDark,
            ),
          ),
          PullDownMenuItem(
            onTap: onDelete,
            isDestructive: true,
            title: context.t.delete.capitalizeFirst(),
            itemTheme: PullDownMenuItemTheme(
              textStyle: textStyle,
            ),
            iconWidget: const AppIcon(
              FeatureIcons.trash,
              color: kRed,
            ),
          ),
        ];
      },
      buttonBuilder: (context, open) => CustomIconButton(
        onClicked: open,
        icon: FeatureIcons.more,
        size: 20,
        backgroundColor: Theme.of(context).cardColor,
      ),
    );
  }

  Container _buildExpandButton(BuildContext context) {
    return Container(
      width: 30,
      height: 30,
      padding: const EdgeInsets.all(kDefaultPadding / 3),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(
          kDefaultPadding / 2,
        ),
        border: Border.all(
          color: Theme.of(context).dividerColor,
          width: 0.5,
        ),
      ),
      child: RotatedBox(
        quarterTurns: 4,
        child: AppIcon(
          FeatureIcons.arrowRight,
          size: 17,
          color: Theme.of(context).highlightColor,
        ),
      ),
    );
  }
}

class CompactPackCard extends StatelessWidget {
  const CompactPackCard({
    super.key,
    required this.pack,
    required this.isSelected,
    required this.onTap,
    this.useIsFluid = false,
  });

  final PacksModel pack;
  final bool isSelected;
  final Function() onTap;
  final bool useIsFluid;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.translucent,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(kDefaultPadding / 2),
          color: isSelected
              ? Theme.of(context).cardColor
              : useIsFluid && isFluid()
                  ? kTransparent
                  : Theme.of(context).scaffoldBackgroundColor,
          border: isSelected
              ? Border.all(
                  color: Theme.of(context).dividerColor,
                  width: 0.5,
                )
              : null,
        ),
        padding: EdgeInsets.symmetric(
          horizontal: kDefaultPadding / 3,
          vertical: isSelected ? kDefaultPadding / 3 : 0,
        ),
        child: Row(
          children: [
            CommonThumbnail(
              image: pack.image,
              width: 10.w.clamp(0.0, 56.0),
              height: 10.w.clamp(0.0, 56.0),
              radius: kDefaultPadding / 2,
              isRound: true,
            ),
            const SizedBox(
              width: kDefaultPadding / 2,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pack.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    pack.description.isNotEmpty
                        ? pack.description
                        : context.t.noDescription,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium!.copyWith(
                          color: Theme.of(context).highlightColor,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(
              width: kDefaultPadding / 4,
            ),
            CustomIconButton(
              onClicked: () {
                showAdaptiveModal(
                  context,
                  dialogHeight: 620,
                  builder: (_) {
                    return SharePackFeed(pack: pack);
                  },
                  backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                );
              },
              icon: FeatureIcons.shareExternal,
              size: 17,
              vd: -4,
              backgroundColor: kTransparent,
            ),
          ],
        ),
      ),
    );
  }
}

class NoPacksAvailable extends StatelessWidget {
  const NoPacksAvailable({super.key, required this.viewType});

  final ViewDataTypes viewType;

  @override
  Widget build(BuildContext context) {
    return EmptyList(
      title: context.t.noPacksFound,
      description: context.t.noPacksFoundDesc,
      icon: FeatureIcons.search,
    );
  }
}

enum ExploreTab { starterPacks, mediaPacks, relayOrbits }

class ExploreTabs extends StatelessWidget {
  const ExploreTabs({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final ExploreTab selected;
  final ValueChanged<ExploreTab> onSelected;

  @override
  Widget build(BuildContext context) {
    final titles = {
      ExploreTab.starterPacks: context.t.starterPacks,
      ExploreTab.mediaPacks: context.t.mediaPacks,
      ExploreTab.relayOrbits: context.t.relayOrbits,
    };

    // ponytail: the scaffold inset lives inside the bar instead of in a
    // preceding SliverPadding — a floating bar always returns to the viewport
    // top, so anything above it would leave the tabs under the glass app bar.
    final topInset = fluidScaffoldTopInset(context);

    return SliverAppBar(
      leading: const SizedBox.shrink(),
      automaticallyImplyLeading: false,
      leadingWidth: 0,
      titleSpacing: 0,
      floating: true,
      primary: false,
      toolbarHeight: topInset + 46,
      title: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(height: topInset),
          Container(
            color: Theme.of(context).scaffoldBackgroundColor,
            padding: const EdgeInsets.symmetric(vertical: kDefaultPadding / 4),
            child: SizedBox(
              height: 36,
              width: double.infinity,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                separatorBuilder: (context, index) => const SizedBox(
                  width: kDefaultPadding / 4,
                ),
                itemBuilder: (context, index) {
                  final tab = ExploreTab.values[index];

                  return TagContainer(
                    title: titles[tab]!.capitalizeFirst(),
                    isActive: selected == tab,
                    style: Theme.of(context).textTheme.labelLarge,
                    onClick: () {
                      onSelected(tab);
                      HapticFeedback.lightImpact();
                    },
                  );
                },
                itemCount: ExploreTab.values.length,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
