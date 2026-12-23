// ignore_for_file: public_member_api_docs, sort_constructors_first

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_scroll_shadow/flutter_scroll_shadow.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:numeral/numeral.dart';

import '../../../logic/cashu_wallet_manager_cubit/cashu_wallet_manager_cubit.dart';
import '../../../logic/main_cubit/main_cubit.dart';
import '../../../logic/points_management_cubit/points_management_cubit.dart';
import '../../../logic/subscription_cubit/subscription_cubit.dart';
import '../../../logic/wallets_manager_cubit/wallets_manager_cubit.dart';
import '../../../models/app_models/diverse_functions.dart';
import '../../../routes/navigator.dart';
import '../../../routes/pages_router.dart';
import '../../../utils/utils.dart';
import '../../creators_subscriptions_view/creators_subscriptions_view.dart';
import '../../dashboard_view/dashboard_view.dart';
import '../../explore_packs_view/explore_packs_view.dart';
import '../../logify_view/logify_view.dart';
import '../../points_management_view/points_management_view.dart';
import '../../points_management_view/widgets/points_login_popup.dart';
import '../../profile_view/profile_view.dart';
import '../../settings_view/blossom_management_view.dart';
import '../../settings_view/settings_view.dart';
import '../../subscription_view/pricing/pricing_screen.dart';
import '../../subscription_view/subscription_view.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/data_providers.dart';
import '../../widgets/fluid_sheet.dart';
import '../../widgets/modal_with_blur.dart';
import '../../widgets/nip05_component.dart';
import '../../widgets/profile_picture.dart';
import 'accounts_manager.dart';
import 'profile_share_view.dart';

/// GlassScaffold has no drawer slot, so fluid mode drives the drawer by hand:
/// MainView parks it behind the body and slides the body aside on open.
/// ponytail: no swipe-to-open — add a horizontal drag if it's missed.
final mainDrawerOpen = ValueNotifier(false);

/// Standard Material drawer width — how far the body is pushed in fluid mode.
const kMainDrawerWidth = 304.0;

/// Lets callers close the drawer from a context that isn't under the main
/// Scaffold (modal sheets, post-pop callbacks) where `Scaffold.of` throws.
final mainScaffoldKey = GlobalKey<ScaffoldState>();

void openMainDrawer(BuildContext context) {
  if (canSign()) {
    unawaited(walletManagerCubit.ensureBtcInFiat());
    if (context.read<MainCubit>().state.isCashuWallet) {
      unawaited(cashuWalletManagerCubit.ensureInitialized());
    }
  }

  if (isFluid()) {
    mainDrawerOpen.value = true;
  } else {
    Scaffold.of(context).openDrawer();
  }
}

void closeMainDrawer(BuildContext context) {
  if (isFluid()) {
    mainDrawerOpen.value = false;
  } else {
    mainScaffoldKey.currentState?.closeDrawer();
  }
}

class MainViewDrawer extends HookWidget {
  const MainViewDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final isGlass = themeCubit.state.isFluid;

    return BlocBuilder<MainCubit, MainState>(
      builder: (context, state) {
        if (!isGlass) {
          return Drawer(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            elevation: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: kDefaultPadding,
                vertical: kDefaultPadding / 1.5,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(kDefaultPadding),
                border: Border(
                  right: BorderSide(
                    color: Theme.of(context).dividerColor,
                    width: 0.5,
                  ),
                ),
              ),
              child: _items(context, state),
            ),
          );
        }

