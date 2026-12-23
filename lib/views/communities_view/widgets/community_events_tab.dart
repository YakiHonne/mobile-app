import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../../logic/community_events_cubit/community_events_cubit.dart';
import '../../../logic/community_room_cubit/community_room_cubit.dart';
import '../../../models/community_models.dart';
import '../../../utils/utils.dart';
import 'chat/community_event_card.dart';
import 'community_common.dart';
import 'posts/community_post_sheets.dart';
import 'posts/new_community_event_sheet.dart';

class CommunityEventsTab extends HookWidget {
  const CommunityEventsTab({super.key, this.topInset = 0});

  final double topInset;

  @override
  Widget build(BuildContext context) {
    useAutomaticKeepAlive();

    return BlocProvider(
      create: (context) => CommunityEventsCubit(
        groupId: context.read<CommunityRoomCubit>().groupId,
      ),
      child: BlocListener<CommunityRoomCubit, CommunityRoomState>(
        listenWhen: (previous, current) =>
            !previous.canRead && current.canRead,
        listener: (context, _) => context.read<CommunityEventsCubit>().load(),
        child: CommunityEventsList(topInset: topInset),
      ),
    );
  }
}

class CommunityEventsList extends StatelessWidget {
  const CommunityEventsList({super.key, required this.topInset});

  final double topInset;

  @override
  Widget build(BuildContext context) {
    final canPost = context.select<CommunityRoomCubit, bool>(
      (cubit) => cubit.state.canPost(EventKind.CALENDAR_TIME_EVENT),
    );
    final bottom = MediaQuery.paddingOf(context).bottom + kDefaultPadding;

    return Stack(
      children: [
        Positioned.fill(
          child: BlocBuilder<CommunityEventsCubit, CommunityEventsState>(
            builder: (context, state) => RefreshIndicator(
              onRefresh: context.read<CommunityEventsCubit>().load,
              color: Theme.of(context).primaryColorDark,
              edgeOffset: topInset,
              child: _content(
                context,
                state,
                bottom: bottom + (canPost ? kDefaultPadding * 3.5 : 0),
              ),
            ),
          ),
        ),
        if (canPost)
          PositionedDirectional(
            end: kDefaultPadding,
            bottom: bottom,
            child: TextButton.icon(
              onPressed: () => _create(context),
              icon: const Icon(LucideIcons.plus, size: 20),
              label: Text(context.t.cmPstNewEvent),
              style: communityPrimaryButtonStyle(context).copyWith(
                shape: const WidgetStatePropertyAll(StadiumBorder()),
                padding: const WidgetStatePropertyAll(
                  EdgeInsets.symmetric(
                    horizontal: kDefaultPadding,
                    vertical: kDefaultPadding / 1.5,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _content(
    BuildContext context,
    CommunityEventsState state, {
    required double bottom,
  }) {
    if (state.events.isEmpty) {
      return CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: _placeholder(context, state),
          ),
        ],
      );
    }

    final now = DateTime.now();
    final upcoming = state.upcoming(now);
    final past = state.past(now);
    final rows = <Object>[
      if (upcoming.isNotEmpty) context.t.cmPstUpcoming,
      ...upcoming,
      if (past.isNotEmpty) context.t.cmPstPast,
      ...past,
    ];

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        kDefaultPadding / 1.5,
        topInset,
        kDefaultPadding / 1.5,
        bottom,
      ),
      itemCount: rows.length,
      separatorBuilder: (_, __) => const SizedBox(height: kDefaultPadding / 2),
      itemBuilder: (context, index) => switch (rows[index]) {
        final CommunityMessage message => CommunityEventCard(
            key: ValueKey(message.event.id),
            message: message,
            onSent: (result) =>
                context.read<CommunityEventsCubit>().add(result.event),
          ),
        final title => Text(
            '$title',
            style: Theme.of(context).textTheme.titleSmall!.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
      },
    );
  }

  Widget _placeholder(BuildContext context, CommunityEventsState state) {
    if (state.isLoading) {
      return Center(
        child: SpinKitCircle(
          color: Theme.of(context).primaryColorDark,
          size: 32,
        ),
      );
    }
    if (state.hasFailed) {
      return CommunityNotice(
        icon: LucideIcons.wifiOff,
        title: context.t.cmRelayOffline,
        actionLabel: context.t.tryAgain,
        onAction: context.read<CommunityEventsCubit>().load,
      );
    }
    return CommunityNotice(
      icon: LucideIcons.calendar,
      title: context.t.cmPstNoEvents,
    );
  }

  Future<void> _create(BuildContext context) async {
    final events = context.read<CommunityEventsCubit>();
    final created = await showNewCommunityPost(
      context,
      NewCommunityEventSheet(room: context.read<CommunityRoomCubit>()),
    );
    if (!events.isClosed) {
      events.add(created);
    }
  }
}
