import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/models/models.dart';

import '../../../utils/utils.dart';
import '../../widgets/common_thumbnail.dart';
import '../../widgets/fluid_glass_tab_bar.dart';

const double communityContentWidth = 720;

double communitySideInset(
  BuildContext context, {
  double min = kDefaultPadding / 1.5,
}) =>
    math.max(
      min,
      (MediaQuery.sizeOf(context).width - communityContentWidth) / 2,
    );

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

class CommunityRightClick extends StatelessWidget {
  const CommunityRightClick({
    super.key,
    required this.onRightClick,
    required this.child,
  });

  final VoidCallback onRightClick;
  final Widget child;

  @override
  Widget build(BuildContext context) => !isDesktopPlatform
      ? child
      : RawGestureDetector(
          gestures: {
            _RightClickRecognizer:
                GestureRecognizerFactoryWithHandlers<_RightClickRecognizer>(
              _RightClickRecognizer.new,
              (recognizer) => recognizer.onSecondaryTap = onRightClick,
            ),
          },
          child: child,
        );
}

class _RightClickRecognizer extends TapGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

class CommunityFloatingActions extends StatelessWidget {
  const CommunityFloatingActions({
    super.key,
    required this.label,
    required this.isLoading,
    required this.onRefresh,
    this.onCreate,
  });

  final String label;
  final bool isLoading;
  final VoidCallback onRefresh;
  final VoidCallback? onCreate;

  static bool isShown({required bool canPost}) => canPost || isDesktopPlatform;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: kDefaultPadding / 2,
      children: [
        if (isDesktopPlatform)
          IconButton(
            tooltip: context.t.refresh.capitalizeFirst(),
            onPressed: isLoading ? null : onRefresh,
            style: IconButton.styleFrom(
              backgroundColor: Color.alphaBlend(
                theme.cardColor,
                theme.scaffoldBackgroundColor,
              ),
              disabledBackgroundColor: Color.alphaBlend(
                theme.cardColor,
                theme.scaffoldBackgroundColor,
              ),
              side: BorderSide(color: theme.dividerColor, width: 0.5),
              shape: const CircleBorder(),
            ),
            icon: Icon(
              LucideIcons.refreshCw,
              size: 18,
              color: isLoading ? theme.highlightColor : theme.primaryColorDark,
            ),
          ),
        if (onCreate != null)
          TextButton.icon(
            onPressed: onCreate,
            icon: const Icon(LucideIcons.plus, size: 20),
            label: Text(label),
            style: communityPrimaryButtonStyle(context).copyWith(
              shape: const WidgetStatePropertyAll(StadiumBorder()),
              padding: const WidgetStatePropertyAll(
                EdgeInsets.symmetric(
                  horizontal: kDefaultPadding,
                  vertical: kDefaultPadding / 1.5,
                ),
              ),
            ),
          ),
      ],
    );
  }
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
  static const double _labelPadding = 8;
  static const double _glassBarInset = 40;
  static const double _barInset = 6;

  final TabController controller;
  final List<String> labels;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final needed = _neededWidth(context);
          final bar = _bar(context);
          return needed <= constraints.maxWidth
              ? bar
              : _ScrollingTabs(
                  controller: controller,
                  width: needed,
                  child: bar,
                );
        },
      );

  double _neededWidth(BuildContext context) {
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
    final textTheme = Theme.of(context).textTheme;
    final style = isFluid() ? textTheme.labelMedium! : textTheme.labelLarge!;
    var widest = 0.0;
    for (final label in labels) {
      painter
        ..text = TextSpan(
          text: label,
          style: style.copyWith(fontWeight: FontWeight.w600),
        )
        ..layout();
      widest = math.max(widest, painter.width);
    }
    painter.dispose();
    return (widest + _labelPadding) * labels.length +
        (isFluid() ? _glassBarInset : _barInset);
  }

  Widget _bar(BuildContext context) {
    if (isFluid()) {
      return FluidGlassTabBar(
        floating: true,
        controller: controller,
        maxWidth: math.max(500, _neededWidth(context)),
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
        labelPadding: EdgeInsets.zero,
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

class _ScrollingTabs extends StatefulWidget {
  const _ScrollingTabs({
    required this.controller,
    required this.width,
    required this.child,
  });

  final TabController controller;
  final double width;
  final Widget child;

  @override
  State<_ScrollingTabs> createState() => _ScrollingTabsState();
}

class _ScrollingTabsState extends State<_ScrollingTabs> {
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_showSelected);
    WidgetsBinding.instance.addPostFrameCallback((_) => _showSelected());
  }

  @override
  void didUpdateWidget(_ScrollingTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_showSelected);
      widget.controller.addListener(_showSelected);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_showSelected);
    _scroll.dispose();
    super.dispose();
  }

  void _showSelected() {
    if (!mounted || !_scroll.hasClients) {
      return;
    }
    final last = widget.controller.length - 1;
    final position = _scroll.position;
    final target = last == 0
        ? 0.0
        : position.maxScrollExtent * widget.controller.index / last;
    if (target != position.pixels) {
      _scroll.animateTo(
        target,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        child: SizedBox(width: widget.width, child: widget.child),
      );
}

class CommunityFitHeight extends StatelessWidget {
  const CommunityFitHeight({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) => FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: SizedBox(width: constraints.maxWidth, child: child),
        ),
      );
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
