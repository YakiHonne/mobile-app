import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../../common/common_regex.dart';
import '../../../logic/communities_cubit/communities_cubit.dart';
import '../../../logic/community_room_cubit/community_timeline.dart';
import '../../../logic/metadata_cubit/metadata_cubit.dart';
import '../../../models/app_models/diverse_functions.dart';
import '../../../models/community_models.dart';
import '../../../utils/utils.dart';
import '../communities_view.dart';
import '../community_page.dart';
import 'chat/community_preview_text.dart';
import 'community_common.dart';

class YourCommunitiesList extends StatelessWidget {
  const YourCommunitiesList({super.key});

  @override
  Widget build(BuildContext context) {
    if (!canSign()) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: CommunityNotice(
          icon: LucideIcons.users,
          title: context.t.cmTitle,
          description: context.t.cmLoginDesc,
          actionLabel: context.t.login.capitalizeFirst(),
          onAction: () => doIfCanSign(func: () {}, context: context),
        ),
      );
    }

    return BlocBuilder<CommunitiesCubit, CommunitiesState>(
      bloc: communitiesCubit,
      builder: (context, state) {
        if (state.communities.isNotEmpty) {
          return SliverList.separated(
            itemCount: state.communities.length,
            separatorBuilder: (_, __) =>
                const Divider(thickness: 0.5, height: 0),
            itemBuilder: (context, index) {
              final entry = state.communities[index];
              return _CommunityRow(
                key: ValueKey(entry.groupId),
                entry: entry,
                isLoading: state.isLoading,
              );
            },
          );
        }

        return SliverFillRemaining(
          hasScrollBody: false,
          child: _placeholder(context, state),
        );
      },
    );
  }

  Widget _placeholder(BuildContext context, CommunitiesState state) {
    if (state.isListLoaded) {
      return CommunityNotice(
        icon: LucideIcons.users,
        title: context.t.cmEmptyTitle,
        description: context.t.cmEmptyDesc,
        actionLabel: context.t.cmFind,
        onAction: () => communitiesTabIndex.value = 1,
      );
    }
    if (state.isLoading) {
      return Center(
        child: SpinKitCircle(
          size: 30,
          color: Theme.of(context).primaryColorDark,
        ),
      );
    }
    return CommunityNotice(
      icon: LucideIcons.cloudOff,
      title: context.t.cmNotLoaded,
      actionLabel: context.t.tryAgain.capitalizeFirst(),
      onAction: communitiesCubit.refresh,
    );
  }
}

class _CommunityRow extends HookWidget {
  const _CommunityRow({
    super.key,
    required this.entry,
    required this.isLoading,
  });

  final CommunityEntry entry;
  final bool isLoading;

  static String _withoutMentions(
    String text,
    String Function(String pubkey) nameOf,
  ) =>
      text.replaceAllMapped(userRegex, (match) {
        final pubkey = getPtags(match.group(0)!).firstOrNull;
        return pubkey == null ? '@…' : '@${nameOf(pubkey)}';
      });

  String _messagePreview(
    BuildContext context,
    Event event,
    String Function(String pubkey) nameOf,
  ) {
    final content = CommunityTimeline().messageOf(event).text;
    final (label, body) = switch (event.kind) {
      EventKind.NIP88_POLL => (context.t.cmPoll, content),
      EventKind.ZAP_GOAL => (context.t.cmZapGoal, content),
      EventKind.CALENDAR_DATE_EVENT || EventKind.CALENDAR_TIME_EVENT => (
          context.t.cmEvent,
          communityTagValue(event, 'title') ?? '',
        ),
      _ => (null, content),
    };
    final clean = _withoutMentions(communityMediaAsWords(context, body), nameOf)
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final text = [
      if (label != null) label,
      if (clean.isNotEmpty) clean,
    ].join(': ');

    return event.pubkey == currentSigner?.getPublicKey()
        ? context.t.cmYouPrefix(text: text)
        : '${nameOf(event.pubkey)}: $text';
  }

