import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import '../../../utils/utils.dart';
import '../../widgets/adaptive_smart_refresher.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/buttons_containers_widgets.dart';
import '../../widgets/classic_footer.dart';
import '../../widgets/common_thumbnail.dart';
import '../../widgets/empty_list.dart';
import '../../widgets/fluid_scaffold.dart';

const double _maxContentWidth = 640;
const double _cardRadius = kDefaultPadding / 1.25;
const double _dividerWidth = 0.5;

double dashboardSideInset(BuildContext context) => max(
      kDefaultPadding / 1.25,
      (MediaQuery.sizeOf(context).width - _maxContentWidth) / 2,
    );

BoxDecoration _cardDecoration(BuildContext context) => BoxDecoration(
      color: Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(_cardRadius),
      border: Border.all(
        color: Theme.of(context).dividerColor,
        width: _dividerWidth,
      ),
    );

class DashboardPage extends StatelessWidget {
  const DashboardPage({
    super.key,
    required this.title,
    required this.slivers,
    this.actions = const [],
    this.refreshController,
    this.onRefresh,
    this.onLoading,
    this.scrollController,
  });

  final ScrollController? scrollController;
  final String title;
  final List<Widget> slivers;
  final List<Widget> actions;
  final RefreshController? refreshController;
  final VoidCallback? onRefresh;
  final VoidCallback? onLoading;

  @override
  Widget build(BuildContext context) {
    final controller = refreshController;

    return FluidScaffold(
      title: title,
      actions: [
        if (isDesktopPlatform && controller != null && onRefresh != null)
          DesktopRefreshButton(controller: controller, compact: true),
        ...actions,
        if (!isFluid()) const SizedBox(width: kDefaultPadding / 2),
      ],
      body: Builder(
        builder: (context) {
          final scrollView = CustomScrollView(
            controller: scrollController,
            slivers: [
              SliverToBoxAdapter(
                child: SizedBox(
                  height: fluidScaffoldTopInset(context) + kDefaultPadding / 2,
                ),
              ),
              ...slivers,
              SliverToBoxAdapter(
                child: SizedBox(
                  height: kDefaultPadding * 2 +
                      MediaQuery.paddingOf(context).bottom,
                ),
              ),
            ],
          );

          if (controller == null) {
            return scrollController == null
                ? scrollView
                : Stack(
                    children: [
                      scrollView,
                      ResetScrollButton(scrollController: scrollController!),
                    ],
                  );
          }

          return AdaptiveSmartRefresher(
            controller: controller,
            showDesktopRefresh: false,
            desktopHasResults: onLoading != null,
            enablePullUp: onLoading != null,
            header: const RefresherClassicHeader(),
            footer: const RefresherClassicFooter(),
            onRefresh: onRefresh,
            onLoading: onLoading,
            child: scrollView,
          );
        },
      ),
    );
  }
}

class DashboardAction extends StatelessWidget {
  const DashboardAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: AppIconButton(icon: icon, iconSize: 22, onClicked: onTap),
      );
}

