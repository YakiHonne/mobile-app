import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../../../logic/community_room_cubit/community_room_cubit.dart';
import '../../../../models/community_models.dart';
import '../../../../utils/utils.dart';
import '../../../widgets/fluid_sheet.dart';
import '../../../widgets/form_sheet.dart';
import '../chat/community_event_card.dart';
import '../community_composer.dart';
import 'new_community_event_sheet.dart';
import 'new_community_goal_sheet.dart';
import 'new_community_poll_sheet.dart';

List<CommunityComposerAction> communityPostActions(
  BuildContext context,
  CommunityRoomState state, {
  required ValueChanged<Widget Function(CommunityRoomCubit room)> onOpen,
}) =>
    [
      if (state.canPost(EventKind.NIP88_POLL))
        (
          icon: LucideIcons.chartBarBig,
          label: context.t.cmPoll,
          onTap: () => onOpen((room) => NewCommunityPollSheet(room: room)),
        ),
      if (state.canPost(EventKind.CALENDAR_TIME_EVENT))
        (
          icon: LucideIcons.calendar,
          label: context.t.cmEvent,
          onTap: () => onOpen((room) => NewCommunityEventSheet(room: room)),
        ),
      if (state.canPost(EventKind.ZAP_GOAL))
        (
          icon: LucideIcons.zap,
          label: context.t.cmZapGoal,
          onTap: () => onOpen((room) => NewCommunityGoalSheet(room: room)),
        ),
    ];

Future<Event?> showNewCommunityPost(BuildContext context, Widget sheet) =>
    showAppModalSheet<Event>(
      context: context,
      backgroundColor: kTransparent,
      builder: (_) => sheet,
    );

void showCommunityPost(
  BuildContext context,
  CommunityRoomCubit room,
  Event event,
) =>
    unawaited(
      showAppModalSheet<void>(
        context: context,
        backgroundColor: kTransparent,
        builder: (_) => BlocProvider.value(
          value: room,
          child: CommunityPostSheet(event: event),
        ),
      ),
    );

class CommunityPostSheet extends StatefulWidget {
  const CommunityPostSheet({super.key, required this.event});

  final Event event;

  @override
  State<CommunityPostSheet> createState() => _CommunityPostSheetState();
}

class _CommunityPostSheetState extends State<CommunityPostSheet> {
  CommunityMessage? _message;

  CommunityRoomCubit get _room => context.read<CommunityRoomCubit>();

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final message = await _room.loadPost(widget.event);
    if (mounted) {
      setState(() => _message = message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final message = _message;
    return FormSheet(
      title: switch (widget.event.kind) {
        EventKind.NIP88_POLL => context.t.cmPoll,
        EventKind.ZAP_GOAL => context.t.cmZapGoal,
        _ => context.t.cmEvent,
      },
      child: message == null
          ? SpinKitCircle(color: Theme.of(context).primaryColorDark, size: 32)
          : CommunityEventCard(
              message: message,
              onSent: (_) => setState(
                () => _message = _room.messageOf(widget.event),
              ),
            ),
    );
  }
}
