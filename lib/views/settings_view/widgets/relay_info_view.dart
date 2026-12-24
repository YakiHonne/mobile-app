// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/models/models.dart';

import '../../../utils/utils.dart';
import '../../communities_view/widgets/community_common.dart';
import '../../widgets/content_manager/dicover_settings_views/relay_settings_view.dart';
import '../../widgets/data_providers.dart';
import '../../widgets/fluid_scaffold.dart';
import '../../widgets/profile_picture.dart';
import 'relay_settings_widgets.dart';

class RelayInfoView extends HookWidget {
  RelayInfoView({
    super.key,
    required this.relayInfo,
  }) {
    umamiAnalytics.trackEvent(screenName: 'Relays info view');
  }

  final RelayInfo relayInfo;

  static const routeName = '/relayInfoView';
  static Route route(RouteSettings settings) {
    final relayInfo = settings.arguments! as RelayInfo;

    return CupertinoPageRoute(
      builder: (_) => RelayInfoView(
        relayInfo: relayInfo,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    useMemoized(() {
      metadataCubit.requestMetadata(relayInfo.pubkey);
    });
    return FluidScaffold(
      title: relayInfo.name,
      body: ListView(
        padding: EdgeInsets.symmetric(
          horizontal: communitySideInset(context, min: kDefaultPadding / 2),
          vertical: kDefaultPadding / 2,
        ).copyWith(top: kDefaultPadding / 2 + fluidScaffoldTopInset(context)),
        children: [
          _header(context),
          if (relayInfo.description.isNotEmpty) ...[
            const SizedBox(height: kDefaultPadding / 1.5),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: kDefaultPadding / 4,
              ),
              child: Text(
                relayInfo.description,
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
          ],
          const SizedBox(height: kDefaultPadding),
          _facts(context),
          if (relayInfo.nips.isNotEmpty)
            RelaySection(
              title: context.t.supportedNips.capitalizeFirst(),
              count: relayInfo.nips.length,
              children: [
                Padding(
                  padding: const EdgeInsets.all(kDefaultPadding / 1.5),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Wrap(
                      spacing: kDefaultPadding / 2.5,
                      runSpacing: kDefaultPadding / 2.5,
                      children: [
                        for (final nip in relayInfo.nips) _nip(context, nip),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          SizedBox(
            height: kDefaultPadding + MediaQuery.paddingOf(context).bottom,
          ),
        ],
      ),
    );
  }

  Widget _header(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        RelayImage(
          isSelected: false,
          url: relayInfo.url,
          relayInfo: relayInfo,
          size: 60,
        ),
        const SizedBox(width: kDefaultPadding / 1.5),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                relayInfo.name,
                style: theme.textTheme.titleLarge!.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                relayInfo.url,
                style: theme.textTheme.labelMedium!.copyWith(
                  color: theme.highlightColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _facts(BuildContext context) {
    final pubkey = relayInfo.getPubkey();
    final rows = <Widget>[
      if (pubkey.isNotEmpty)
        MetadataProvider(
          pubkey: pubkey,
          child: (metadata, _) {
            void openProfile() => openProfileFastAccess(
                  context: context,
                  pubkey: metadata.pubkey,
                );

            return RelaySettingsRow(
              leading: ProfilePicture3(
                size: 25,
                image: metadata.picture,
                pubkey: metadata.pubkey,
                padding: 0,
                strokeWidth: 0,
                strokeColor: kTransparent,
                onClicked: openProfile,
              ),
              title: metadata.getName().capitalize(),
              subtitle: context.t.owner.capitalizeFirst(),
              onTap: openProfile,
              trailing: [
                Icon(
                  LucideIcons.chevronRight,
                  size: 18,
                  color: Theme.of(context).highlightColor,
                ),
              ],
            );
          },
        ),
      if (relayInfo.contact.isNotEmpty)
        RelaySettingsRow.icon(
          icon: LucideIcons.mail,
          title: relayInfo.contact.replaceAll('mailto:', ''),
          subtitle: context.t.contact.capitalizeFirst(),
        ),
      if (relayInfo.software.isNotEmpty)
        RelaySettingsRow.icon(
          icon: LucideIcons.codeXml,
          title: relayInfo.software.split('/').last,
          subtitle: context.t.software.capitalizeFirst(),
        ),
      if (relayInfo.version.isNotEmpty)
        RelaySettingsRow.icon(
          icon: LucideIcons.tag,
          title: relayInfo.version,
          subtitle: context.t.version.capitalizeFirst(),
        ),
    ];

    return rows.isEmpty
        ? const SizedBox.shrink()
        : RelaySettingsCard(children: rows);
  }

  Widget _nip(BuildContext context, String nip) {
    final theme = Theme.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => openWebPage(
        url:
            'https://github.com/nostr-protocol/nips/blob/master/${nip.padLeft(2, '0')}.md',
      ),
      child: Container(
        constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
        padding: const EdgeInsets.symmetric(horizontal: kDefaultPadding / 2.5),
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(kDefaultPadding / 2),
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            nip,
            style: theme.textTheme.labelLarge!.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class RelayGeneralInfo extends StatelessWidget {
  const RelayGeneralInfo({
    super.key,
    required this.relayInfo,
    this.isCard = false,
  });

  final RelayInfo relayInfo;
  final bool isCard;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (relayInfo.description.isNotEmpty) ...[
          Text(
            context.t.description.capitalizeFirst(),
            style: Theme.of(context).textTheme.labelMedium!.copyWith(
                  color: Theme.of(context).highlightColor,
                ),
          ),
          const SizedBox(
            height: kDefaultPadding / 4,
          ),
          Text(
            relayInfo.description,
            style: Theme.of(context).textTheme.labelLarge!.copyWith(),
          ),
          Divider(
            thickness: 0.3,
            height: kDefaultPadding,
            color: Theme.of(context).highlightColor.withValues(alpha: 0.5),
          ),
        ],
        if (relayInfo.getPubkey().isNotEmpty) _ownerRow(context),
        if (relayInfo.contact.isNotEmpty) ...[
          const SizedBox(
            height: kDefaultPadding / 2,
          ),
          infoRow(
            context: context,
            title: context.t.contact.toUpperCase(),
            text: relayInfo.contact.replaceAll('mailto:', ''),
          ),
        ],
        if (relayInfo.software.isNotEmpty) ...[
          const SizedBox(
            height: kDefaultPadding / 2,
          ),
          infoRow(
            context: context,
            title: context.t.software.toUpperCase(),
            text: relayInfo.software.split('/').last,
          ),
        ],
        if (relayInfo.version.isNotEmpty) ...[
          const SizedBox(
            height: kDefaultPadding / 2,
          ),
          infoRow(
            context: context,
            title: context.t.version.toUpperCase(),
            text: relayInfo.version,
          ),
        ],
        if (relayInfo.nips.isNotEmpty) ...[
          Divider(
            thickness: 0.3,
            height: kDefaultPadding,
            color: Theme.of(context).highlightColor.withValues(alpha: 0.5),
          ),
          Text(
            context.t.supportedNips.toUpperCase(),
            style: Theme.of(context).textTheme.labelMedium!.copyWith(
                  fontWeight: FontWeight.w800,
                  color: Theme.of(context).highlightColor,
                ),
          ),
          const SizedBox(
            height: kDefaultPadding / 2,
          ),
          _nipsRow(),
        ]
      ],
    );
  }

  SizedBox _nipsRow() {
    return SizedBox(
      height: 35,
      child: ListView.separated(
        itemCount: relayInfo.nips.length,
        scrollDirection: Axis.horizontal,
        separatorBuilder: (context, index) => const SizedBox(
          width: kDefaultPadding / 4,
        ),
        itemBuilder: (context, index) {
          final n = relayInfo.nips[index];

          return Center(
            child: GestureDetector(
              onTap: () {
                openWebPage(
                  url:
                      'https://github.com/nostr-protocol/nips/blob/master/${n.padLeft(2, '0')}.md',
                );
              },
              child: Container(
                width: 35,
                height: 35,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isCard
                      ? Theme.of(context).scaffoldBackgroundColor
                      : Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(
                    kDefaultPadding / 4,
                  ),
                ),
                child: Text(
                  n,
                  style: Theme.of(context).textTheme.titleMedium!.copyWith(
                        color: Theme.of(context).highlightColor,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Row _ownerRow(BuildContext context) {
    return Row(
      children: [
        Text(
          context.t.owner.toUpperCase(),
          style: Theme.of(context).textTheme.labelMedium!.copyWith(
                fontWeight: FontWeight.w800,
                color: Theme.of(context).highlightColor,
              ),
        ),
        const Spacer(),
        MetadataProvider(
          pubkey: relayInfo.getPubkey(),
          child: (metadata, isNip05Valid) {
            void accessProfile() {
              openProfileFastAccess(
                context: context,
                pubkey: metadata.pubkey,
              );
            }

            return GestureDetector(
              onTap: accessProfile,
              behavior: HitTestBehavior.translucent,
              child: Row(
                children: [
                  Text(
                    metadata.getName().capitalize(),
                    style: Theme.of(context).textTheme.labelLarge!.copyWith(
                          color: Theme.of(context).primaryColor,
                        ),
                  ),
                  const SizedBox(
                    width: kDefaultPadding / 2,
                  ),
                  ProfilePicture3(
                    size: 25,
                    image: metadata.picture,
                    pubkey: metadata.pubkey,
                    padding: 0,
                    strokeWidth: 0,
                    strokeColor: kTransparent,
                    onClicked: accessProfile,
                  ),
                ],
              ),
            );
          },
        )
      ],
    );
  }

  Row infoRow({
    required BuildContext context,
    required String title,
    required String text,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.labelMedium!.copyWith(
                fontWeight: FontWeight.w800,
                color: Theme.of(context).highlightColor,
              ),
        ),
        const SizedBox(
          width: kDefaultPadding / 2,
        ),
        Flexible(
          child: Text(
            text,
            style: Theme.of(context).textTheme.labelLarge,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
