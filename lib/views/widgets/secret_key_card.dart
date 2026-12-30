import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../common/account_backup.dart';
import '../../utils/bot_toast_util.dart';
import '../../utils/utils.dart';

class SecretKeyStep extends StatelessWidget {
  const SecretKeyStep({super.key, required this.account});

  final AccountBackup account;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: kDefaultPadding / 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: kDefaultPadding / 1.5,
          children: [
            Icon(LucideIcons.keyRound, size: 28, color: theme.primaryColor),
            Text(
              context.t.saveKeyTitle,
              style: theme.textTheme.titleLarge!.copyWith(
                fontWeight: FontWeight.w800,
              ),
              textAlign: TextAlign.center,
            ),
            Text(
              context.t.saveKeyDesc,
              style: theme.textTheme.bodyMedium!.copyWith(
                color: theme.highlightColor,
              ),
              textAlign: TextAlign.center,
            ),
            _SecretKeyField(nsec: account.nsec!),
            BackupActions(accounts: [account]),
            Text(
              context.t.saveKeyHint,
              style: theme.textTheme.labelMedium!.copyWith(
                color: theme.highlightColor,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _SecretKeyField extends HookWidget {
  const _SecretKeyField({required this.nsec});

  final String nsec;

  @override
  Widget build(BuildContext context) {
    final isShown = useState(false);

    return Container(
      padding: const EdgeInsetsDirectional.only(start: kDefaultPadding / 1.5),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(kDefaultPadding / 1.5),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              isShown.value ? nsec : 'nsec1 ${'•' * 16}',
              textDirection: TextDirection.ltr,
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
          IconButton(
            tooltip: context.t.mySecretKey,
            onPressed: () => isShown.value = !isShown.value,
            icon: Icon(
              isShown.value ? LucideIcons.eyeOff : LucideIcons.eye,
              size: 20,
              color: Theme.of(context).primaryColorDark,
            ),
          ),
        ],
      ),
    );
  }
}

class BackupActions extends StatelessWidget {
  const BackupActions({super.key, required this.accounts});

  final List<AccountBackup> accounts;

  @override
  Widget build(BuildContext context) {
    final single = accounts.length == 1 ? accounts.single : null;

    return Row(
      spacing: kDefaultPadding / 2,
      children: [
        if (single?.nsec case final nsec?)
          Expanded(
            child: _button(
              context,
              icon: LucideIcons.copy,
              label: context.t.saveKeyCopy,
              onPressed: () {
                Clipboard.setData(ClipboardData(text: nsec));
                BotToastUtils.showSuccess(context.t.pomKeyCopied);
              },
            ),
          ),
        Expanded(
          child: _button(
            context,
            icon: LucideIcons.download,
            label:
                single != null ? context.t.saveKeyFile : context.t.saveKeyAll,
            onPressed: () => saveBackup(accounts),
          ),
        ),
      ],
    );
  }

  Widget _button(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    final theme = Theme.of(context);

    return TextButton.icon(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        backgroundBuilder: (_, __, child) => child!,
        backgroundColor: theme.cardColor,
        foregroundColor: theme.primaryColorDark,
      ),
      icon: Icon(icon, size: 18, color: theme.primaryColorDark),
      label: Text(
        label,
        textAlign: TextAlign.center,
        style: theme.textTheme.labelLarge,
      ),
    );
  }
}

bool _isSaving = false;

Future<bool> saveBackup(List<AccountBackup> accounts) async {
  if (_isSaving) {
    return false;
  }
  _isSaving = true;
  final isSaved =
      await AccountBackup.save(accounts).whenComplete(() => _isSaving = false);
  if (isSaved) {
    BotToastUtils.showSuccess(t.saveKeySaved);
  } else {
    BotToastUtils.showError(t.saveKeyFailed);
  }
  return isSaved;
}
