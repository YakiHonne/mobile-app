import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../utils/utils.dart';

class PremiumMarkedTile extends StatelessWidget {
  const PremiumMarkedTile({
    super.key,
    required this.isPremium,
    required this.child,
  });

  final bool isPremium;
  final Widget child;

  @override
  Widget build(BuildContext context) => !isPremium
      ? child
      : Stack(
          fit: StackFit.expand,
          children: [
            child,
            const PositionedDirectional(
              top: kDefaultPadding / 5,
              start: kDefaultPadding / 5,
              child: IgnorePointer(child: PremiumMark()),
            ),
          ],
        );
}

class PremiumMark extends StatelessWidget {
  const PremiumMark({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
        label: context.t.premium,
        child: Container(
          padding: const EdgeInsets.all(kDefaultPadding / 5),
          decoration: BoxDecoration(
            color: kBlack.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(kDefaultPadding / 5),
          ),
          child: const Icon(
            LucideIcons.crown,
            color: kPremiumColor,
            size: 16,
          ),
        ),
      );
}

class PremiumPostNotice extends StatelessWidget {
  const PremiumPostNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        kDefaultPadding / 1.5,
        kDefaultPadding / 2,
        kDefaultPadding / 1.5,
        0,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: kDefaultPadding / 2,
        children: [
          Icon(LucideIcons.crown, size: 18, color: theme.primaryColorDark),
          Expanded(
            child: Text(
              context.t.premiumPostNotice,
              style: theme.textTheme.labelMedium!.copyWith(
                color: theme.highlightColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
