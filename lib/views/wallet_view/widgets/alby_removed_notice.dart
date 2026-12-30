import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:responsive_framework/responsive_framework.dart';

import '../../../utils/utils.dart';
import '../../widgets/modal_with_blur.dart';
import 'wallet_options_view.dart';

class AlbyRemovedNotice extends HookWidget {
  const AlbyRemovedNotice({
    super.key,
    required this.activeWallet,
    required this.onSeen,
    required this.onClosed,
  });

  final String activeWallet;
  final VoidCallback onSeen;
  final VoidCallback onClosed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isTablet = ResponsiveBreakpoints.of(context).largerThan(MOBILE);

    useEffect(() => onClosed, const []);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _close(context);
        }
      },
      child: Container(
        width: isDesktopPlatform ? 520 : (isTablet ? 50.w : double.infinity),
        margin: const EdgeInsets.all(kDefaultPadding),
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(kDefaultPadding),
          border: Border.all(color: theme.dividerColor, width: 0.5),
        ),
        padding: const EdgeInsets.all(kDefaultPadding),
        child: SingleChildScrollView(
          child: Column(
            spacing: kDefaultPadding / 2,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                LucideIcons.wallet,
                size: 30,
                color: theme.primaryColorDark,
              ),
              Text(
                context.t.albyRemovedTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium!.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                context.t.albyRemovedDesc,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium!.copyWith(
                  color: theme.highlightColor,
                ),
              ),
              if (activeWallet.isNotEmpty) _activeWallet(context),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => _addWallet(context),
                  child: Text(context.t.addWallet.capitalizeFirst()),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => _close(context),
                  style: TextButton.styleFrom(
                    backgroundBuilder: (_, __, child) => child!,
                    backgroundColor: theme.cardColor,
                  ),
                  child: Text(
                    context.t.close.capitalizeFirst(),
                    style: theme.textTheme.labelLarge,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _activeWallet(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(kDefaultPadding / 2),
      ),
      padding: const EdgeInsets.all(kDefaultPadding / 2),
      child: Row(
        spacing: kDefaultPadding / 2,
        children: [
          const Icon(LucideIcons.check, size: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.t.albyRemovedNowUsing,
                  style: theme.textTheme.labelMedium!.copyWith(
                    color: theme.highlightColor,
                  ),
                ),
                Text(
                  activeWallet,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _close(BuildContext context) {
    onSeen();
    Navigator.of(context).pop();
  }

  void _addWallet(BuildContext context) {
    final navigator = Navigator.of(context);
    _close(context);
    showBlurredModal(context: navigator.context, view: const WalletOptions());
  }
}
