import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import '../../logic/main_cubit/main_cubit.dart';
import '../../logic/media_cubit/media_cubit.dart';
import '../../models/flash_news_model.dart';
import '../../models/picture_model.dart';
import '../../models/video_model.dart';
import '../../repositories/premium_media.dart';
import '../../routes/navigator.dart';
import '../../utils/utils.dart';
import '../gallery_view/gallery_view.dart';
import '../profile_view/widgets/profile_media.dart';
import '../widgets/adaptive_smart_refresher.dart';
import '../widgets/app_icon.dart';
import '../widgets/classic_footer.dart';
import '../widgets/common_thumbnail.dart';
import '../widgets/content_placeholder.dart';
import '../widgets/empty_list.dart';
import '../widgets/fluid_source_filter_row.dart';
import '../widgets/media_components/picture_view.dart';
import '../widgets/premium_mark.dart';

class MediaView extends StatefulWidget {
  const MediaView(
      {super.key, required this.scrollController, this.barsVisible});

  final ScrollController scrollController;
  final ValueNotifier<bool>? barsVisible;

  @override
  State<MediaView> createState() => _MediaViewState();
}

class _MediaViewState extends State<MediaView> {
  final refreshController = RefreshController();

  void onRefresh() {
    refreshController.resetNoData();
    buildExploreFeed.call(context, false);
    mediaCubit.resetExtra();
    refreshController.refreshCompleted();
  }

  @override
  void dispose() {
    refreshController.dispose();

    super.dispose();
  }

