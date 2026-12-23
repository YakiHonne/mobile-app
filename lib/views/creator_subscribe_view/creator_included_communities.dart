import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/models/models.dart';

import '../../repositories/subscriber_communities_repository.dart';
import '../../utils/utils.dart';
import '../communities_view/widgets/community_common.dart';

class CreatorIncludedCommunities extends StatelessWidget {
  const CreatorIncludedCommunities({
    super.key,
    required this.communities,
    this.loadInfo,
  });

  final List<GroupId> communities;
  final Future<GroupInfo?> Function(GroupId groupId)? loadInfo;

  @override
  Widget build(BuildContext context) {
    if (communities.isEmpty) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: kDefaultPadding / 2,
      children: [
        Text(
          context.t.cmSubIncluded,
          style: theme.textTheme.titleMedium!.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        Container(
          padding: const EdgeInsets.all(kDefaultPadding / 1.5),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(kDefaultPadding / 1.25),
            border: Border.all(color: theme.dividerColor, width: 0.5),
          ),
          child: Column(
            spacing: kDefaultPadding / 1.5,
            children: [
              Row(
                spacing: kDefaultPadding / 2,
                children: [
                  SizedBox.square(
                    dimension: _CommunityRow.avatarSize,
                    child: Icon(
                      LucideIcons.crown,
                      size: 20,
                      color: theme.primaryColor,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      context.t.cmSubIncludedPosts,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
              for (final groupId in communities)
                _CommunityRow(
                  key: ValueKey(groupId),
                  groupId: groupId,
                  loadInfo: loadInfo ?? subscriberCommunities.infoOf,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CommunityRow extends HookWidget {
  const _CommunityRow({
    super.key,
    required this.groupId,
    required this.loadInfo,
  });

  static const double avatarSize = 32;

  final GroupId groupId;
  final Future<GroupInfo?> Function(GroupId groupId) loadInfo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = useFuture(
      useMemoized(() => loadInfo(groupId), [groupId]),
    ).data;
    final savedName = info?.name.trim() ?? '';
    final name = savedName.isEmpty ? groupId.id : savedName;

    return Row(
      spacing: kDefaultPadding / 2,
      children: [
        CommunityAvatar(
          name: name,
          picture: info?.picture ?? '',
          size: avatarSize,
        ),
        Expanded(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium,
          ),
        ),
        Text(
          context.t.cmSubCommunity,
          style: theme.textTheme.labelLarge!.copyWith(
            color: theme.highlightColor,
          ),
        ),
      ],
    );
  }
}
