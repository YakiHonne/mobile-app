import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../utils/utils.dart';

class PaymentPending extends StatelessWidget {
  const PaymentPending({super.key, this.amount, this.hasTitle = true});

  final int? amount;
  final bool hasTitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: kDefaultPadding,
      children: [
        Icon(
          LucideIcons.clock,
          size: isDesktopPlatform ? 80 : 10.h,
          color: theme.primaryColor,
        ),
        if (hasTitle)
          Text(
            context.t.paymentPending,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge!.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        if (amount != null && amount! > 0)
          Row(
            spacing: kDefaultPadding / 4,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$amount',
                style: theme.textTheme.titleLarge!.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1,
                ),
              ),
              Text(
                'sats',
                style: theme.textTheme.titleMedium!.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1,
                  color: theme.highlightColor,
                ),
              ),
            ],
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: kDefaultPadding / 2),
          child: Text(
            context.t.paymentPendingDesc,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium!.copyWith(
              color: theme.highlightColor,
            ),
          ),
        ),
      ],
    );
  }
}

class PaymentCloseButton extends StatelessWidget {
  const PaymentCloseButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SizedBox(
      width: double.infinity,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          backgroundBuilder: (_, __, child) => child!,
          backgroundColor: theme.cardColor,
          side: BorderSide(color: theme.dividerColor, width: 0.5),
        ),
        child: Text(
          context.t.close.capitalizeFirst(),
          style: theme.textTheme.bodyMedium!.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
