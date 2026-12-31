import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../common/nostr_features/lightning_recipient.dart';
import '../../../utils/utils.dart';
import '../../widgets/data_providers.dart';

class AddressRecipient extends StatelessWidget {
  const AddressRecipient({
    super.key,
    required this.address,
    required this.pubkey,
    required this.personHeader,
  });

  final String address;
  final String pubkey;
  final Widget Function(String picture) personHeader;

  @override
  Widget build(BuildContext context) {
    if (pubkey.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: kDefaultPadding / 1.5),
        child: _address(context),
      );
    }

    return MetadataProvider(
      pubkey: pubkey,
      child: (profile, _) {
        final theme = Theme.of(context);

        if (isAddressOf(profile, address)) {
          return Column(
            children: [
              personHeader(profile.picture),
              Text(
                profile.getName(),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium!.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                address,
                textAlign: TextAlign.center,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge!.copyWith(
                  color: theme.highlightColor,
                ),
              ),
            ],
          );
        }

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: kDefaultPadding / 1.5),
          child: Column(
            spacing: kDefaultPadding / 2,
            children: [
              _address(context),
              _card(
                context,
                Row(
                  spacing: kDefaultPadding / 2,
                  children: [
                    Icon(
                      LucideIcons.triangleAlert,
                      size: 20,
                      color: theme.primaryColor,
                    ),
                    Expanded(
                      child: Text(
                        context.t.miniAppRecipientWarning(
                          name: profile.getName(),
                        ),
                        style: theme.textTheme.labelLarge,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _address(BuildContext context) {
    final theme = Theme.of(context);

    return _card(
      context,
      Column(
        spacing: kDefaultPadding / 4,
        children: [
          Text(
            context.t.youArePaying,
            style: theme.textTheme.labelLarge!.copyWith(
              color: theme.highlightColor,
            ),
          ),
          Text(
            address,
            textAlign: TextAlign.center,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium!.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, Widget child) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(kDefaultPadding / 2),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(kDefaultPadding / 2),
        border: Border.all(color: theme.dividerColor, width: 0.5),
      ),
      child: child,
    );
  }
}
