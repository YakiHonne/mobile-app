// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/models/app_shared_settings.dart';
import 'package:nostr_core_enhanced/nostr/nips/nip_033.dart';

import '../../../logic/app_settings_manager_cubit/app_settings_manager_cubit.dart';
import '../../../logic/creator_subscriptions_cubit/creator_subscriptions_cubit.dart';
import '../../../logic/packs_settings_cubit/packs_settings_cubit.dart';
import '../../../logic/relay_info_cubit/relay_info_cubit.dart';
import '../../../models/app_models/diverse_functions.dart';
import '../../../models/packs_model.dart';
import '../../../repositories/premium_media.dart';
import '../../../routes/navigator.dart';
import '../../../utils/utils.dart';
import '../../explore_packs_view/explore_packs_view.dart';
import '../app_icon.dart';
import '../dotted_container.dart';
import '../modal_sheet_container.dart';
import 'dicover_settings_views/relay_settings_view.dart';
import 'dicover_settings_views/set_pack_view.dart';
import 'discover_sources_settings.dart';

class AppSourcesList extends HookWidget {
  const AppSourcesList({
    super.key,
    required this.viewType,
  });

  final ViewDataTypes viewType;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AppSettingsManagerCubit, AppSettingsManagerState>(
      builder: (context, state) {
        final widgets = <Widget>[];

        Widget? getWidget(BaseFeed feed) {
          if ((feed is DiscoverCommunityFeed && !feed.isDisabled()) ||
              (feed is NotesCommunityFeed && !feed.isDisabled()) ||
              (feed is MediaCommunityFeed && !feed.isDisabled())) {
            return CommunityDiscoverList(viewType: viewType);
          }

          return null;
        }

        final sources = viewType == ViewDataTypes.articles
            ? state.discoverSources
            : viewType == ViewDataTypes.notes
                ? state.notesSources
                : state.mediaSources;

        final hasFavorite =
            relayInfoCubit.state.relayFeeds.favoriteRelays.isNotEmpty ||
                relayInfoCubit.state.relayFeeds.events.isNotEmpty;

        for (int i = 0; i < sources.length; i++) {
          final source = sources[i];
          final sourceWidget = getWidget(source);

          if (sourceWidget != null) {
            widgets.add(sourceWidget);
          }
        }

        if (viewType == ViewDataTypes.media) {
          widgets.add(const PremiumDiscoverOption());
        }

        widgets.addAll([
          const Divider(
            height: kDefaultPadding * 2,
            thickness: 0.5,
          ),
          PacksDiscoverList(viewType: viewType)
        ]);

        widgets.addAll([
          const Divider(
            height: kDefaultPadding * 2,
            thickness: 0.5,
          ),
          if (hasFavorite)
            RelaysDiscoverList(viewType: viewType)
          else
            NoRelaysAvailable(
              viewType: viewType,
            ),
        ]);

        return ModalSheetContainer(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: _content(widgets),
        );
      },
    );
  }

  Widget _content(List<Widget> widgets) {
    return AdaptiveDraggableSheet(
      initialChildSize: 0.95,
      minChildSize: 0.60,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) => Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: kDefaultPadding / 2,
        ),
        child: Column(
          children: [
            _contentFeed(context),
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.only(
                  top: kDefaultPadding / 2,
                  bottom: kBottomNavigationBarHeight,
                ),
                children: widgets,
              ),
            ),
          ],
        ),
      ),
    );
  }

  ModalBottomSheetAppbar _contentFeed(BuildContext context) {
    return ModalBottomSheetAppbar(
      title: context.t.contentFeed.capitalizeFirst(),
      isBack: false,
      onSecondClick: () {
        doIfCanSign(
          func: () {
            showAdaptiveModal(
              context,
              builder: (_) {
                return DiscoverSourcesSettings(
                  viewType: viewType,
                );
              },
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            );
          },
          context: context,
        );
      },
      secondIcon: FeatureIcons.settings,
    );
  }
}

