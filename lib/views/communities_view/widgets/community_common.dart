import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:nostr_core_enhanced/models/models.dart';

import '../../../utils/utils.dart';
import '../../widgets/common_thumbnail.dart';
import '../../widgets/fluid_glass_tab_bar.dart';

class CommunityAvatar extends StatelessWidget {
  const CommunityAvatar({
    super.key,
    required this.name,
    required this.picture,
    this.size = 52,
  });

  final String name;
  final String picture;
  final double size;

  String get _initials {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w.characters.first);
    return words.join().toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final radius = size * 0.28;
    if (picture.trim().isNotEmpty) {
      return SizedBox.square(
        dimension: size,
        child: CommonThumbnail(
          image: picture.trim(),
          width: size,
          height: size,
          radius: radius,
          isRound: true,
          isPfp: true,
        ),
      );
    }

    final theme = Theme.of(context);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: theme.primaryColor.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Text(
        _initials,
        style: theme.textTheme.titleMedium!.copyWith(
          color: theme.primaryColor,
          fontWeight: FontWeight.w700,
          fontSize: size * 0.36,
        ),
      ),
    );
  }
}

BoxDecoration communityBubbleDecoration(
  BuildContext context, {
  required bool isMine,
  bool isFirst = true,
  bool isLast = true,
}) {
  final theme = Theme.of(context);
  const outer = Radius.circular(kDefaultPadding * 0.9);
  const joined = Radius.circular(kDefaultPadding * 0.3);
  final top = isFirst ? outer : joined;
  final bottom = isLast ? outer : joined;

  return BoxDecoration(
    color: Color.alphaBlend(
      isMine
          ? theme.primaryColorDark.withValues(alpha: 0.13)
          : theme.cardColor,
      theme.scaffoldBackgroundColor,
    ),
    borderRadius: BorderRadiusDirectional.only(
      topStart: isMine ? outer : top,
      bottomStart: isMine ? outer : bottom,
      topEnd: isMine ? top : outer,
      bottomEnd: isMine ? bottom : outer,
    ).resolve(Directionality.of(context)),
  );
}

ButtonStyle communityPrimaryButtonStyle(BuildContext context) {
  final theme = Theme.of(context);
  return TextButton.styleFrom(
    backgroundColor: theme.primaryColor,
    foregroundColor: kWhite,
    disabledBackgroundColor: theme.cardColor,
    disabledForegroundColor: theme.highlightColor,
    backgroundBuilder: (_, __, child) => child!,
  );
}

ButtonStyle communitySecondaryButtonStyle(BuildContext context) {
  final theme = Theme.of(context);
  return TextButton.styleFrom(
    backgroundColor: theme.cardColor,
    foregroundColor: theme.primaryColorDark,
    side: BorderSide(color: theme.dividerColor, width: 0.5),
    backgroundBuilder: (_, __, child) => child!,
  );
}

String communityMembersLabel(BuildContext context, int count) => count == 1
    ? context.t.cmOneMember
    : context.t.cmMembersCount(number: '$count');

String communityTypeLabel(BuildContext context, GroupInfo? info) =>
    info == null || info.type == CommunityType.public
        ? context.t.cmPublic
        : context.t.cmInviteOnly;

class CommunityBadge extends StatelessWidget {
  const CommunityBadge({
    super.key,
    required this.label,
    this.icon,
    this.isAccent = false,
  });

  final String label;
  final IconData? icon;
  final bool isAccent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = isAccent ? theme.primaryColor : theme.highlightColor;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: kDefaultPadding / 2,
        vertical: kDefaultPadding / 5,
      ),
      decoration: BoxDecoration(
        color: isAccent ? theme.primaryColor.withValues(alpha: 0.12) : null,
        borderRadius: BorderRadius.circular(300),
        border: Border.all(
          color: isAccent
              ? theme.primaryColor.withValues(alpha: 0.5)
              : theme.dividerColor,
          width: 0.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: kDefaultPadding / 4,
        children: [
          if (icon != null) Icon(icon, size: 13, color: color),
          Text(
            label,
            style: theme.textTheme.labelMedium!.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

class CommunityTabs extends StatelessWidget {
  const CommunityTabs({
    super.key,
    required this.controller,
    required this.labels,
  });

  static const double height = 40;

  final TabController controller;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    if (isFluid()) {
      return FluidGlassTabBar(
        floating: true,
        controller: controller,
        tabs: [for (final label in labels) GlassTab(label: label)],
      );
    }

    final theme = Theme.of(context);
    return Container(
      height: height,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Color.alphaBlend(theme.cardColor, theme.scaffoldBackgroundColor),
        borderRadius: BorderRadius.circular(300),
        border: Border.all(color: theme.dividerColor, width: 0.5),
      ),
      child: TabBar(
        controller: controller,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerHeight: 0,
        splashBorderRadius: BorderRadius.circular(300),
        indicator: BoxDecoration(
          color: theme.dividerColor,
          borderRadius: BorderRadius.circular(300),
        ),
        labelColor: theme.primaryColorDark,
        unselectedLabelColor: theme.highlightColor,
        labelStyle: theme.textTheme.labelLarge!.copyWith(
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: theme.textTheme.labelLarge,
        tabs: [for (final label in labels) Tab(text: label)],
      ),
    );
  }
}

class CommunityNotice extends StatelessWidget {
  const CommunityNotice({
    super.key,
    required this.icon,
    required this.title,
    this.description,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? description;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(kDefaultPadding * 1.5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: kDefaultPadding / 2,
          children: [
            Container(
              padding: const EdgeInsets.all(kDefaultPadding / 1.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: theme.primaryColor),
              ),
              child: Icon(icon, color: theme.primaryColor),
            ),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium!.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (description != null)
              Text(
                description!,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelLarge!.copyWith(
                  color: theme.highlightColor,
                ),
              ),
            if (actionLabel != null && onAction != null)
              TextButton(
                onPressed: onAction,
                style: communityPrimaryButtonStyle(context),
                child: Text(actionLabel!),
              ),
          ],
        ),
      ),
    );
  }
}
