// ignore_for_file: public_member_api_docs, sort_constructors_first, unnecessary_null_comparison

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/models/metadata.dart';

import '../../logic/wallets_manager_cubit/wallets_manager_cubit.dart';
import '../../models/app_models/diverse_functions.dart';
import '../../models/article_model.dart';
import '../../utils/utils.dart';
import '../main_view/widgets/app_bar_widgets.dart' show SelectedWalletContainer;
import '../widgets/custom_icon_buttons.dart';
import '../widgets/data_providers.dart';
import '../widgets/no_content_widgets.dart';
import '../widgets/profile_picture.dart';
import 'widgets/empty_wallets.dart';
import 'widgets/wallet_balance_container.dart';

class InternalWalletsView extends HookWidget {
  InternalWalletsView({
    super.key,
  }) {
    umamiAnalytics.trackEvent(screenName: 'Wallets manager view');
  }

  final gK = GlobalKey<FormFieldState>();

  @override
  Widget build(BuildContext context) {
    useEffect(() {
      unawaited(walletManagerCubit.ensureBtcInFiat());
      return null;
    }, const []);

    final iwto = useState(InternalWalletTransactionOption.none);

    final isRefreshing = useState(false);
    final controller = useAnimationController(
      duration: const Duration(milliseconds: 300),
    );

    final animation = useMemoized(
      () {
        return Tween<double>(begin: 0, end: 60).animate(
          CurvedAnimation(parent: controller, curve: Curves.easeOut),
        );
      },
    );

    // Define the refresh logic
    Future<void> onRefresh() async {
      if (!isDesktopPlatform || !isRefreshing.value) {
        isRefreshing.value = true;
        controller.forward();
        walletManagerCubit.requestBalance();
        walletManagerCubit.getBtcInFiat();
        if (isDesktopPlatform) {
          unawaited(walletManagerCubit.getTransactions());
        }

        await Future.delayed(
          const Duration(seconds: 1),
        ).then(
          (value) {
            if (controller != null && context.mounted) {
              controller.reverse();
            }
          },
        );
        if (!isDesktopPlatform || context.mounted) {
          isRefreshing.value = false;
        }
      }
    }

    void onVerticalDragUpdate(DragUpdateDetails details) {
      if (details.primaryDelta! > 10 && !isRefreshing.value) {
        onRefresh();
      }
    }

    return FadeIn(
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          nostrRepository.mainCubit.updateIndex(MainViews.leading);
        },
        child: Padding(
          padding: EdgeInsets.only(
            left: kDefaultPadding / 2,
            right: kDefaultPadding / 2,
            top: isDesktopPlatform
                ? kDefaultPadding
                : MediaQuery.of(context).padding.top + kToolbarHeight,
          ),
          child: BlocBuilder<WalletsManagerCubit, WalletsManagerState>(
            builder: (context, state) {
              if (isDisconnected() || canRoam()) {
                return const SizedBox(
                  width: double.infinity,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      VerticalViewModeWidget(),
                    ],
                  ),
                );
              } else if (state.wallets.isEmpty) {
                return const Center(
                  child: DisconnectedWallet(),
                );
              }

              return _refreshable(context, onVerticalDragUpdate, onRefresh,
                  animation, isRefreshing, iwto);
            },
          ),
        ),
      ),
    );
  }

  RefreshIndicator _refreshable(
      BuildContext context,
      Function(DragUpdateDetails) onVerticalDragUpdate,
      Future<void> Function() onRefresh,
      Animation<double> animation,
      ValueNotifier<bool> isRefreshing,
      ValueNotifier<InternalWalletTransactionOption> iwto) {
    return RefreshIndicator(
      onRefresh: isDesktopPlatform ? onRefresh : () async {},
      color: Theme.of(context).primaryColorDark,
      child: GestureDetector(
        onVerticalDragUpdate: onVerticalDragUpdate,
        child: Column(
          children: [
            if (isDesktopPlatform)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: IconButton(
                  tooltip: context.t.refresh,
                  icon: const Icon(LucideIcons.refreshCw),
                  onPressed: isRefreshing.value ? null : onRefresh,
                ),
              ),
            _loadingCircle(animation, isRefreshing),
            // ponytail: fluid appbar has no title slot, so the wallet
            // selector lives in the view.
            if (isFluid()) ...[
              const SizedBox(height: kDefaultPadding / 2),
              const SelectedWalletContainer(),
            ],
            const SizedBox(
              height: kDefaultPadding / 2,
            ),
            _selectedWallet(),
            Expanded(
              child: WallatBalanceContainer(
                setOption: (option) => iwto.value = option,
              ),
            ),
            SizedBox(
              height: themeCubit.state.isFluid
                  ? kBottomNavigationBarHeight +
                      kDefaultPadding * 2 +
                      MediaQuery.of(context).padding.bottom / 2
                  : kDefaultPadding,
            ),
          ],
        ),
      ),
    );
  }

  Builder _selectedWallet() {
    return Builder(
      builder: (context) {
        final m = nostrRepository.currentMetadata;
        final hasWallet = m.lud06.isNotEmpty || m.lud16.isNotEmpty;

        if (hasWallet) {
          return const SizedBox.shrink();
        }

        return Container(
          width: double.infinity,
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
          margin: const EdgeInsets.only(
            bottom: kDefaultPadding / 2,
          ),
          padding: const EdgeInsets.all(kDefaultPadding / 2),
          child: Center(
            child: Column(
              children: [
                Text(
                  context.t.noWalletLinked.capitalizeFirst(),
                  style: Theme.of(context).textTheme.labelMedium!.copyWith(
                        color: Theme.of(context).highlightColor,
                      ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  AnimatedBuilder _loadingCircle(
      Animation<double> animation, ValueNotifier<bool> isRefreshing) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        return Container(
          height: animation.value,
          alignment: Alignment.center,
          child: isRefreshing.value
              ? SizedBox(
                  height: 20,
                  width: 20,
                  child: SpinKitFadingCircle(
                    color: Theme.of(context).primaryColor,
                    size: 20,
                  ),
                )
              : null,
        );
      },
    );
  }
}

class InternalWalletZapContainer extends HookWidget {
  const InternalWalletZapContainer({
    super.key,
    required this.zap,
  });

  final WalletTransactionModel zap;

  @override
  Widget build(BuildContext context) {
    final isMessageHidden = useState(true);

    return MetadataProvider(
      pubkey: zap.pubkey,
      child: (metadata, isNip05Valid) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _userProfile(context, metadata),
                const SizedBox(
                  width: kDefaultPadding / 2,
                ),
                _transactionInfo(context, metadata),
                if (zap.message.isNotEmpty) ...[
                  const SizedBox(
                    width: kDefaultPadding / 2,
                  ),
                  CustomIconButton(
                    onClicked: () {
                      isMessageHidden.value = !isMessageHidden.value;
                    },
                    icon: FeatureIcons.messageNotif,
                    size: 20,
                    backgroundColor: Theme.of(context).cardColor,
                  ),
                ]
              ],
            ),
            if (!isMessageHidden.value) ...[
              const SizedBox(
                height: kDefaultPadding / 4,
              ),
              _toggleComment(context),
            ],
          ],
        );
      },
    );
  }

  Container _toggleComment(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(left: 65),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(
          kDefaultPadding / 2,
        ),
        color: Theme.of(context).cardColor,
        border: Border.all(width: 0.3, color: Theme.of(context).dividerColor),
      ),
      padding: const EdgeInsets.all(kDefaultPadding / 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.t.comment.capitalizeFirst(),
            style: Theme.of(context).textTheme.labelMedium!.copyWith(
                  color: Theme.of(context).highlightColor,
                ),
          ),
          const SizedBox(
            height: kDefaultPadding / 4,
          ),
          Text(
            zap.message,
            style: Theme.of(context).textTheme.labelMedium!.copyWith(
                  color: Theme.of(context).primaryColorDark,
                ),
          ),
        ],
      ),
    );
  }

  Expanded _transactionInfo(BuildContext context, Metadata metadata) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.t
                .onDate(
                  date: dateFormat4.format(zap.createdAt),
                )
                .capitalizeFirst(),
            style: Theme.of(context).textTheme.labelMedium!.copyWith(
                  color: Theme.of(context).highlightColor,
                ),
          ),
          Text(
            zap.pubkey.isNotEmpty
                ? zap.isIncoming
                    ? context.t
                        .userSentSat(
                          name: metadata.getName(),
                          number: zap.amount.toStringAsFixed(0),
                        )
                        .capitalizeFirst()
                    : context.t
                        .userReceivedSat(
                          name: metadata.getName(),
                          number: zap.amount.toStringAsFixed(0),
                        )
                        .capitalizeFirst()
                : zap.isIncoming
                    ? context.t
                        .ownReceivedSat(
                          number: zap.amount.toStringAsFixed(0),
                        )
                        .capitalizeFirst()
                    : context.t
                        .ownSentSat(
                          number: zap.amount.toStringAsFixed(0),
                        )
                        .capitalizeFirst(),
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ],
      ),
    );
  }

  Stack _userProfile(BuildContext context, Metadata metadata) {
    return Stack(
      children: [
        Container(
          margin: zap.pubkey.isNotEmpty
              ? const EdgeInsets.only(bottom: 5, right: 5)
              : null,
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Theme.of(context).cardColor,
          ),
          child: zap.pubkey.isNotEmpty
              ? ProfilePicture2(
                  size: 50,
                  image: metadata.picture,
                  pubkey: metadata.pubkey,
                  padding: 0,
                  strokeWidth: 0,
                  reduceSize: true,
                  strokeColor: kTransparent,
                  onClicked: () {
                    openProfileFastAccess(
                      context: context,
                      pubkey: metadata.pubkey,
                    );
                  },
                )
              : Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Theme.of(context).cardColor,
                  ),
                  child: Center(
                    child: Icon(
                      zap.isIncoming
                          ? LucideIcons.arrowDown
                          : LucideIcons.arrowUp,
                      color: zap.isIncoming ? kGreen : kRed,
                      size: 25,
                    ),
                  ),
                ),
        ),
        if (zap.pubkey.isNotEmpty)
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Theme.of(context).cardColor,
              ),
              child: Center(
                child: Icon(
                  zap.isIncoming ? LucideIcons.arrowDown : LucideIcons.arrowUp,
                  color: zap.isIncoming ? kGreen : kRed,
                  size: 15,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