        return Container(
          width: kMainDrawerWidth,
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + kDefaultPadding / 4,
            bottom: MediaQuery.of(context).padding.bottom + kDefaultPadding / 4,
            left: kDefaultPadding / 1.5,
            right: kDefaultPadding / 1.5,
          ),
          decoration: BoxDecoration(
            border: Border(
              right: BorderSide(
                color: Theme.of(context).dividerColor,
                width: 0.5,
              ),
            ),
          ),
          child: _items(context, state),
        );
      },
    );
  }

  Column _items(BuildContext context, MainState state) {
    return Column(
      children: [
        if (!isFluid()) const SizedBox(height: kToolbarHeight / 1.2),
        if (currentSigner == null)
          _guestRow(context)
        else
          _userRow(state, context),
        const SizedBox(height: kDefaultPadding),
        _shortcuts(context, state),
        const SizedBox(height: kDefaultPadding / 1.5),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            removeBottom: true,
            child: ScrollShadow(
              color: Theme.of(context).scaffoldBackgroundColor,
              child: ListView(
                children: [
                  if (canSign()) ...[
                    _DrawerCard(
                      children: [
                        _dashboardDrawerItem(context),
                        _creatorsSubscriptionsDrawerItem(context),
                        _smartWidgetDrawerItem(state, context),
                        _blossomDrawerItem(context),
                        _yakiPointsDrawerItem(context),
                      ],
                    ),
                    const SizedBox(height: kDefaultPadding / 1.5),
                    _DrawerCard(
                      children: [
                        _planDrawerItem(context),
                        _yakiProDrawerItem(context),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: kDefaultPadding / 2),
        if (currentSigner == null) ...[
          _login(context),
          const SizedBox(height: kDefaultPadding / 2),
        ],
        _footer(context, state),
        if (!isFluid())
          const SizedBox(height: kBottomNavigationBarHeight / 2),
      ],
    );
  }

  Widget _shortcuts(BuildContext context, MainState state) {
    void openView(MainViews view) {
      context.read<MainCubit>().updateIndex(view);
      closeMainDrawer(context);
    }

    return Row(
      spacing: kDefaultPadding / 2.5,
      children: [
        _DrawerShortcut(
          icon: FeatureIcons.media,
          selectedIcon: FeatureIcons.mediaBold,
          label: context.t.media.capitalizeFirst(),
          isSelected: state.mainView == MainViews.media,
          onTap: () => openView(MainViews.media),
        ),
        _DrawerShortcut(
          icon: FeatureIcons.article,
          selectedIcon: FeatureIcons.articleFilled,
          label: context.t.articles.capitalizeFirst(),
          isSelected: state.mainView == MainViews.articles,
          onTap: () => openView(MainViews.articles),
        ),
        _DrawerShortcut(
          icon: FeatureIcons.discover,
          selectedIcon: FeatureIcons.discoverFilled,
          label: context.t.explore.capitalizeFirst(),
          isSelected: false,
          onTap: () {
            YNavigator.pushPage(context, (_) => const ExplorePacksView());
            closeMainDrawer(context);
          },
        ),
      ],
    );
  }

  Widget _footer(BuildContext context, MainState state) {
    return Row(
      children: [
        Expanded(
          child: canSign() ? _walletBalance(state) : const SizedBox.shrink(),
        ),
        if (currentSigner != null)
          _footerButton(
            context,
            icon: FeatureIcons.repost,
            tooltip: context.t.manageAccounts.capitalizeFirst(),
            onPressed: () => showAppModalSheet(
              context: context,
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              builder: (_) => BlocProvider.value(
                value: context.read<MainCubit>(),
                child: AccountManager(scaffoldContext: context),
              ),
            ),
          ),
        _footerButton(
          context,
          icon: FeatureIcons.settings,
          tooltip: context.t.settings.capitalizeFirst(),
          onPressed: () {
            YNavigator.pushPage(context, (_) => SettingsView());
            closeMainDrawer(context);
          },
        ),
      ],
    );
  }

  Widget _footerButton(
    BuildContext context, {
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) =>
      IconButton(
        onPressed: onPressed,
        tooltip: tooltip,
        icon: AppIcon(
          icon,
          size: 23,
          color: Theme.of(context).primaryColorDark,
        ),
      );

  Widget _walletBalance(MainState mainState) {
    return BlocBuilder<WalletsManagerCubit, WalletsManagerState>(
      builder: (context, lightningState) =>
          BlocBuilder<CashuWalletManagerCubit, CashuWalletManagerState>(
        builder: (context, cashuState) {
          final isCashu = mainState.isCashuWallet;
          if (!isCashu && lightningState.wallets.isEmpty) {
            return const SizedBox.shrink();
          }

          final theme = Theme.of(context);
          final currency = lightningState.activeCurrency;
          final rate = walletManagerCubit.btcInFiat[currency];
          final balance =
              isCashu ? cashuState.balance : lightningState.balance;
          final fiat = !isCashu
              ? lightningState.balanceInFiat
              : cashuState.balance != -1 && rate != null
                  ? (cashuState.balance / 100000000) * rate
                  : -1.0;
          final isHidden = lightningState.isWalletHidden;
          final sats = isHidden
              ? '*****'
              : balance == -1
                  ? 'N/A'
                  : '$balance';
          final money = isHidden
              ? '*****'
              : fiat == -1
                  ? 'N/A'
                  : fiat.toStringAsFixed(2);

          return Row(
            children: [
              Flexible(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    context.read<MainCubit>().updateIndex(MainViews.wallet);
                    closeMainDrawer(context);
                  },
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: kDefaultPadding / 4,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: kDefaultPadding / 5,
                          children: [
                            Flexible(
                              child: Text(
                                sats,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium!.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            AppIcon(
                              FeatureIcons.sats,
                              size: 15,
                              color: theme.primaryColorDark,
                            ),
                          ],
                        ),
                        Text(
                          '${currenciesSymbols[currency]}$money '
                          '${currency.toUpperCase()}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium!.copyWith(
                            color: theme.highlightColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                onPressed: walletManagerCubit.toggleWallet,
                visualDensity: VisualDensity.compact,
                icon: AppIcon(
                  isHidden ? FeatureIcons.visible : FeatureIcons.notVisible,
                  size: 18,
                  color: theme.highlightColor,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  SizedBox _login(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: TextButton.icon(
        onPressed: () async {
          YNavigator.push(
            context,
            OpacityAnimationPageRoute(
              builder: (context) => LogifyView(),
              settings: const RouteSettings(),
            ),
          );

          await Future.delayed(const Duration(milliseconds: 500)).then(
            (value) {
              if (context.mounted) {
                closeMainDrawer(context);
              }
            },
          );
        },
        icon: const AppIcon(
          FeatureIcons.log,
          size: kToolbarHeight / 2.5,
          color: kWhite,
        ),
        label: Text(
          context.t.login.capitalizeFirst(),
        ),
      ),
    );
  }

  Builder _profileShareView() {
    return Builder(
      builder: (context) {
        void onClick() {
          Navigator.push(
            context,
            createViewFromBottom(
              BlocProvider.value(
                value: context.read<MainCubit>(),
                child: ConnectedUserProfileShareView(),
              ),
            ),
          );
        }

        return GestureDetector(
          onTap: onClick,
          behavior: HitTestBehavior.translucent,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              IconButton(
                onPressed: onClick,
                style: IconButton.styleFrom(
                  visualDensity: const VisualDensity(
                    horizontal: -3,
                    vertical: -3,
                  ),
                ),
                icon: AppIcon(
                  FeatureIcons.qr,
                  size: 25,
                  color: Theme.of(context).primaryColorDark,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  DrawerItem _dashboardDrawerItem(BuildContext context) {
    return DrawerItem(
      isSelected: false,
      onClicked: () {
        YNavigator.pushPage(
          context,
          (context) => DashboardView(),
        );

        closeMainDrawer(context);
      },
      icon: FeatureIcons.dashboard2,
      selectedIcon: FeatureIcons.propertiesFilled,
      title: context.t.dashboard.capitalizeFirst(),
    );
  }

  DrawerItem _blossomDrawerItem(BuildContext context) {
    return DrawerItem(
      isSelected: false,
      onClicked: () {
        YNavigator.pushPage(
          context,
          (context) => const BlossomManagementView(),
        );

        closeMainDrawer(context);
      },
      icon: FeatureIcons.storageCloud,
      selectedIcon: FeatureIcons.storageCloud,
      title: context.t.blossomStorage.capitalizeFirst(),
    );
  }

  DrawerItem _creatorsSubscriptionsDrawerItem(BuildContext context) {
    return DrawerItem(
      isSelected: false,
      onClicked: () {
        YNavigator.pushPage(
          context,
          (context) => const CreatorsSubscriptionsView(),
        );

        closeMainDrawer(context);
      },
      icon: LucideIcons.crown,
      selectedIcon: LucideIcons.crown,
      title: context.t.creatorsSubscriptions.capitalizeFirst(),
    );
  }

  Widget _yakiPointsDrawerItem(BuildContext context) {
    return BlocBuilder<PointsManagementCubit, PointsManagementState>(
      builder: (context, pointsState) {
        final isLoggedIn = pointsState.isSystemLoggedIn;

        return DrawerItem(
          isSelected: false,
          onClicked: () {
            closeMainDrawer(context);
            if (isLoggedIn) {
              Navigator.pushNamed(
                context,
                PointsStatisticsView.routeName,
              );
            } else {
              showBlurredModal(
                context: context,
                view: const PointsLoginPopup(),
              );
            }
          },
          icon: FeatureIcons.favorite,
          selectedIcon: FeatureIcons.favorite,
          title: context.t.yakiPoints,
          trailing: isLoggedIn
              ? Padding(
                  padding: const EdgeInsets.only(right: kDefaultPadding / 4),
                  child: PointsPercentage(
                    currentXp: pointsState.currentXp,
                    nextLevelXp: pointsState.nextLevelXp,
                    additionalXp: pointsState.additionalXp,
                    currentLevelXp: pointsState.currentLevelXp,
                    currentLevel: pointsState.currentLevel,
                    percentage: pointsState.percentage,
                    backgroundColor:
                        Theme.of(context).highlightColor.withValues(alpha: 0.1),
                    size: 25,
                    showText: false,
                  ),
                )
              : TextButton(
                  onPressed: () {
                    closeMainDrawer(context);
                    showBlurredModal(
                      context: context,
                      view: const PointsLoginPopup(),
                    );
                  },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: kDefaultPadding / 2,
                    ),
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(context.t.connect),
                ),
        );
      },
    );
  }

  Widget _planDrawerItem(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<SubscriptionCubit, SubscriptionState>(
      bloc: subscriptionCubit,
      buildWhen: (previous, current) =>
          previous.subscriptionStatus != current.subscriptionStatus,
      builder: (context, planState) {
        final status = planState.subscriptionStatus;
        final needsPlan = status != null && !status.isActivePaidSub;

        return DrawerItem(
          isSelected: false,
          onClicked: () {
            YNavigator.pushPage(context, (_) => const SubscriptionView());
            closeMainDrawer(context);
          },
          icon: FeatureIcons.walletAvailable,
          selectedIcon: FeatureIcons.walletAvailable,
          title: context.t.cmYourPlan,
          subtitle: needsPlan && status.isTrialing
              ? context.t.trial_banner_days_left(days: status.trialDaysRemaining)
              : null,
          trailing: needsPlan
              ? GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    YNavigator.pushPage(context, (_) => const PricingScreen());
                    closeMainDrawer(context);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: kDefaultPadding / 2,
                    ),
                    child: Text(
                      context.t.cmUpgrade,
                      style: theme.textTheme.labelLarge!.copyWith(
                        color: theme.primaryColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                )
              : null,
        );
      },
    );
  }

  DrawerItem _yakiProDrawerItem(BuildContext context) {
    const yakiProUrl = 'https://pro.yakihonne.com/yakipro-mobile-app-links';

    return DrawerItem(
      isSelected: false,
      onClicked: () {
        openWebPage(url: yakiProUrl, openInternal: false).then((_) {
          if (context.mounted) {
            closeMainDrawer(context);
          }
        });
      },
      icon: LucideIcons.badgeCheck,
      selectedIcon: LucideIcons.badgeCheck,
      iconColor: Theme.of(context).primaryColor,
      title: context.t.yakiPro,
    );
  }

  DrawerItem _smartWidgetDrawerItem(MainState state, BuildContext context) {
    return DrawerItem(
      isSelected: state.mainView == MainViews.smartWidgets,
      onClicked: () {
        context.read<MainCubit>().updateIndex(MainViews.smartWidgets);
        closeMainDrawer(context);
      },
      icon: FeatureIcons.smartWidget,
      selectedIcon: FeatureIcons.smartWidget,
      title: context.t.smartWidgets.capitalizeFirst(),
    );
  }

  Row _userRow(MainState state, BuildContext context) {
    return Row(
      children: [
        _profileRow(state),
        _profileShareView(),
      ],
    );
  }

  Widget _guestRow(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: SvgPicture.asset(
        LogosIcons.logoBlack,
        colorFilter: ColorFilter.mode(
          Theme.of(context).primaryColorDark,
          BlendMode.srcIn,
        ),
      ),
    );
  }

  Expanded _profileRow(MainState state) {
    return Expanded(
      child: Builder(
        builder: (context) {
          void f() {
            YNavigator.pushPage(
              context,
              (context) => ProfileView(
                pubkey: state.pubKey,
              ),
            );
          }

          return GestureDetector(
            onTap: f,
            behavior: HitTestBehavior.translucent,
            child: MetadataProvider(
              pubkey: state.pubKey,
              child: (metadata, isNip05) => Row(
                children: [
                  ProfilePicture2(
                    size: 46,
                    image: metadata.picture,
                    pubkey: metadata.pubkey,
                    padding: 0,
                    strokeWidth: 0,
                    strokeColor: kTransparent,
                    onClicked: f,
                  ),
                  const SizedBox(
                    width: kDefaultPadding / 2,
                  ),
                  Expanded(
                    child: Row(
                      spacing: kDefaultPadding / 4,
                      children: [
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                metadata.getName(),
                                style: Theme.of(context)
                                    .textTheme
                                    .labelMedium!
                                    .copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                              Nip05Component(
                                metadata: metadata,
                                removeSpace: true,
                              ),
                            ],
                          ),
                        ),
                        const AppIcon(
                          FeatureIcons.arrowRight,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class PointsPercentage extends HookWidget {
  const PointsPercentage({
    super.key,
    required this.currentXp,
    required this.nextLevelXp,
    required this.additionalXp,
    required this.currentLevelXp,
    required this.currentLevel,
    required this.percentage,
    this.backgroundColor,
    this.size = 55,
    this.showText = true,
  });

  final int currentXp;
  final int nextLevelXp;
  final int additionalXp;
  final int currentLevelXp;
  final int currentLevel;
  final double percentage;
  final Color? backgroundColor;
  final double size;
  final bool showText;

  @override
  Widget build(BuildContext context) {
    final animationController = useAnimationController(
      duration: const Duration(seconds: 1),
    );

    final animation = Tween<double>(begin: 0, end: percentage).animate(
      CurvedAnimation(
        parent: animationController,
        curve: Curves.easeInOut,
      ),
    );

    useEffect(
      () {
        animationController.forward();
        return;
      },
      [animationController],
    );

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          _animatedCircle(animation),
          if (showText) _xpColumn(context),
        ],
      ),
    );
  }

  Positioned _animatedCircle(Animation<double> animation) {
    return Positioned.fill(
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, child) => CircularProgressIndicator(
          strokeWidth: (size * 3 / 55).clamp(2.0, 3.0),
          value: animation.value,
          color: getPercentageColor(animation.value * 100),
          strokeCap: StrokeCap.round,
          backgroundColor: backgroundColor,
        ),
      ),
    );
  }

  Center _xpColumn(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${currentXp.numeral(digits: 1)} xp',
            style: Theme.of(context).textTheme.labelSmall!.copyWith(
                  height: 1,
                  color: Theme.of(context).primaryColor,
                ),
          ),
          const SizedBox(
            height: kDefaultPadding / 8,
          ),
          Text(
            'LVL $currentLevel',
            style: Theme.of(context).textTheme.labelSmall!.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1,
                ),
          ),
        ],
      ),
    );
  }
}

class _DrawerShortcut extends StatelessWidget {
  const _DrawerShortcut({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Material(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(kDefaultPadding * 0.8),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: kDefaultPadding / 4,
              vertical: kDefaultPadding / 1.5,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: kDefaultPadding / 2.5,
              children: [
                AppIcon(
                  isSelected ? selectedIcon : icon,
                  size: 24,
                  color: theme.primaryColorDark,
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium!.copyWith(
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DrawerCard extends StatelessWidget {
  const _DrawerCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.cardColor,
      borderRadius: BorderRadius.circular(kDefaultPadding * 0.8),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (index, child) in children.indexed) ...[
            if (index > 0)
              Divider(
                height: 0,
                thickness: 0.5,
                indent: kDefaultPadding * 2.2,
                color: theme.dividerColor,
              ),
            child,
          ],
        ],
      ),
    );
  }
}

class DrawerItem extends StatelessWidget {
  const DrawerItem({
    super.key,
    required this.isSelected,
    required this.onClicked,
    required this.icon,
    required this.selectedIcon,
    required this.title,
    this.subtitle,
    this.iconColor,
    this.trailing,
  });

  final bool isSelected;
  final Function() onClicked;
  final IconData icon;
  final IconData selectedIcon;
  final String title;
  final String? subtitle;
  final Color? iconColor;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(
        highlightColor: kTransparent,
      ),
      child: ListTile(
        onTap: onClicked,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: kDefaultPadding / 1.5),
        horizontalTitleGap: kDefaultPadding / 2,
        minLeadingWidth: 0,
        visualDensity: const VisualDensity(vertical: -2),
        splashColor: kTransparent,
        leading: AppIcon(
          isSelected ? selectedIcon : icon,
          color: iconColor ?? Theme.of(context).primaryColorDark,
          size: 21,
        ),
        subtitle: subtitle == null
            ? null
            : Text(
                subtitle!,
                style: Theme.of(context).textTheme.labelMedium!.copyWith(
                      color: Theme.of(context).highlightColor,
                    ),
              ),
        title: Text(
          title,
          style: Theme.of(context).textTheme.labelLarge!.copyWith(
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
        ),
        trailing: trailing ??
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: isSelected ? 4 : 0,
              height: isSelected ? 4 : 0,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(kDefaultPadding),
                color: Theme.of(context).primaryColorDark,
              ),
            ),
      ),
    );
  }
}
