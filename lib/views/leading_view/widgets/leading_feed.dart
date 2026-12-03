import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../../common/nostr_features/profile_status.dart';
import '../../../logic/leading_cubit/leading_cubit.dart';
import '../../../logic/theme_cubit/theme_cubit.dart';
import '../../../models/detailed_note_model.dart';
import '../../../utils/utils.dart';
import '../../main_view/desktop/desktop_density.dart';
import '../../widgets/fluid_content_card.dart';
import '../../widgets/note_stats.dart';
import '../../widgets/suggestions_box/multi_suggestion_box.dart';
import 'paid_note_ad_card.dart';

class LeadingFeed extends StatelessWidget {
  const LeadingFeed({super.key});

  @override
  Widget build(BuildContext context) {
    final isTablet = deviceIsTablet;
    final useSingleColumn =
        nostrRepository.currentAppCustomization?.useSingleColumnFeed ?? false;

    return BlocBuilder<LeadingCubit, LeadingState>(
      builder: (context, state) {
        if (isDesktopPlatform && !useSingleColumn) {
          return DesktopPaneSliverGridBuilder(
            maxColumns: 3,
            builder: (context, columns) =>
                _gridItems(context, state, columns: columns),
          );
        }
        if (isTablet && !useSingleColumn) {
          return _gridItems(context, state);
        } else {
          return _listItems(context, state);
        }
      },
    );
  }

  SliverPadding _listItems(BuildContext context, LeadingState state) {
    final adGap = subscriptionCubit.isBasic ? 15 : 7;
    return SliverPadding(
      padding: const EdgeInsets.all(kDefaultPadding / 2),
      sliver: SliverList.separated(
        itemCount: state.content.length,
        separatorBuilder: (context, index) {
          if (!isDesktopPlatform &&
              index >= suggestionLeadingSeparatorCount - 3 &&
              index < suggestionLeadingSeparatorCount * 6) {
            _scheduleLeadingSuggestions(context);
          }
          if (!subscriptionCubit.isPremium && index >= adGap - 4) {
            _schedulePaidNoteAds(context);
          }

          if (!isDesktopPlatform &&
              index > 0 &&
              index % suggestionLeadingSeparatorCount == 0 &&
              index < suggestionLeadingSeparatorCount * 6) {
            return MultiSuggestionBox(
              index: index ~/ suggestionLeadingSeparatorCount,
              isLeading: true,
            );
          }

          if (!subscriptionCubit.isPremium &&
              state.paidNoteAds.isNotEmpty &&
              index > 0 &&
              index % adGap == 0) {
            final ad = context.read<LeadingCubit>().paidNoteAdForIndex(index);
            if (ad != null) {
              return PaidNoteAdCard(event: ad);
            }
          }

          return BlocBuilder<ThemeCubit, ThemeState>(
            buildWhen: (previous, current) =>
                previous.fluidCards != current.fluidCards,
            builder: (context, state) {
              return (isDesktopPlatform || useFluidCards())
                  ? SizedBox(
                      height: isDesktopPlatform
                          ? DesktopDensityScope.of(context).gap / 2
                          : kDefaultPadding / 2,
                    )
                  : const Divider(
                      thickness: 0.3,
                      height: kDefaultPadding * 1.5,
                    );
            },
          );
        },
        itemBuilder: (context, index) {
          _prefetchStatuses(state.content, index);
          final event = state.content[index];

          Widget child;

          if (event.kind == EventKind.REPOST) {
            child = RepostNoteContainer(
              key: PageStorageKey<String>('item_${event.id}'),
              event: event,
              isExtended: true,
              onMuteActionSuccess: (pubkey, status) {
                if (status) {
                  context.read<LeadingCubit>().onRemoveMutedContent(pubkey);
                }
              },
            );
          } else {
            try {
              child = DetailedNoteContainer(
                key: PageStorageKey<String>('item_${event.id}'),
                note: DetailedNoteModel.fromEvent(event),
                isMain: false,
                isExtended: true,
                addLine: false,
                enableReply: true,
                shouldConsiderHiddenReply: true,
                onMuteActionSuccess: (pubkey, status) {
                  if (status) {
                    context.read<LeadingCubit>().onRemoveMutedContent(pubkey);
                  }
                },
              );
            } catch (e, stack) {
              lg.i(stack);
              return const SizedBox();
            }
          }

          return FluidContentCard(desktopContainer: true, child: child);
        },
      ),
    );
  }

  SliverPadding _gridItems(BuildContext context, LeadingState state,
      {int? columns}) {
    final adGap = subscriptionCubit.isBasic ? 15 : 7;
    final showAds =
        !subscriptionCubit.isPremium && state.paidNoteAds.isNotEmpty;

    // Interleave paid note ads into the flat content list so grid mode gets
    // the same tier-based pacing as list mode (no separator slot in a grid).
    final cells = <_GridCell>[];
    for (var i = 0; i < state.content.length; i++) {
      cells.add(_GridCell.content(state.content[i]));
      if (showAds && (i + 1) % adGap == 0) {
        final ad = context.read<LeadingCubit>().paidNoteAdForIndex(i);
        if (ad != null) {
          cells.add(_GridCell.ad(ad));
        }
      }
    }

    return SliverPadding(
      padding: const EdgeInsets.all(kDefaultPadding / 2),
      sliver: SliverMasonryGrid.count(
        crossAxisCount: columns ?? feedGridColumns(context),
        itemBuilder: (context, index) {
          if (!subscriptionCubit.isPremium && index >= adGap - 4) {
            _schedulePaidNoteAds(context);
          }

          _prefetchStatuses(cells.map((cell) => cell.event), index);
          final cell = cells[index];
          final event = cell.event;

          if (cell.isAd) {
            return PaidNoteAdCard(event: event);
          }

          return FluidContentCard(
            desktopContainer: true,
            child: event.kind == EventKind.REPOST
                ? RepostNoteContainer(
                    key: PageStorageKey<String>('item_${event.id}'),
                    isExtended: true,
                    event: event,
                  )
                : DetailedNoteContainer(
                    key: PageStorageKey<String>('item_${event.id}'),
                    note: DetailedNoteModel.fromEvent(event),
                    isMain: false,
                    addLine: false,
                    enableReply: true,
                    isExtended: true,
                    shouldConsiderHiddenReply: true,
                  ),
          );
        },
        childCount: cells.length,
        crossAxisSpacing: isDesktopPlatform
            ? DesktopDensityScope.of(context).gap
            : kDefaultPadding,
        mainAxisSpacing: isDesktopPlatform
            ? DesktopDensityScope.of(context).gap
            : kDefaultPadding,
      ),
    );
  }

  void _scheduleLeadingSuggestions(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) {
        suggestionsBoxCubit.initLeading();
      }
    });
  }

  void _schedulePaidNoteAds(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) {
        unawaited(context.read<LeadingCubit>().ensurePaidNoteAdsLoaded());
      }
    });
  }

  void _prefetchStatuses(Iterable<Event> events, int index) {
    const pageSize = 24;
    if (index % pageSize != 0) {
      return;
    }
    for (final event in events.skip(index).take(pageSize)) {
      profileStatuses.load(event.pubkey);
    }
  }
}

class _GridCell {
  const _GridCell.content(this.event) : isAd = false;
  const _GridCell.ad(this.event) : isAd = true;

  final Event event;
  final bool isAd;
}
