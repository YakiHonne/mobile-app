import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';

import '../../../utils/utils.dart';
import '../community_page.dart';
import 'community_common.dart';

class CommunityLinkCard extends HookWidget {
  const CommunityLinkCard({super.key, required this.link});

  final GroupLink link;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final groupId = link.groupId;
    final preview = useFuture(
      useMemoized(() => communitiesRepository.previewOf(groupId), [groupId]),
    ).data;
    final info = preview?.info;
    final name = info == null || info.name.isEmpty ? groupId.id : info.name;
    final count = preview?.membersCount;

    void open() =>
        openCommunity(context, groupId, inviteCode: link.inviteCode);

    return GestureDetector(
      onTap: open,
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: kDefaultPadding / 4),
        padding: const EdgeInsets.all(kDefaultPadding / 1.5),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(kDefaultPadding / 1.5),
          border: Border.all(color: theme.dividerColor, width: 0.5),
        ),
        child: Row(
          spacing: kDefaultPadding / 2,
          children: [
            CommunityAvatar(name: name, picture: info?.picture ?? '', size: 44),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall!.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    count == null
                        ? groupId.host
                        : communityMembersLabel(context, count),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium!.copyWith(
                      color: theme.highlightColor,
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: open,
              style: communitySecondaryButtonStyle(context),
              child: Text(context.t.open.capitalizeFirst()),
            ),
          ],
        ),
      ),
    );
  }
}