class DashboardSection extends StatelessWidget {
  const DashboardSection({super.key, this.title, required this.children});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SliverPadding(
        padding: EdgeInsets.fromLTRB(
          dashboardSideInset(context),
          0,
          dashboardSideInset(context),
          kDefaultPadding,
        ),
        sliver: SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title != null) DashboardSectionTitle(title!),
              Container(
                clipBehavior: Clip.antiAlias,
                decoration: _cardDecoration(context),
                child: Column(
                  children: [
                    for (final (index, child) in children.indexed) ...[
                      if (index > 0) const _RowDivider(),
                      child,
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class DashboardSliverCard extends StatelessWidget {
  const DashboardSliverCard({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) => SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: dashboardSideInset(context)),
        sliver: DecoratedSliver(
          decoration: _cardDecoration(context),
          sliver: SliverList.separated(
            itemCount: itemCount,
            separatorBuilder: (_, __) => const _RowDivider(),
            itemBuilder: (context, index) => ClipRRect(
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(index == 0 ? _cardRadius : 0),
                bottom:
                    Radius.circular(index == itemCount - 1 ? _cardRadius : 0),
              ),
              child: itemBuilder(context, index),
            ),
          ),
        ),
      );
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();

  @override
  Widget build(BuildContext context) => Divider(
        height: _dividerWidth,
        thickness: _dividerWidth,
        color: Theme.of(context).dividerColor,
      );
}

class DashboardSectionTitle extends StatelessWidget {
  const DashboardSectionTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(
          left: kDefaultPadding / 4,
          right: kDefaultPadding / 4,
          bottom: kDefaultPadding / 2.5,
        ),
        child: Text(
          title,
          style: Theme.of(context).textTheme.labelLarge!.copyWith(
                color: Theme.of(context).highlightColor,
              ),
        ),
      );
}

class DashboardRow extends StatelessWidget {
  const DashboardRow({
    super.key,
    required this.title,
    this.leading,
    this.subtitle,
    this.value,
    this.trailing,
    this.onTap,
  });

  DashboardRow.link({
    super.key,
    required String title,
    IconData? icon,
    this.value,
    this.onTap,
  })  : title = _RowLabel(title),
        leading = icon == null ? null : _RowIcon(icon),
        subtitle = null,
        trailing = onTap == null ? null : const _RowChevron();

  static const Widget chevron = _RowChevron();

  final Widget title;
  final Widget? leading;
  final Widget? subtitle;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 50),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: kDefaultPadding / 1.5,
              vertical: kDefaultPadding / 2,
            ),
            child: Row(
              spacing: kDefaultPadding / 1.75,
              children: [
                if (leading != null) leading!,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: kDefaultPadding / 8,
                    children: [
                      title,
                      if (subtitle != null) subtitle!,
                    ],
                  ),
                ),
                if (value != null)
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width * 0.4,
                    ),
                    child: Text(
                      value!,
                      textAlign: TextAlign.end,
                      style: theme.textTheme.labelLarge!.copyWith(
                        color: theme.highlightColor,
                      ),
                    ),
                  ),
                if (trailing != null) trailing!,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RowLabel extends StatelessWidget {
  const _RowLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: Theme.of(context).textTheme.bodyMedium);
}

class _RowIcon extends StatelessWidget {
  const _RowIcon(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) =>
      AppIcon(icon, size: 20, color: Theme.of(context).highlightColor);
}

class _RowChevron extends StatelessWidget {
  const _RowChevron();

  @override
  Widget build(BuildContext context) => Icon(
        LucideIcons.chevronRight,
        size: 18,
        color: Theme.of(context).highlightColor,
      );
}

class DashboardThumbnail extends StatelessWidget {
  const DashboardThumbnail({
    super.key,
    required this.image,
    required this.icon,
    this.letter,
  });

  static const double _size = 44;
  static const double _radius = kDefaultPadding / 2.5;

  final String? image;
  final IconData icon;
  final String? letter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fallback = SizedBox.square(
      dimension: _size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(_radius),
        ),
        child: Center(
          child: letter != null
              ? MediaQuery.withNoTextScaling(
                  child: Text(
                    letter!,
                    style: theme.textTheme.titleMedium!.copyWith(
                      color: theme.highlightColor,
                    ),
                  ),
                )
              : AppIcon(icon, size: 20, color: theme.highlightColor),
        ),
      ),
    );
    final url = image?.trim() ?? '';

    if (url.isEmpty) {
      return fallback;
    }

    return CommonThumbnail(
      image: url,
      width: _size,
      height: _size,
      radius: _radius,
      isRound: true,
      errorPlaceholder: fallback,
    );
  }
}

class DashboardLoading extends StatelessWidget {
  const DashboardLoading({super.key});

  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: kDefaultPadding * 2),
          child: SpinKitCircle(
            color: Theme.of(context).primaryColorDark,
            size: 32,
          ),
        ),
      );
}

class DashboardEmpty extends StatelessWidget {
  const DashboardEmpty({
    super.key,
    this.title,
    required this.description,
    required this.icon,
    this.action,
    this.onAction,
  });

  final String? title;
  final String description;
  final IconData icon;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(
        child: Column(
          children: [
            EmptyList(title: title, description: description, icon: icon),
            if (action != null)
              TextButton(onPressed: onAction, child: Text(action!)),
          ],
        ),
      );
}