  void buildExploreFeed(BuildContext context, bool isAdding) {
    mediaCubit.buildMediaFeed(
      isAdding: isAdding,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MainCubit, MainState>(
      buildWhen: (previous, current) => previous.mainView != current.mainView,
      builder: (context, mainState) {
        return BlocConsumer<MediaCubit, MediaState>(
          listener: (context, state) {
            if (state.onAddingData == UpdatingState.success) {
              refreshController.loadComplete();
            } else if (state.onAddingData == UpdatingState.idle) {
              refreshController.loadNoData();
            }

            if (!state.onLoading) {
              refreshController.refreshCompleted();
            }
          },
          builder: (context, state) {
            final refresher = Padding(
              padding: EdgeInsets.zero,
              child: AdaptiveSmartRefresher(
                controller: refreshController,
                desktopHasResults: !state.onLoading && state.content.isNotEmpty,
                showDesktopRefresh: !isFluid(),
                scrollController: widget.scrollController,
                enablePullUp: true,
                header: const RefresherClassicHeader(
                  additionalOffset: kDefaultPadding * 3,
                ),
                footer: const RefresherClassicFooter(),
                onLoading: () => buildExploreFeed.call(context, true),
                onRefresh: () => onRefresh(),
                child: CustomScrollView(
                  slivers: [
                    if (isFluid())
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height: fluidFeedTopInset(context),
                        ),
                      ),
                    if (state.onLoading)
                      const SliverToBoxAdapter(
                        child: MediaPlaceholder(),
                      )
                    else if (state.content.isEmpty)
                      SliverToBoxAdapter(
                        child: EmptyList(
                          description: appSettingsManagerCubit
                                      .state.selectedMediaSource.value ==
                                  premiumSource
                              ? context.t.premiumMediaEmpty
                              : context.t.media,
                          icon: FeatureIcons.videoGallery,
                        ),
                      )
                    else
                      MediaGrid(
                        content: state.content,
                        loadVideos: mainState.mainView == MainViews.media,
                      ),
                    if (themeCubit.state.isFluid)
                      SliverPadding(
                        padding: EdgeInsets.only(
                          bottom: kBottomNavigationBarHeight +
                              kDefaultPadding * 2 +
                              MediaQuery.of(context).padding.bottom / 2,
                        ),
                      ),
                  ],
                ),
              ),
            );
            if (!isFluid()) {
              return refresher;
            }
            return Stack(
              children: [
                refresher,
                Positioned(
                  left: kDefaultPadding / 2,
                  right: kDefaultPadding / 2,
                  top: fluidFilterRowTop(context),
                  child: Align(
                    child: ValueListenableBuilder<bool>(
                      valueListenable:
                          widget.barsVisible ?? ValueNotifier(true),
                      builder: (context, visible, child) => IgnorePointer(
                        ignoring: !visible,
                        child: AnimatedSlide(
                          offset: visible ? Offset.zero : const Offset(0, -1),
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                          child: AnimatedOpacity(
                            opacity: visible ? 1 : 0,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                            child: child,
                          ),
                        ),
                      ),
                      child: FluidSourceFilterRow(
                        viewType: ViewDataTypes.media,
                        refreshController: refreshController,
                        onSourceChanged: () =>
                            mediaCubit.buildMediaFeed(isAdding: false),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class MediaGrid extends StatelessWidget {
  const MediaGrid({
    super.key,
    required this.content,
    required this.loadVideos,
  });

  final List<BaseEventModel> content;
  final bool loadVideos;

  @override
  Widget build(BuildContext context) {
    final sortedContent = content;
    final autoPlay =
        nostrRepository.currentAppCustomization?.enableAutoPlay ?? true;

    Widget grid(int columns) {
      final cycle = mediaGridCycle(columns);
      final invertedLargeOffset = mediaGridLargeTileOffset(columns);
      return SliverGrid(
        gridDelegate: SliverQuiltedGridDelegate(
          crossAxisCount: columns,
          mainAxisSpacing: 2,
          crossAxisSpacing: 2,
          repeatPattern: QuiltedGridRepeatPattern.inverted,
          pattern: [
            const QuiltedGridTile(2, 1),
            for (var i = 0; i < columns * 2 - 2; i++)
              const QuiltedGridTile(1, 1),
          ],
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final item = sortedContent.elementAt(index);
            final positionInPattern = index % cycle;
            final isLargeTile = positionInPattern == 0 ||
                positionInPattern == invertedLargeOffset;

            if (item is PictureModel) {
              return PremiumMarkedTile(
                isPremium: item.isPremium,
                child: PictureWidget(item: item),
              );
            }

            final video = item as VideoModel;

            return PremiumMarkedTile(
              isPremium: video.isPremium,
              child: VideoWidget(
                video: video,
                isLargeTile: isLargeTile,
                loadVideos: loadVideos,
                autoPlay: autoPlay,
                itemUrl: item.url,
              ),
            );
          },
          childCount: sortedContent.length,
        ),
      );
    }

    return BlocProvider.value(
      value: nostrRepository.mainCubit,
      child: isDesktopPlatform
          ? SliverLayoutBuilder(
              builder: (context, constraints) => grid(
                desktopMediaGridColumns(constraints.crossAxisExtent),
              ),
            )
          : grid(mediaGridColumns(context)),
    );
  }
}

class VideoWidget extends HookWidget {
  const VideoWidget({
    super.key,
    required this.video,
    required this.isLargeTile,
    required this.loadVideos,
    required this.autoPlay,
    required this.itemUrl,
  });

  final VideoModel video;
  final bool isLargeTile;
  final bool loadVideos;
  final bool autoPlay;
  final String itemUrl;

  @override
  Widget build(BuildContext context) {
    final isDisplayed = useState(!video.contentWarning);

    return GestureDetector(
      onTap: () {
        if (!isDisplayed.value) {
          isDisplayed.value = !isDisplayed.value;
        }
      },
      child: isDisplayed.value
          ? Builder(
              builder: (context) {
                return isLargeTile
                    ? BlocBuilder<MainCubit, MainState>(
                        builder: (context, state) {
                          if (loadVideos) {
                            if (autoPlay) {
                              return FeedVideoPlayer(
                                link: itemUrl,
                                fallbackUrls: video.fallbackUrls,
                                video: video,
                                isTabActive: state.mainView == MainViews.media,
                              );
                            } else {
                              return VideoCard(video: video);
                            }
                          }

                          return const SizedBox();
                        },
                      )
                    : VideoCard(video: video);
              },
            )
          : Container(
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
              ),
              alignment: Alignment.center,
              child: AppIcon(
                FeatureIcons.notVisible,
                size: 25,
                color: Theme.of(context).primaryColorDark,
              ),
            ),
    );
  }
}

class PictureWidget extends HookWidget {
  const PictureWidget({
    super.key,
    required this.item,
  });

  final PictureModel item;

  @override
  Widget build(BuildContext context) {
    final isDisplayed = useState(!item.hasContentWarning);

    return GestureDetector(
      onTap: () {
        if (!isDisplayed.value) {
          isDisplayed.value = true;
          return;
        }

        YNavigator.pushPage(
          context,
          (context) => PictureView(picture: item),
        );
      },
      onLongPress: () {
        if (isDisplayed.value) {
          openGallery(
            source: MapEntry(item.getUrl(), UrlType.image),
            index: 0,
            context: context,
          );
        }
      },
      child: isDisplayed.value
          ? CommonThumbnail(
              image: item.getUrl(),
              radius: 0,
              isRound: false,
            )
          : Container(
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
              ),
              alignment: Alignment.center,
              child: AppIcon(
                FeatureIcons.notVisible,
                size: 25,
                color: Theme.of(context).primaryColorDark,
              ),
            ),
    );
  }
}
