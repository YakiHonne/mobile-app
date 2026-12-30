// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:responsive_framework/responsive_framework.dart';

import '../../../common/account_backup.dart';
import '../../../models/wallet_model.dart';
import '../../../routes/navigator.dart';
import '../../../utils/bot_toast_util.dart';
import '../../../utils/utils.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/secret_key_card.dart';

class ExportWalletOnCreation extends StatelessWidget {
  const ExportWalletOnCreation({super.key, required this.wallet});

  final NostrWalletConnectModel wallet;

  @override
  Widget build(BuildContext context) {
    final isTablet = ResponsiveBreakpoints.of(context).largerThan(MOBILE);

    return Container(
      width: isDesktopPlatform ? 520 : (isTablet ? 50.w : double.infinity),
      margin: const EdgeInsets.all(kDefaultPadding),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(kDefaultPadding),
      ),
      padding: const EdgeInsets.all(kDefaultPadding),
      child: Column(
        spacing: kDefaultPadding / 2,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            context.t.walletConnectionString,
            style: Theme.of(context).textTheme.titleMedium!.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          Text(
            context.t.walletConnectionStringDesc,
            style: Theme.of(context).textTheme.labelLarge!.copyWith(
                  color: Theme.of(context).primaryColor,
                  fontWeight: FontWeight.w600,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(
            height: kDefaultPadding / 4,
          ),
          Column(
            children: [
              Row(
                spacing: kDefaultPadding / 4,
                children: [
                  _export(context),
                  _copy(context),
                ],
              ),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => YNavigator.pop(context),
                  style: TextButton.styleFrom(
                    backgroundBuilder: (_, __, child) => child!,
                    visualDensity: VisualDensity.comfortable,
                    side: const BorderSide(
                      color: kRed,
                    ),
                  ),
                  child: Text(
                    context.t.cancel.capitalizeFirst(),
                    style: Theme.of(context).textTheme.labelLarge!.copyWith(
                          color: kRed,
                        ),
                  ),
                ),
              ),
            ],
          )
        ],
      ),
    );
  }

  Expanded _copy(BuildContext context) {
    return Expanded(
      child: TextButton.icon(
        style: TextButton.styleFrom(
          backgroundBuilder: (_, __, child) => child!,
          visualDensity: VisualDensity.comfortable,
          backgroundColor: Theme.of(context).cardColor,
        ),
        onPressed: () {
          Clipboard.setData(
            ClipboardData(text: wallet.connectionString),
          );

          BotToastUtils.showSuccess(
            context.t.nwcCopied.capitalize(),
          );
        },
        label: AppIcon(
          FeatureIcons.copy,
          size: 20,
          color: Theme.of(context).primaryColorDark,
        ),
        icon: Text(
          context.t.copy.capitalizeFirst(),
        ),
      ),
    );
  }

  Expanded _export(BuildContext context) {
    return Expanded(
      child: TextButton.icon(
        onPressed: () async {
          final backup = AccountBackup(
            pubkey: '',
            signer: AppSigner.nSec,
            wallets: [wallet],
          );
          if (await saveBackup([backup]) && context.mounted) {
            YNavigator.pop(context);
          }
        },
        style: TextButton.styleFrom(
          backgroundBuilder: (_, __, child) => child!,
          visualDensity: VisualDensity.comfortable,
          backgroundColor: Theme.of(context).cardColor,
        ),
        label: AppIcon(
          FeatureIcons.export,
          size: 20,
          color: Theme.of(context).primaryColorDark,
        ),
        icon: Text(context.t.export),
      ),
    );
  }
}
