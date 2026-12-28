import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pull_down_button/pull_down_button.dart';

import '../../../logic/suggestion_box_cubit/suggestions_box_cubit.dart';
import '../../../models/app_models/diverse_functions.dart';
import '../../../utils/utils.dart';
import '../../main_view/desktop/desktop_density.dart';
import '../app_icon.dart';
import '../fluid_pull_down_button.dart';
import 'donations.dart';
import 'interests.dart';
import 'related_content.dart';
import 'share.dart';
import 'trending_users_24.dart';

class MultiSuggestionBox extends StatelessWidget {
  const MultiSuggestionBox({
    super.key,
    this.tag,
    required this.index,
    required this.isLeading,
    this.desktopPane = false,
  });

  final String? tag;
  final int index;
  final bool isLeading;
  final bool desktopPane;

  @override
  Widget build(BuildContext context) {
    const divider = Divider(
      thickness: 0.3,
      height: kDefaultPadding * 1.5,
    );

    return BlocBuilder<SuggestionsBoxCubit, SuggestionsBoxState>(
      builder: (context, state) {
        if (shouldSkip(state)) {
          return desktopPane ? const SizedBox.shrink() : divider;
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!desktopPane) divider,
            Padding(
              padding: EdgeInsets.symmetric(
                  horizontal: desktopPane ? kDefaultPadding : 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      getTitle(context),
                      style: (desktopPane
                              ? Theme.of(context).textTheme.titleMedium!
                              : Theme.of(context).textTheme.titleLarge!)
                          .copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (!desktopPane && index != 4 && index != 5)
                    _pulldownButton(context),
                ],
              ),
            ),
            SizedBox(
              height: desktopPane
                  ? DesktopDensityScope.of(context).sectionHeadingGap
                  : kDefaultPadding / 2,
            ),
            if (desktopPane && index != 1)
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: kDefaultPadding),
                child: getAttachedWidget(),
              )
            else
              getAttachedWidget(),
            SizedBox(
                height: desktopPane
                    ? DesktopDensityScope.of(context).sectionGap
                    : kDefaultPadding / 2),
            if (!desktopPane) divider,
          ],
        );
      },
    );
  }

  FluidPullDownButton _pulldownButton(BuildContext context) {
    return FluidPullDownButton(
      animationBuilder: (context, state, child) {
        return child;
      },
      routeTheme: PullDownMenuRouteTheme(
        backgroundColor: Theme.of(context).cardColor,
      ),
      itemBuilder: (context) {
        return [
          PullDownMenuItem(
            title: context.t.hideSuggestions.capitalizeFirst(),
            onTap: hideSuggestedBox,
            itemTheme: PullDownMenuItemTheme(
              textStyle: Theme.of(context).textTheme.labelMedium,
            ),
            iconWidget: AppIcon(
              FeatureIcons.notVisible,
              color: Theme.of(context).primaryColorDark,
            ),
          ),
        ];
      },
      buttonBuilder: (context, showMenu) => RotatedBox(
        quarterTurns: 1,
        child: IconButton(
          onPressed: showMenu,
          padding: EdgeInsets.zero,
          style: IconButton.styleFrom(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            visualDensity: const VisualDensity(
              horizontal: -4,
              vertical: -4,
            ),
            padding: EdgeInsets.zero,
          ),
          icon: Icon(
            LucideIcons.moreVertical,
            color: Theme.of(context).primaryColorDark,
            size: 18,
          ),
        ),
      ),
    );
  }

  void hideSuggestedBox() {
    final currentIndex = index - 1;

    if (currentIndex == 0) {
      nostrRepository.hideTrendingUsers();
    } else if (currentIndex == 1) {
      nostrRepository.hideRelatedContent();
    } else if (currentIndex == 2) {
      nostrRepository.hideInterests();
    } else if (currentIndex == 3) {
      nostrRepository.hideDonations();
    } else if (currentIndex == 4) {
      nostrRepository.hideShare();
    }
  }

  Widget getAttachedWidget() {
    final currentIndex = index - 1;

    if (currentIndex == 0) {
      return SuggestedTrendingUsers24(desktopPane: desktopPane);
    } else if (currentIndex == 1) {
      return SuggestedRelatedContent(isLeading: isLeading);
    } else if (currentIndex == 2) {
      return const SuggestedInterests();
    } else if (currentIndex == 3) {
      return const SuggestedDonations();
    } else {
      return const SuggestedShare();
    }
  }

  bool shouldSkip(SuggestionsBoxState state) {
    final currentIndex = index - 1;
    final c = nostrRepository.currentAppCustomization;

    if (currentIndex == 3 && !supportUsEnabled) {
      return true;
    }

    if (desktopPane) {
      return _isEmpty(state) || (currentIndex >= 3 && !canSign());
    }

    if (currentIndex == 0) {
      return state.trendingUsers24.isEmpty || !(c?.showTrendingUsers ?? true);
    } else if (currentIndex == 1) {
      return (isLeading ? state.articles.isEmpty : state.notes.isEmpty) ||
          !(c?.showRelatedContent ?? true);
    } else if (currentIndex == 2) {
      return (desktopPane && state.suggestions.isEmpty) ||
          !(c?.showSuggestedInterests ?? true);
    } else if (currentIndex == 3) {
      return !(c?.showDonationBox ?? canSign());
    } else {
      return !(c?.showShareBox ?? canSign());
    }
  }

  bool _isEmpty(SuggestionsBoxState state) => switch (index) {
        1 => state.trendingUsers24.isEmpty,
        2 => isLeading ? state.articles.isEmpty : state.notes.isEmpty,
        3 => state.suggestions.isEmpty,
        _ => false,
      };

  String getTitle(BuildContext context) {
    final currentIndex = index - 1;

    if (currentIndex == 0) {
      return context.t.peopleToFollow.capitalizeFirst();
    } else if (currentIndex == 1) {
      return tag == null
          ? isLeading
              ? context.t.articles.capitalizeFirst()
              : context.t.notes.capitalizeFirst()
          : context.t.inTag(name: tag ?? '').capitalizeFirst();
    } else if (currentIndex == 2) {
      return context.t.interests.capitalizeFirst();
    } else if (currentIndex == 3) {
      return context.t.donations.capitalizeFirst();
    } else {
      return context.t.share.capitalizeFirst();
    }
  }
}
