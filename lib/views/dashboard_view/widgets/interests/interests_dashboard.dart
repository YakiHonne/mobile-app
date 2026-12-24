import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../routes/navigator.dart';
import '../../../../utils/utils.dart';
import '../../../widgets/common_thumbnail.dart';
import '../../../widgets/custom_icon_buttons.dart';
import '../../../widgets/manage_interests.dart';
import '../dashboard_items.dart';
import '../dashboard_layout.dart';

class InterestsDashboard extends StatelessWidget {
  const InterestsDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    void manage() => YNavigator.pushPage(context, (_) => ManageInterests());

    return StreamBuilder<List<String>>(
      stream: nostrRepository.interestsStream,
      initialData: nostrRepository.interests,
      builder: (context, snapshot) {
        final interests = snapshot.data ?? const [];

        return DashboardPage(
          title: context.t.interests.capitalizeFirst(),
          actions: [
            if (interests.isNotEmpty)
              DashboardAction(
                icon: LucideIcons.pencil,
                tooltip: context.t.manageInterests.capitalizeFirst(),
                onTap: manage,
              ),
          ],
          slivers: [
            if (interests.isEmpty)
              DashboardEmpty(
                title: context.t.getStartedNow.capitalizeFirst(),
                description: context.t.expandWorld.capitalizeFirst(),
                icon: LucideIcons.heart,
                action: context.t.addInterests.capitalizeFirst(),
                onAction: manage,
              )
            else
              DashboardSliverCard(
                itemCount: interests.length,
                itemBuilder: (_, index) {
                  final interest = interests[index];

                  return DashboardRow(
                    leading: DashboardThumbnail(
                      image: interestImage(interest),
                      icon: LucideIcons.hash,
                      letter: interest.characters.firstOrNull?.toUpperCase(),
                    ),
                    title: DashboardItemTitle(interest.capitalizeFirst()),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}

String? interestImage(String interest) {
  for (final topic in nostrRepository.topics) {
    if (topic.topic.toLowerCase() == interest ||
        topic.subTopics.any((e) => e.toLowerCase() == interest)) {
      return topic.icon;
    }
  }

  return null;
}

class DashboardInterestContainer extends StatelessWidget {
  const DashboardInterestContainer({
    super.key,
    required this.interest,
    this.onClick,
    this.interestStatus,
    this.canBeDragged,
  });

  final String interest;
  final Function()? onClick;
  final InterestStatus? interestStatus;
  final bool? canBeDragged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      child: Row(
        children: [
          Builder(
            builder: (context) {
              final image = interestImage(interest);

              if (image != null) {
                return CommonThumbnail(
                  image: image,
                  width: 40,
                  height: 40,
                  radius: kDefaultPadding / 2,
                  isRound: true,
                );
              } else {
                return Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(kDefaultPadding / 2),
                    color: Theme.of(context).cardColor,
                    border: Border.all(
                      color: Theme.of(context).dividerColor,
                      width: 0.5,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    interest.characters.first.capitalize(),
                    style: Theme.of(context).textTheme.titleMedium!.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                );
              }
            },
          ),
          const SizedBox(
            width: kDefaultPadding / 2,
          ),
          Expanded(
            child: Text(
              interest.capitalize(),
              style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
          if (interestStatus != null) ...[
            const SizedBox(
              width: kDefaultPadding / 2,
            ),
            CustomIconButton(
              onClicked: onClick!,
              vd: -1,
              icon: interestStatus == InterestStatus.add
                  ? FeatureIcons.addRaw
                  : interestStatus == InterestStatus.delete
                      ? FeatureIcons.trash
                      : LucideIcons.check,
              size: 17,
              iconColor: interestStatus == InterestStatus.delete
                  ? Theme.of(context).primaryColorDark
                  : kWhite,
              backgroundColor: interestStatus == InterestStatus.add
                  ? Theme.of(context).primaryColor
                  : interestStatus == InterestStatus.delete
                      ? Theme.of(context).cardColor
                      : kGreen,
            ),
          ],
          if (canBeDragged != null) ...[
            const SizedBox(
              width: kDefaultPadding / 2,
            ),
            const Icon(
              LucideIcons.gripVertical,
              size: 20,
            ),
          ],
        ],
      ),
    );
  }
}
