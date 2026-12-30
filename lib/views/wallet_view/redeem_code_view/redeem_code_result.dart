import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:lottie/lottie.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../models/redeem_result.dart';
import '../../../utils/utils.dart';
import '../send_zaps_view/send_tips_invoice.dart';

String redeemResultMessage(BuildContext context, RedeemStatus status) {
  final t = context.t;
  return switch (status) {
    RedeemStatus.redeemed => t.redeemCodeSuccess,
    RedeemStatus.missingCode => t.missingCode.capitalizeFirst(),
    RedeemStatus.missingLightningAddress => t.missingLightningAddress,
    RedeemStatus.invalidLightningAddress => t.invalidLightningAddress,
    RedeemStatus.notFound => t.codeNotFound,
    RedeemStatus.tooManyWrongCodes => t.redeemTooManyWrongCodes,
    RedeemStatus.beingRedeemed => t.codeBeingRedeemed,
    RedeemStatus.alreadyRedeemed => t.codeAlreadyRedeemedDesc,
    RedeemStatus.refused => t.redeemFailed,
    RedeemStatus.paused => t.redeemPaused,
    RedeemStatus.loginNeeded => t.redeemLoginNeeded,
    RedeemStatus.loginFailed => t.widgetApiLoggedOut,
    RedeemStatus.busy => t.widgetApiBusy,
    RedeemStatus.offline => t.widgetApiOffline,
    RedeemStatus.unconfirmed => t.redeemUnconfirmedDesc,
  };
}

/// Widget for displaying zap payment results (success or failure)
class RedeemCodeResults extends HookWidget {
  const RedeemCodeResults({
    super.key,
    required this.onSwitchToOptions,
    required this.result,
  });

  final Function() onSwitchToOptions;
  final RedeemResult result;

  @override
  Widget build(BuildContext context) {
    final isSuccessful = result.isRedeemed;
    final animationController = useAnimationController(
      upperBound: isSuccessful ? 0.70 : 1,
      duration: const Duration(milliseconds: 500),
    );

    return Column(
      children: [
        _buildActionButtons(isSuccessful),
        Expanded(
          child: FadeIn(
            child: isDesktopPlatform
                ? SingleChildScrollView(
                    child: _resultContent(context, animationController))
                : _resultContent(context, animationController),
          ),
        ),
      ],
    );
  }

  Widget _resultContent(
      BuildContext context, AnimationController animationController) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: kDefaultPadding,
      children: [
        if (result.isUnsure)
          Icon(
            LucideIcons.circleAlert,
            size: isDesktopPlatform ? 80 : 10.h,
            color: Theme.of(context).primaryColor,
          )
        else
          _buildAnimationIcon(result.isRedeemed, animationController),
        _buildContent(context),
        const SizedBox(
          height: kToolbarHeight,
        ),
      ],
    );
  }

  /// Build the action buttons at the top
  Widget _buildActionButtons(bool isSuccessful) {
    return SendActionsButtons(
      onSwitchToSend: isSuccessful ? null : onSwitchToOptions,
    );
  }

  /// Build the Lottie animation icon
  Widget _buildAnimationIcon(
    bool result,
    AnimationController animationController,
  ) {
    return Lottie.asset(
      result ? LottieAnimations.redeemCode : LottieAnimations.failure,
      height: isDesktopPlatform ? (result ? 160 : 80) : (result ? 20.h : 10.h),
      fit: BoxFit.contain,
      frameRate: const FrameRate(60),
      repeat: false,
      controller: animationController,
      onLoaded: (composition) {
        animationController
          ..duration = composition.duration * (result ? 0.7 : 1)
          ..forward();
      },
    );
  }

  /// Build success content layout
  Widget _buildContent(BuildContext context) {
    final amount = result.amount;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: kDefaultPadding / 4,
      children: [
        _buildContentTitle(
          context,
          switch (result.status) {
            RedeemStatus.redeemed => context.t.congratulations,
            RedeemStatus.alreadyRedeemed => context.t.codeAlreadyRedeemed,
            RedeemStatus.unconfirmed ||
            RedeemStatus.beingRedeemed =>
              context.t.redeemUnconfirmed,
            _ => context.t.redeemingFailed,
          },
        ),
        _buildContentMessage(context),
        if (amount != null) _buildContentAmount(context, amount),
      ],
    );
  }

  /// Build success message text
  Widget _buildContentTitle(BuildContext context, String text) {
    return Text(
      text,
      style: _getTitleTextStyle(context),
      textAlign: TextAlign.center,
    );
  }

  Widget _buildContentAmount(BuildContext context, num amount) {
    return Text(
      context.t.satsEarned(amount: amount),
      style: Theme.of(context).textTheme.labelLarge!.copyWith(
            fontWeight: FontWeight.w700,
            color: Theme.of(context).primaryColor,
          ),
      textAlign: TextAlign.center,
    );
  }

  Widget _buildContentMessage(BuildContext context) {
    return Text(
      redeemResultMessage(context, result.status),
      style: _getHighlightTextStyle(context),
      textAlign: TextAlign.center,
    );
  }

  TextStyle _getTitleTextStyle(BuildContext context) {
    return Theme.of(context).textTheme.bodyLarge!.copyWith(
          fontWeight: FontWeight.w700,
        );
  }

  /// Get highlight text style
  TextStyle _getHighlightTextStyle(BuildContext context) {
    return Theme.of(context).textTheme.labelMedium!.copyWith(
          color: Theme.of(context).highlightColor,
        );
  }
}
