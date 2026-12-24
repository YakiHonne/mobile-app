import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';

import '../../../../logic/manage_community_cubit/manage_community_cubit.dart';
import '../../../../utils/bot_toast_util.dart';
import '../../../../utils/utils.dart';
import '../../../widgets/response_snackbar.dart';
import '../community_common.dart';

EdgeInsets manageTabPadding(BuildContext context) => EdgeInsets.fromLTRB(
      communitySideInset(context),
      kDefaultPadding / 2,
      communitySideInset(context),
      MediaQuery.paddingOf(context).bottom + kDefaultPadding,
    );

void showManageResult(
  BuildContext context,
  ManageResult result, {
  required String success,
}) {
  switch (result) {
    case ManageResult.done:
      BotToastUtils.showSuccess(success);
    case ManageResult.refused:
      BotToastUtils.showError(context.t.cmRefused);
    case ManageResult.signInNeeded:
      BotToastUtils.showError(context.t.cmSignInNeeded);
    case ManageResult.notSigned:
      BotToastUtils.showError(context.t.cmActionFailed);
    case ManageResult.noAnswer:
      BotToastUtils.showError(context.t.cmNoAnswer);
    case ManageResult.notAllowed:
      BotToastUtils.showError(context.t.cmNotAllowed);
    case ManageResult.alreadyMember:
      BotToastUtils.showWarning(context.t.cmAlreadyMember);
  }
}

Future<bool> confirmManageAction(
  BuildContext context, {
  required String title,
  required String description,
  required String button,
  bool isDestructive = false,
}) async {
  var isConfirmed = false;
  await showCupertinoCustomDialogue(
    context: context,
    title: title,
    description: description,
    setTitleMaxLine: true,
    setDescriptionMaxLine: true,
    buttonText: button,
    buttonTextColor:
        isDestructive ? kRed : Theme.of(context).primaryColorDark,
    onClicked: () {
      isConfirmed = true;
      Navigator.of(context, rootNavigator: true).pop();
    },
  );
  return isConfirmed && context.mounted;
}

class ManageCard extends StatelessWidget {
  const ManageCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(kDefaultPadding / 1.5),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(kDefaultPadding / 1.25),
        border: Border.all(color: theme.dividerColor, width: 0.5),
      ),
      child: child,
    );
  }
}

class ManageButton extends StatelessWidget {
  const ManageButton({
    super.key,
    required this.label,
    required this.isLoading,
    required this.onPressed,
  });

  final String label;
  final bool isLoading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: 48,
        child: TextButton(
          style: communityPrimaryButtonStyle(context),
          onPressed: isLoading ? null : onPressed,
          child: isLoading
              ? SpinKitCircle(
                  color: Theme.of(context).primaryColorDark,
                  size: 20,
                )
              : Text(label),
        ),
      );
}