class NoRelaysAvailable extends StatelessWidget {
  const NoRelaysAvailable({
    super.key,
    required this.viewType,
  });

  final ViewDataTypes viewType;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: kDefaultPadding / 3,
      children: [
        Text(
          context.t.relaysFeed,
          style: Theme.of(context).textTheme.titleMedium!.copyWith(
                color: Theme.of(context).primaryColor,
                fontWeight: FontWeight.w700,
              ),
        ),
        Container(
          padding: const EdgeInsets.all(kDefaultPadding / 2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(kDefaultPadding / 1.5),
            color: Theme.of(context).cardColor,
            border: Border.all(
              color: Theme.of(context).dividerColor,
              width: 0.5,
            ),
          ),
          width: double.infinity,
          child: Column(
            spacing: kDefaultPadding / 4,
            children: [
              Text(
                context.t.relayFeedListEmpty,
                style: Theme.of(context).textTheme.titleMedium!.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              Text(
                context.t.relayFeedListEmptyDesc,
                style: Theme.of(context).textTheme.labelLarge!.copyWith(
                      color: Theme.of(context).highlightColor,
                    ),
                textAlign: TextAlign.center,
              ),
              TextButton(
                onPressed: () {
                  doIfCanSign(
                    func: () {
                      showAdaptiveModal(
                        context,
                        builder: (_) {
                          return DiscoverSourcesSettings(
                            viewType: viewType,
                          );
                        },
                        backgroundColor:
                            Theme.of(context).scaffoldBackgroundColor,
                      );
                    },
                    context: context,
                  );
                },
                style: TextButton.styleFrom(
                  backgroundBuilder: (_, __, child) => child!,
                  visualDensity: VisualDensity.comfortable,
                ),
                child: Text(
                  context.t.addRelay,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class PacksDiscoverList extends StatelessWidget {
  const PacksDiscoverList({
    super.key,
    required this.viewType,
  });

  final ViewDataTypes viewType;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PacksSettingsCubit, PacksSettingsState>(
      builder: (context, state) {
        return BlocBuilder<AppSettingsManagerCubit, AppSettingsManagerState>(
          builder: (context, aState) {
            List<PacksModel> filteredPacks = [];
            final packs = state.packs.entries;

            if (viewType == ViewDataTypes.media) {
              filteredPacks = packs
                  .where(
                    (p) => state.starterPacks[p.key] == false,
                  )
                  .map((e) => e.value)
                  .toList();
            } else {
              filteredPacks = packs
                  .where(
                    (p) => state.starterPacks[p.key] ?? false,
                  )
                  .map((e) => e.value)
                  .toList();
            }

            final selectedKey = viewType == ViewDataTypes.articles
                ? aState.selectedDiscoverSource.key
                : viewType == ViewDataTypes.notes
                    ? aState.selectedNotesSource.key
                    : aState.selectedMediaSource.key;

            return Column(
              spacing: kDefaultPadding / 3,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  viewType == ViewDataTypes.articles
                      ? context.t.starterPacks
                      : viewType == ViewDataTypes.notes
                          ? context.t.starterPacks
                          : context.t.mediaPacks,
                  style: Theme.of(context).textTheme.titleMedium!.copyWith(
                        color: Theme.of(context).primaryColor,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                if (filteredPacks.isNotEmpty)
                  ...filteredPacks.map(
                    (e) => CompactPackCard(
                      pack: e,
                      isSelected: e.identifier == selectedKey,
                      useIsFluid: true,
                      onTap: () {
                        appSettingsManagerCubit.setSource(
                          source: MapEntry(
                            e.identifier,
                            e,
                          ),
                          viewType: viewType,
                        );

                        YNavigator.pop(context);
                      },
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(kDefaultPadding / 2),
                    decoration: BoxDecoration(
                      borderRadius:
                          BorderRadius.circular(kDefaultPadding / 1.5),
                      color: Theme.of(context).cardColor,
                      border: Border.all(
                        color: Theme.of(context).dividerColor,
                        width: 0.5,
                      ),
                    ),
                    width: double.infinity,
                    child: Column(
                      spacing: kDefaultPadding / 4,
                      children: [
                        Text(
                          context.t.noPacksFound,
                          style:
                              Theme.of(context).textTheme.titleMedium!.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        Text(
                          context.t.noPacksFoundSettingsDesc,
                          style:
                              Theme.of(context).textTheme.labelLarge!.copyWith(
                                    color: Theme.of(context).highlightColor,
                                  ),
                          textAlign: TextAlign.center,
                        ),
                        TextButton(
                          onPressed: () {
                            doIfCanSign(
                              func: () {
                                YNavigator.pushPage(
                                  context,
                                  (context) => const SetPackView(),
                                );
                              },
                              context: context,
                            );
                          },
                          style: TextButton.styleFrom(
                            backgroundBuilder: (_, __, child) => child!,
                            visualDensity: VisualDensity.comfortable,
                          ),
                          child: Text(
                            context.t.addPack,
                          ),
                        ),
                      ],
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

class RelaysDiscoverList extends StatelessWidget {
  const RelaysDiscoverList({
    super.key,
    required this.viewType,
  });

  final ViewDataTypes viewType;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RelayInfoCubit, RelayInfoState>(
      builder: (context, state) {
        return BlocBuilder<AppSettingsManagerCubit, AppSettingsManagerState>(
          builder: (context, aState) {
            final relays = state.relayFeeds.favoriteRelays;
            final relaySets = state.relayFeeds.events;

            final selectedKey = viewType == ViewDataTypes.articles
                ? aState.selectedDiscoverSource.key
                : viewType == ViewDataTypes.notes
                    ? aState.selectedNotesSource.key
                    : aState.selectedMediaSource.key;

            return Column(
              spacing: kDefaultPadding / 3,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.t.favoriteRelaysFeed,
                  style: Theme.of(context).textTheme.titleMedium!.copyWith(
                        color: Theme.of(context).primaryColor,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                if (relaySets.isNotEmpty) ...[
                  Text(
                    context.t.sets,
                    style: Theme.of(context).textTheme.labelLarge!.copyWith(
                          color: Theme.of(context).highlightColor,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  _relaySetList(relaySets, selectedKey, context),
                  const SizedBox(
                    height: kDefaultPadding / 2,
                  ),
                ],
                if (relays.isNotEmpty) ...[
                  Text(
                    context.t.single,
                    style: Theme.of(context).textTheme.labelLarge!.copyWith(
                          color: Theme.of(context).highlightColor,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  _relaysList(relays, selectedKey),
                ],
              ],
            );
          },
        );
      },
    );
  }

  Widget _relaySetList(
    List<EventCoordinates> favoriteRelaySets,
    String selectedKey,
    BuildContext context,
  ) {
    return MediaQuery.removePadding(
      context: context,
      removeBottom: true,
      child: ListView.separated(
        shrinkWrap: true,
        primary: false,
        separatorBuilder: (_, __) => const SizedBox(
          height: kDefaultPadding / 2,
        ),
        itemBuilder: (context, index) {
          final event = favoriteRelaySets[index];
          final relaySet =
              relayInfoCubit.getUpdatedFavoriteRelaySet(event.identifier);

          return RelaySetContainer(
            key: ValueKey(event.identifier + index.toString()),
            relaySet: relaySet,
            isSelected: selectedKey == event.identifier,
            useIsFluid: true,
            onClick: () {
              appSettingsManagerCubit.setSource(
                source: MapEntry(
                  event.identifier,
                  relaySet,
                ),
                viewType: viewType,
              );

              YNavigator.pop(context);
            },
          );
        },
        itemCount: favoriteRelaySets.length,
      ),
    );
  }

  BlocBuilder<AppSettingsManagerCubit, AppSettingsManagerState> _relaysList(
    List<String> relays,
    String selectedKey,
  ) {
    return BlocBuilder<AppSettingsManagerCubit, AppSettingsManagerState>(
      builder: (context, state) {
        return MediaQuery.removePadding(
          context: context,
          removeBottom: true,
          child: ListView.separated(
            shrinkWrap: true,
            primary: false,
            separatorBuilder: (_, __) => const SizedBox(
              height: kDefaultPadding / 2,
            ),
            itemBuilder: (context, index) {
              final r = relays[index];

              return _relayContainer(r, selectedKey, context);
            },
            itemCount: relays.length,
          ),
        );
      },
    );
  }

  RelayContainer _relayContainer(
    String r,
    String selectedKey,
    BuildContext context,
  ) {
    return RelayContainer(
      url: r,
      isSelected: selectedKey == r,
      useIsFluid: true,
      onShareRelay: () {
        showAdaptiveModal(
          context,
          dialogHeight: 620,
          builder: (_) {
            return ShareRelayFeed(
              relay: r,
              viewType: viewType,
            );
          },
        );
      },
      onClick: () {
        appSettingsManagerCubit.setSource(
          source: MapEntry(
            r,
            r,
          ),
          viewType: viewType,
        );

        YNavigator.pop(context);
      },
    );
  }
}

class CommunityDiscoverList extends StatelessWidget {
  const CommunityDiscoverList({super.key, required this.viewType});

  final ViewDataTypes viewType;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AppSettingsManagerCubit, AppSettingsManagerState>(
      builder: (context, state) {
        final communityFeed = viewType == ViewDataTypes.articles
            ? state.discoverCommunity.entries.toList().toList().where(
                  (element) => element.value.enabled,
                )
            : viewType == ViewDataTypes.notes
                ? state.notesCommunity.entries.toList().where(
                      (element) => element.value.enabled,
                    )
                : state.mediaCommunity.entries.toList().where(
                      (element) => element.value.enabled,
                    );

        String selectedKey = '';
        final selectedSource = viewType == ViewDataTypes.articles
            ? state.selectedDiscoverSource
            : viewType == ViewDataTypes.notes
                ? state.selectedNotesSource
                : state.selectedMediaSource;

        if (selectedSource.value is String) {
          selectedKey = selectedSource.value;
        } else {
          selectedKey = selectedSource.key;
        }

        return Column(
          spacing: kDefaultPadding / 3,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.t.communityFeed,
              style: Theme.of(context).textTheme.titleMedium!.copyWith(
                    color: Theme.of(context).primaryColor,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            _communityOptions(communityFeed, selectedKey, context),
          ],
        );
      },
    );
  }

  Column _communityOptions(
    Iterable<MapEntry<String, CommunityFeedOption>> communityFeed,
    String selectedKey,
    BuildContext context,
  ) {
    return Column(
      spacing: kDefaultPadding / 3,
      children: communityFeed
          .map(
            (communityOption) => CommunityOptionContainer(
              communityOption: communityOption,
              isSelected: communityOption.value.name == selectedKey,
              useIsFluid: true,
              onClick: () {
                appSettingsManagerCubit.setSource(
                  source: MapEntry(
                    communityOption.key,
                    communityOption.value.name,
                  ),
                  viewType: viewType,
                );

                YNavigator.pop(context);
              },
            ),
          )
          .toList(),
    );
  }
}

class PremiumDiscoverOption extends HookWidget {
  const PremiumDiscoverOption({super.key});

  @override
  Widget build(BuildContext context) {
    useEffect(
      () {
        if (canSign()) {
          unawaited(Future.microtask(creatorSubscriptionsCubit.fetch));
        }
        return null;
      },
      const [],
    );

    return BlocBuilder<CreatorSubscriptionsCubit, CreatorSubscriptionsState>(
      bloc: creatorSubscriptionsCubit,
      builder: (context, state) {
        final isSelected =
            appSettingsManagerCubit.state.selectedMediaSource.value ==
                premiumSource;
        if (!isSelected && !state.subscriptions.any((s) => s.isActive)) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.only(top: kDefaultPadding / 3),
          child: CommunityOptionContainer(
            communityOption: MapEntry(
              premiumSource,
              CommunityFeedOption(
                name: premiumSource,
                enabled: true,
                index: 0,
                id: premiumSource,
              ),
            ),
            isSelected: isSelected,
            useIsFluid: true,
            onClick: () {
              appSettingsManagerCubit.setSource(
                source: const MapEntry(premiumSource, premiumSource),
                viewType: ViewDataTypes.media,
              );
              YNavigator.pop(context);
            },
          ),
        );
      },
    );
  }
}

class CommunityOptionContainer extends StatelessWidget {
  const CommunityOptionContainer({
    super.key,
    required this.communityOption,
    required this.isSelected,
    this.onClick,
    this.useIsFluid = false,
  });

  final MapEntry<String, CommunityFeedOption> communityOption;
  final bool isSelected;
  final Function()? onClick;
  final bool useIsFluid;

  @override
  Widget build(BuildContext context) {
    return Container(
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
      child: GestureDetector(
        onTap: onClick,
        behavior: HitTestBehavior.translucent,
        child: Row(
          spacing: kDefaultPadding / 2,
          children: [
            _image(context),
            Expanded(
              child: Text(
                getSourceName(
                  name: communityOption.value.name,
                  context: context,
                ).capitalizeFirst(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Container _image(BuildContext context) {
    return Container(
      height: 40,
      width: 40,
      decoration: BoxDecoration(
        color: !isSelected
            ? Theme.of(context).cardColor
            : Theme.of(context).scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(
          kDefaultPadding / 2,
        ),
      ),
      alignment: Alignment.center,
      child: AppIcon(
        getSourceIcon(communityOption.value.name),
        size: 25,
        color: Theme.of(context).primaryColorDark,
      ),
    );
  }
}

IconData getSourceIcon(String name) {
  if (name == SOURCE_GLOBAL) {
    return FeatureIcons.globe;
  } else if (name == SOURCE_NETWORK) {
    return FeatureIcons.note;
  } else if (name == SOURCE_TOP) {
    return FeatureIcons.unStats;
  } else if (name == SOURCE_RECENT) {
    return FeatureIcons.recent;
  } else if (name == SOURCE_RECENT_WITH_REPLIES) {
    return FeatureIcons.recentWithReplies;
  } else if (name == SOURCE_TRENDING) {
    return FeatureIcons.trending;
  } else if (name == SOURCE_PAID) {
    return FeatureIcons.sats;
  } else if (name == SOURCE_NIP84_HIGHLIGHTS) {
    return LucideIcons.highlighter;
  } else if (name == SOURCE_WIDGETS) {
    return FeatureIcons.smartWidget;
  } else if (name == premiumSource) {
    return LucideIcons.crown;
  }

  return FeatureIcons.globe;
}

String getSourceName({required String name, BuildContext? context}) {
  final ctx = context ?? gc;

  if (name == SOURCE_GLOBAL) {
    return ctx.t.global;
  } else if (name == SOURCE_NETWORK) {
    return ctx.t.fromNetwork;
  } else if (name == SOURCE_TOP) {
    return ctx.t.top;
  } else if (name == SOURCE_RECENT) {
    return ctx.t.recent;
  } else if (name == SOURCE_TRENDING) {
    return ctx.t.trending;
  } else if (name == SOURCE_RECENT_WITH_REPLIES) {
    return ctx.t.recentWithReplies;
  } else if (name == SOURCE_PAID) {
    return ctx.t.paid;
  } else if (name == SOURCE_NIP84_HIGHLIGHTS) {
    return ctx.t.highlights;
  } else if (name == SOURCE_WIDGETS) {
    return ctx.t.widgets;
  } else if (name == premiumSource) {
    return ctx.t.premium;
  }

  return name;
}
