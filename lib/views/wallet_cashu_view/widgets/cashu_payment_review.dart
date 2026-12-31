import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../logic/cashu_wallet_manager_cubit/cashu_payment.dart';
import '../../../utils/utils.dart';

class CashuPaymentReview extends StatelessWidget {
  const CashuPaymentReview({
    super.key,
    required this.request,
    required this.mintName,
    required this.amountDisplay,
  });

  final CashuPaymentRequest request;
  final String mintName;
  final Widget amountDisplay;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: kDefaultPadding,
            children:
                request.isFeeTooHigh ? _refusal(context) : _details(context),
          ),
        ),
      ),
    );
  }

  List<Widget> _details(BuildContext context) {
    final theme = Theme.of(context);
    final quote = request.quote;

    return [
      amountDisplay,
      Container(
        padding: const EdgeInsets.symmetric(horizontal: kDefaultPadding / 2),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(kDefaultPadding / 2),
          border: Border.all(color: theme.dividerColor, width: 0.5),
        ),
        child: Column(
          children: [
            _row(context, context.t.amount, '${quote.amount} sats'),
            const Divider(height: 0, thickness: 0.5),
            _row(context, context.t.mintFeeAtMost, '${quote.fee} sats'),
            const Divider(height: 0, thickness: 0.5),
            _row(context, context.t.totalAtMost, '${quote.total} sats'),
            const Divider(height: 0, thickness: 0.5),
            _row(context, context.t.from, mintName),
          ],
        ),
      ),
      Text(
        context.t.mintFeeReturned,
        textAlign: TextAlign.center,
        style: theme.textTheme.labelLarge!.copyWith(
          color: theme.highlightColor,
        ),
      ),
    ];
  }

  Widget _row(BuildContext context, String title, String value) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: kDefaultPadding / 2),
      child: Row(
        spacing: kDefaultPadding / 2,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              title,
              style: theme.textTheme.labelLarge!.copyWith(
                color: theme.highlightColor,
              ),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.labelLarge!.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _refusal(BuildContext context) {
    final theme = Theme.of(context);
    final quote = request.quote;

    return [
      Icon(
        LucideIcons.triangleAlert,
        size: isDesktopPlatform ? 80 : 10.h,
        color: kRed,
      ),
      Text(
        context.t.mintFeeTooHigh,
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyLarge!.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      Text(
        context.t.mintFeeTooHighDesc(
          fee: quote.fee,
          amount: quote.amount,
          limit: request.feeLimit,
        ),
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyMedium,
      ),
      Text(
        context.t.tryAnotherMint,
        textAlign: TextAlign.center,
        style: theme.textTheme.labelLarge!.copyWith(
          color: theme.highlightColor,
        ),
      ),
    ];
  }
}
