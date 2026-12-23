import 'package:flutter/material.dart';

import '../../../utils/utils.dart';
import '../../widgets/modal_sheet_container.dart';
import 'community_common.dart';

class CommunitySignInSheet extends StatelessWidget {
  const CommunitySignInSheet({super.key, required this.host});

  final String host;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ModalSheetContainer(
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(kDefaultPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: kDefaultPadding / 2,
            children: [
              Text(
                context.t.cmSignInTitle(relay: host),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge!.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                context.t.cmSignInDesc,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelLarge!.copyWith(
                  color: theme.highlightColor,
                ),
              ),
              const SizedBox(height: kDefaultPadding / 2),
              Row(
                spacing: kDefaultPadding / 2,
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: communitySecondaryButtonStyle(context),
                      child: Text(context.t.cmNotNow),
                    ),
                  ),
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: communityPrimaryButtonStyle(context),
                      child: Text(context.t.signIn),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
