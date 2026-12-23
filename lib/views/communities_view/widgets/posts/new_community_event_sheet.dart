import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';

import '../../../../logic/community_room_cubit/community_room_cubit.dart';
import '../../../../utils/utils.dart';
import '../../../widgets/fluid_sheet.dart';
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
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showAppModalSheet<DateTime>(
      context: context,
      backgroundColor: kTransparent,
      builder: (context) => FormSheet(
        title: context.t.cmPstNewEvent,
        child: CalendarDatePicker(
          firstDate: today,
          lastDate: DateTime(today.year + 10, 12, 31),
          initialDate:
              _start.isBefore(today) ? today : DateUtils.dateOnly(_start),
          onDateChanged: (date) => Navigator.pop(context, date),
        ),
      ),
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
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_start),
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
          spacing: kDefaultPadding / 2,
          children: [
            TextField(
              controller: _title,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(hintText: context.t.cmThreadTitle),
            ),
            Row(
              spacing: kDefaultPadding / 2,
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(LucideIcons.calendar, size: 16),
                    label: Text(
                      communityDateLabel(context, _start),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickTime,
                    icon: const Icon(LucideIcons.clock, size: 16),
                    label: Text(
                      communityTimeLabel(context, _start),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
            if (!_isInFuture)
              CommunityPostHint(context.t.cmPstPickFuture, color: kRed),
            TextField(
              controller: _location,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(hintText: context.t.cmPstLocation),
            ),
            TextField(
              controller: _details,
              textCapitalization: TextCapitalization.sentences,
              keyboardType: TextInputType.multiline,
              minLines: 3,
              maxLines: 6,
              decoration: InputDecoration(hintText: context.t.cmPstDetails),
            ),
            CommunityPostHint(context.t.cmPstEventHint),
          ],
        ),
      );
}