  String _preview(
    BuildContext context,
    String Function(String pubkey) nameOf,
  ) {
    if (!entry.isReachable) {
      return context.t.cmRelayOffline;
    }
    final last = entry.lastMessage;
    if (last != null) {
      return _messagePreview(context, last, nameOf);
    }
    final info = entry.info;
    if (isLoading || info == null) {
      return '';
    }
    return info.isPrivate &&
            communitiesRepository.shouldAskToSignIn(entry.groupId.relay)
        ? context.t.cmSignInNeeded
        : context.t.cmNoMessages;
  }

  String _time(BuildContext context, Event event) {
    final date = DateTime.fromMillisecondsSinceEpoch(event.createdAt * 1000);
    final now = DateTime.now();
    final day = DateTime(date.year, date.month, date.day);
    final localizations = MaterialLocalizations.of(context);
    if (day == DateTime(now.year, now.month, now.day)) {
      return localizations.formatTimeOfDay(
        TimeOfDay.fromDateTime(date),
        alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
      );
    }
    if (day == DateTime(now.year, now.month, now.day - 1)) {
      return context.t.cmYesterday;
    }
    return date.year == now.year
        ? localizations.formatShortMonthDay(date)
        : localizations.formatCompactDate(date);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final last = entry.lastMessage;
    final info = entry.info;

    final people = useMemoized(
      () => last == null
          ? const <String>{}
          : {
              last.pubkey,
              ...getPtags(CommunityTimeline().messageOf(last).text),
            },
      [last?.id],
    );

    useEffect(() {
      people.forEach(metadataCubit.requestMetadata);
      return null;
    }, [people]);

    String nameOf(String pubkey) =>
        (metadataCubit.state.metadataCache[pubkey] ??
                Metadata.empty(pubkey: pubkey))
            .getName();

    context.select<MetadataCubit, String>(
      (_) => people.map(nameOf).join('\n'),
    );
    final preview = _preview(context, nameOf);

    final details = [
      if (entry.membersCount != null)
        communityMembersLabel(context, entry.membersCount!)
      else if (info != null)
        communityTypeLabel(context, info),
      entry.groupId.host,
    ].join(', ');

    return InkWell(
      onTap: () => openCommunity(context, entry.groupId),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: kDefaultPadding / 1.5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: kDefaultPadding / 1.5,
          children: [
            CommunityAvatar(name: entry.name, picture: info?.picture ?? ''),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: kDefaultPadding / 8,
                children: [
                  Row(
                    spacing: kDefaultPadding / 2,
                    children: [
                      Expanded(child: _name(context)),
                      if (last != null)
                        Text(
                          _time(context, last),
                          style: theme.textTheme.labelMedium!.copyWith(
                            color: entry.isUnread
                                ? theme.primaryColor
                                : theme.highlightColor,
                          ),
                        ),
                    ],
                  ),
                  Row(
                    spacing: kDefaultPadding / 2,
                    children: [
                      Expanded(
                        child: Text(
                          preview,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge!.copyWith(
                            color:
                                entry.isUnread ? null : theme.highlightColor,
                          ),
                        ),
                      ),
                      if (entry.isUnread)
                        Semantics(
                          label: context.t.cmNewMessages,
                          child: Container(
                            width: kDefaultPadding / 2,
                            height: kDefaultPadding / 2,
                            decoration: BoxDecoration(
                              color: theme.primaryColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                  Text(
                    details,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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

  Widget _name(BuildContext context) {
    final theme = Theme.of(context);
    final info = entry.info;

    return Row(
      spacing: kDefaultPadding / 4,
      children: [
        Flexible(
          child: Text(
            entry.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall!.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (info != null && info.type != CommunityType.public)
          Icon(
            LucideIcons.lock,
            size: 14,
            color: theme.highlightColor,
            semanticLabel: communityTypeLabel(context, info),
          ),
        if (entry.isMuted)
          Icon(
            LucideIcons.bellOff,
            size: 14,
            color: theme.highlightColor,
            semanticLabel: context.t.cmMuteTitle,
          ),
      ],
    );
  }
}
