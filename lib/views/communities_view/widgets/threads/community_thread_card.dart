import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../../../models/community_models.dart';
import '../../../../utils/utils.dart';
import '../../../widgets/data_providers.dart';
import '../../../widgets/profile_picture.dart';
import 'community_thread_helpers.dart';

class CommunityThreadCard extends HookWidget {
  const CommunityThreadCard({
    super.key,
    required this.thread,
    required this.replyCount,
    required this.onShown,
    required this.onTap,
  });

  final CommunityMessage thread;
  final int? replyCount;
  final VoidCallback onShown;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          onShown();
        }
      });
      return null;
    }, [thread.event.id]);

    final theme = Theme.of(context);
    final event = thread.event;
    final radius = BorderRadius.circular(kDefaultPadding / 1.5);
    final preview = useMemoized(
      () => communityThreadPreview(event, nameOf: _nameOf),
      [event.id],
    );

    return Material(
      color: theme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: theme.dividerColor, width: 0.5),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Padding(
          padding: const EdgeInsets.all(kDefaultPadding / 1.5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                communityThreadTitle(event),
                style: theme.textTheme.titleMedium!.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (preview.isNotEmpty) ...[
                const SizedBox(height: kDefaultPadding / 5),
                Text(
                  preview,
                  style: theme.textTheme.labelLarge!.copyWith(
                    color: theme.highlightColor,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: kDefaultPadding / 2),
              Row(
                children: [
                  Expanded(child: _author(context, event)),
                  if (replyCount != null) ...[
                    const SizedBox(width: kDefaultPadding / 2),
                    Icon(
                      LucideIcons.messageCircle,
                      size: 18,
                      color: theme.highlightColor,
                    ),
                    const SizedBox(width: kDefaultPadding / 4),
                    Text(
                      '$replyCount',
                      style: theme.textTheme.labelLarge!.copyWith(
                        color: theme.highlightColor,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _nameOf(String pubkey) {
    final name = metadataCubit.state.metadataCache[pubkey]?.getName();
    return name ?? Nip19.encodePubkey(pubkey).substring(0, 10);
  }

  Widget _author(BuildContext context, Event event) {
    final theme = Theme.of(context);
    return MetadataProvider(
      key: ValueKey(event.pubkey),
      pubkey: event.pubkey,
      child: (metadata, _) => Row(
        children: [
          ProfilePicture2(
            size: 24,
            image: metadata.picture,
            pubkey: event.pubkey,
            padding: 0,
            strokeWidth: 0,
            strokeColor: kTransparent,
            onClicked: () => openProfileFastAccess(
              context: context,
              pubkey: event.pubkey,
            ),
          ),
          const SizedBox(width: kDefaultPadding / 2.5),
          Flexible(
            child: Text(
              '${metadata.getName()}, '
              '${StringUtil.formatTimeDifference(thread.date)}',
              style: theme.textTheme.labelLarge!.copyWith(
                color: theme.highlightColor,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
