import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';

import '../../../../logic/community_room_cubit/community_room_cubit.dart';
import '../../../../utils/utils.dart';
import '../../../widgets/form_sheet.dart';
import '../chat/community_event_card.dart';
import 'community_post_form.dart';

class NewCommunityEventSheet extends StatefulWidget {
  const NewCommunityEventSheet({super.key, required this.room});

  final CommunityRoomCubit room;

  @override
  State<NewCommunityEventSheet> createState() => _NewCommunityEventSheetState();
}

class _NewCommunityEventSheetState extends State<NewCommunityEventSheet> {
  final TextEditingController _title = TextEditingController();
  final TextEditingController _location = TextEditingController();
  final TextEditingController _details = TextEditingController();
  late DateTime _start = _suggestedStart();

  static DateTime _suggestedStart() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day + 1, now.hour + 1);
  }

  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    _details.dispose();
    super.dispose();
  }

  bool get _isInFuture => _start.isAfter(DateTime.now());

  Future<GroupSendResult?> _post() async {
    if (!_isInFuture) {
      setState(() {});
      return null;
    }
    return widget.room.createEvent(
      title: _title.text,
      start: _start,
      location: _location.text,
      details: _details.text,
    );
  }

  Future<void> _pickDate() async {
    final picked = await pickCommunityDay(
      context,
      title: context.t.cmPstNewEvent,
      initial: _start,
    );
    if (picked != null && mounted) {
      setState(
        () => _start = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _start.hour,
          _start.minute,
        ),
      );
    }
  }

  Future<void> _pickTime() async {
    final picked = await pickCommunityTime(
      context,
      title: context.t.cmPstNewEvent,
      initial: _start,
    );
    if (picked != null && mounted) {
      setState(
        () => _start = DateTime(
          _start.year,
          _start.month,
          _start.day,
          picked.hour,
          picked.minute,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => FormSheet(
        title: context.t.cmPstNewEvent,
        footer: ListenableBuilder(
          listenable: _title,
          builder: (context, _) => CommunityPostButton(
            label: context.t.cmPstPostEvent,
            onPost: _title.text.trim().isNotEmpty && _isInFuture ? _post : null,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: kDefaultPadding / 1.25,
          children: [
            CommunityPostTitle(
              controller: _title,
              hint: context.t.cmThreadTitle,
            ),
            CommunityPostCard(
              children: [
                _picker(
                  context,
                  icon: LucideIcons.calendar,
                  label: MaterialLocalizations.of(context)
                      .formatFullDate(_start),
                  onTap: _pickDate,
                ),
                _picker(
                  context,
                  icon: LucideIcons.clock,
                  label: communityTimeLabel(context, _start),
                  onTap: _pickTime,
                ),
              ],
            ),
            if (!_isInFuture)
              CommunityPostHint(context.t.cmPstPickFuture, isError: true),
            CommunityPostCard(
              children: [
                CommunityPostRow.icon(
                  icon: LucideIcons.mapPin,
                  child: CommunityPostInput(
                    controller: _location,
                    hint: context.t.cmPstLocation,
                    textInputAction: TextInputAction.next,
                  ),
                ),
                CommunityPostRow.icon(
                  icon: LucideIcons.textAlignStart,
                  isTall: true,
                  child: CommunityPostInput(
                    controller: _details,
                    hint: context.t.cmPstDetails,
                    keyboardType: TextInputType.multiline,
                    minLines: 3,
                    maxLines: 6,
                  ),
                ),
              ],
            ),
            CommunityPostHint(context.t.cmPstEventHint),
          ],
        ),
      );

  Widget _picker(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    return CommunityPostRow.icon(
      icon: icon,
      onTap: onTap,
      trailing: Icon(
        LucideIcons.chevronRight,
        size: 16,
        color: theme.highlightColor,
      ),
      child: Text(label, style: theme.textTheme.bodyMedium),
    );
  }
}
