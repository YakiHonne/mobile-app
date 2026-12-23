import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/models/models.dart';

import '../../../logic/communities_cubit/communities_cubit.dart';
import '../../../logic/discover_communities_cubit/discover_ranking.dart';
import '../../../models/app_models/diverse_functions.dart';
import '../../../repositories/communities_repository.dart';
import '../../../utils/utils.dart';
import '../../widgets/data_providers.dart';
import '../../widgets/profile_picture.dart';
import '../community_page.dart';
import 'community_common.dart';
import 'community_join_messages.dart';

class CommunityCard extends StatelessWidget {
  const CommunityCard({
    super.key,
    required this.community,
    this.isForSubscribers = false,
  });

  final DiscoverCommunity community;
  final bool isForSubscribers;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = community.info;
    final about = info.about.replaceAll(RegExp(r'\s+'), ' ').trim();
    final isPublic = info.type == CommunityType.public;
    final count = community.membersCount;

    return InkWell(
      splashColor: kTransparent,
      highlightColor: kTransparent,
      onTap: () => openCommunity(context, community.groupId),
      child: Container(
        padding: const EdgeInsets.all(kDefaultPadding / 1.5),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(kDefaultPadding / 1.25),
          border: Border.all(color: theme.dividerColor, width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: kDefaultPadding / 1.75,
          children: [
            Row(
              spacing: kDefaultPadding / 1.75,
              children: [
                CommunityAvatar(
                  name: community.name,
                  picture: info.picture,
                  size: 46,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: kDefaultPadding / 8,
                    children: [
                      Text(
                        community.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall!.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Row(
                        spacing: kDefaultPadding / 4,
                        children: [
                          Icon(
                            isForSubscribers
                                ? LucideIcons.crown
                                : isPublic
                                    ? LucideIcons.globe
                                    : LucideIcons.lock,
                            size: 12,
                            color: isForSubscribers
                                ? theme.primaryColor
                                : theme.highlightColor,
                          ),
                          Expanded(
                            child: Text(
                              [
                                if (isForSubscribers)
                                  context.t.cmSubType
                                else
                                  communityTypeLabel(context, info),
                                if (count != null)
                                  communityMembersLabel(context, count),
                              ].join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelMedium!.copyWith(
                                color: theme.highlightColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                _CardButton(
                  community: community,
                  isPublic: isPublic,
                  isForSubscribers: isForSubscribers,
                ),
              ],
            ),
            if (about.isNotEmpty)
              Text(
                about,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge,
              ),
            _Details(community: community),
          ],
        ),
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.community});

  static const double _size = 20;
  static const double _step = 13;

  final DiscoverCommunity community;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final followers = community.followers;
    final shown = followers.take(3).toList();
    final style = theme.textTheme.labelMedium!.copyWith(
      color: theme.highlightColor,
    );

    return Row(
      spacing: kDefaultPadding / 3,
      children: [
        if (shown.isNotEmpty)
          IgnorePointer(
            child: SizedBox(
              width: _size + _step * (shown.length - 1),
              height: _size,
              child: Stack(
                children: [
                  for (final (index, pubkey) in shown.indexed)
                    PositionedDirectional(
                      start: _step * index,
                      child: MetadataProvider(
                        key: ValueKey(pubkey),
                        pubkey: pubkey,
                        loadNip05: false,
                        child: (metadata, _) => ProfilePicture2(
                          size: _size,
                          image: metadata.picture,
                          pubkey: pubkey,
                          padding: 0,
                          strokeWidth: 1,
                          strokeColor: Color.alphaBlend(
                            theme.cardColor,
                            theme.scaffoldBackgroundColor,
                          ),
                          onClicked: () {},
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        if (followers.isNotEmpty)
          Flexible(
            child: Text(
              context.t.cmYouFollow(number: '${followers.length}'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
        Icon(LucideIcons.server, size: 12, color: theme.highlightColor),
        Flexible(
          flex: followers.isEmpty ? 1 : 2,
          child: Text(
            community.groupId.host,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
      ],
    );
  }
}

class _CardButton extends HookWidget {
  const _CardButton({
    required this.community,
    required this.isPublic,
    required this.isForSubscribers,
  });

  final bool isForSubscribers;
  final DiscoverCommunity community;
  final bool isPublic;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isJoining = useState(false);
    final groupId = community.groupId;
    Future<void> join() async {
      isJoining.value = true;
      var status = CommunityJoinStatus.noAnswer;
      try {
        status = await communitiesRepository.join(
          groupId,
          name: community.name,
        );
      } catch (e) {
        lg.e('joining community failed: $e');
      }
      if (!context.mounted) {
        return;
      }
      isJoining.value = false;
      if (status == CommunityJoinStatus.signInNeeded) {
        openCommunity(context, groupId);
        return;
      }
      showCommunityJoinResult(context, status);
      if (status == CommunityJoinStatus.joined ||
          status == CommunityJoinStatus.joinedListNotSaved) {
        openCommunity(context, groupId);
      }
    }

    return BlocSelector<CommunitiesCubit, CommunitiesState, bool>(
      bloc: communitiesCubit,
      selector: (_) => communitiesRepository.isInList(groupId),
      builder: (context, isInList) {
        final canJoin = isPublic && !isInList;
        return TextButton(
          style: TextButton.styleFrom(
            visualDensity: VisualDensity.compact,
            shape: const StadiumBorder(),
            backgroundColor: canJoin
                ? theme.primaryColor
                : theme.primaryColorDark.withValues(alpha: 0.1),
            foregroundColor: canJoin ? kWhite : theme.primaryColorDark,
            backgroundBuilder: (_, __, child) => child!,
          ),
          onPressed: () {
            if (!canJoin) {
              openCommunity(context, groupId);
            } else if (!isJoining.value) {
              doIfCanSign(func: join, context: context);
            }
          },
          child: Stack(
            alignment: Alignment.center,
            children: [
              Visibility.maintain(
                visible: !isJoining.value,
                child: Text(
                  canJoin
                      ? context.t.cmJoin
                      : isForSubscribers && !isInList
                          ? context.t.creator_subscribe.capitalizeFirst()
                          : context.t.open.capitalizeFirst(),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              if (isJoining.value)
                SpinKitCircle(
                  color: canJoin ? kWhite : theme.primaryColorDark,
                  size: 18,
                ),
            ],
          ),
        );
      },
    );
  }
}
