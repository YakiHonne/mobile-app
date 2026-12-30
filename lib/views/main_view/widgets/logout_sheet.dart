import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../common/account_backup.dart';
import '../../../utils/theme/custom/buttons_theme.dart';
import '../../../utils/utils.dart';
import '../../widgets/data_providers.dart';
import '../../widgets/dotted_container.dart';
import '../../widgets/modal_sheet_container.dart';
import '../../widgets/profile_picture.dart';
import '../../widgets/secret_key_card.dart';

Future<bool> confirmLogout(
  BuildContext context,
  List<AccountBackup> accounts, {
  bool isAll = false,
}) async =>
    await showAdaptiveModal<bool>(
      context,
      backgroundColor: kTransparent,
      builder: (_) => LogoutSheet(accounts: accounts, isAll: isAll),
    ) ??
    false;

class LogoutSheet extends HookWidget {
  const LogoutSheet({super.key, required this.accounts, this.isAll = false});

  final List<AccountBackup> accounts;
  final bool isAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSaved = useState(false);
    final toSave = accounts.where((a) => a.hasSecrets).toList();
    final keys = accounts.where((a) => a.hasKey).length;
    final canLogout = toSave.isEmpty || isSaved.value;

    return ModalSheetContainer(
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(kDefaultPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: kDefaultPadding / 1.5,
            children: [
              const Center(child: ModalBottomSheetHandle(padding: 0)),
              Text(
                _title(context, keys, toSave.isNotEmpty),
                style: theme.textTheme.titleMedium!.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              Text(
                _description(context, keys, toSave.isNotEmpty),
                style: theme.textTheme.bodyMedium!.copyWith(
                  color: theme.highlightColor,
                ),
                textAlign: TextAlign.center,
              ),
              for (final account in accounts) _AccountRow(account: account),
              if (toSave.isNotEmpty) ...[
                BackupActions(accounts: toSave),
                _SavedCheck(
                  label: keys == 0
                      ? context.t.logoutWalletsSaved
                      : keys == 1
                          ? context.t.logoutKeySaved
                          : context.t.logoutKeysSaved,
                  isChecked: isSaved.value,
                  onChanged: (value) => isSaved.value = value,
                ),
              ],
              TextButton(
                style: _logoutStyle(context, isActive: canLogout),
                onPressed:
                    canLogout ? () => Navigator.pop(context, true) : null,
                child: Text(
                  isAll ? context.t.logoutAllAction : context.t.logout,
                ),
              ),
              OutlinedButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(context.t.cancel.capitalizeFirst()),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _title(BuildContext context, int keys, bool hasSecrets) {
    if (!hasSecrets) {
      return context.t.logoutTitle;
    }
    return switch (keys) {
      0 => context.t.logoutWalletsTitle,
      1 => context.t.logoutKeyTitle,
      _ => context.t.logoutKeysTitle,
    };
  }

  String _description(BuildContext context, int keys, bool hasSecrets) {
    if (keys > 0) {
      return keys == 1 ? context.t.logoutKeyDesc : context.t.logoutKeysDesc;
    }
    if (hasSecrets) {
      return context.t.exportWalletsDesc;
    }
    if (accounts.length != 1) {
      return context.t.logoutNoKeysDesc;
    }
    final signer = accounts.single.signer;
    return signer == AppSigner.nPub
        ? context.t.logoutViewOnlyDesc
        : context.t.logoutExternalDesc(name: signer.name);
  }

  ButtonStyle _logoutStyle(BuildContext context, {required bool isActive}) {
    final theme = Theme.of(context);
    final background = isActive ? kRed : theme.cardColor;
    final foreground = isActive ? kWhite : theme.highlightColor;

    return isFluid()
        ? TbuttonsTheme.solidTextButtonStyle(
            background,
            foregroundColor: foreground,
          )
        : TextButton.styleFrom(
            backgroundColor: background,
            foregroundColor: foreground,
            disabledBackgroundColor: background,
            disabledForegroundColor: foreground,
          );
  }
}

class _SavedCheck extends StatelessWidget {
  const _SavedCheck({
    required this.label,
    required this.isChecked,
    required this.onChanged,
  });

  final String label;
  final bool isChecked;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return MergeSemantics(
      child: Semantics(
        checked: isChecked,
        enabled: true,
        child: InkWell(
          onTap: () => onChanged(!isChecked),
          borderRadius: BorderRadius.circular(kDefaultPadding / 2),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: kDefaultPadding / 2),
            child: Row(
              spacing: kDefaultPadding / 2,
              children: [
                Icon(
                  isChecked ? LucideIcons.squareCheck : LucideIcons.square,
                  size: 22,
                  color: isChecked ? theme.primaryColor : theme.highlightColor,
                ),
                Expanded(
                  child: Text(label, style: theme.textTheme.bodyMedium),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({required this.account});

  final AccountBackup account;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return MetadataProvider(
      pubkey: account.pubkey,
      child: (metadata, _) => Container(
        padding: const EdgeInsets.all(kDefaultPadding / 1.5),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(kDefaultPadding / 1.5),
        ),
        child: Row(
          spacing: kDefaultPadding / 2,
          children: [
            ProfilePicture3(
              size: 36,
              image: metadata.picture,
              pubkey: account.pubkey,
              padding: 0,
              strokeWidth: 0,
              reduceSize: true,
              strokeColor: kTransparent,
              onClicked: () {},
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    metadata.getName(),
                    style: theme.textTheme.labelLarge!.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    _details(context),
                    style: theme.textTheme.labelMedium!.copyWith(
                      color: theme.highlightColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _details(BuildContext context) => [
        if (account.hasKey)
          context.t.logoutHasKey
        else if (account.signer == AppSigner.nPub)
          context.t.logoutViewOnly
        else
          context.t.logoutSignsWith(name: account.signer.name),
        if (account.wallets.isNotEmpty)
          context.t.logoutWalletCount(count: account.wallets.length),
      ].join(' · ');
}
