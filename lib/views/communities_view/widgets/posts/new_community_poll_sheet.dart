import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:pull_down_button/pull_down_button.dart';

import '../../../../logic/community_room_cubit/community_room_cubit.dart';
import '../../../../utils/utils.dart';
import '../../../widgets/fluid_pull_down_button.dart';
import '../../../widgets/fluid_switch.dart';
import '../../../widgets/form_sheet.dart';
import 'community_post_form.dart';

class NewCommunityPollSheet extends StatefulWidget {
  const NewCommunityPollSheet({super.key, required this.room});

  final CommunityRoomCubit room;

  @override
  State<NewCommunityPollSheet> createState() => _NewCommunityPollSheetState();
}

class _NewCommunityPollSheetState extends State<NewCommunityPollSheet> {
  static const int _minOptions = 2;
  static const int _maxOptions = 10;
  static const List<int?> _durations = [1, 3, 7, null];

  final TextEditingController _question = TextEditingController();
  final List<TextEditingController> _options = [
    for (var i = 0; i < _minOptions; i++) TextEditingController(),
  ];
  bool _isMultiple = false;
  int? _days = 3;

  @override
  void dispose() {
    _question.dispose();
    for (final option in _options) {
      option.dispose();
    }
    super.dispose();
  }

  bool get _isComplete =>
      _question.text.trim().isNotEmpty &&
      {
            for (final option in _options)
              if (option.text.trim().isNotEmpty) option.text.trim(),
          }.length >=
          _minOptions;

  Future<GroupSendResult?> _post() {
    final days = _days;
    return widget.room.createPoll(
      question: _question.text,
      options: [for (final option in _options) option.text],
      isMultiple: _isMultiple,
      endsAt: days == null ? null : DateTime.now().add(Duration(days: days)),
    );
  }

  void _removeOption(int index) {
    final removed = _options[index];
    setState(() => _options.removeAt(index));
    WidgetsBinding.instance.addPostFrameCallback((_) => removed.dispose());
  }

  String _durationLabel(int? days) => switch (days) {
        null => context.t.cmPstNoEnd,
        1 => context.t.cmPstOneDay,
        _ => context.t.cmPstDays(number: '$days'),
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return FormSheet(
      title: context.t.cmPstNewPoll,
      footer: ListenableBuilder(
        listenable: Listenable.merge([_question, ..._options]),
        builder: (context, _) => CommunityPostButton(
          label: context.t.cmPstPostPoll,
          onPost: _isComplete ? _post : null,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: kDefaultPadding / 2,
        children: [
          TextField(
            controller: _question,
            autofocus: true,
            minLines: 1,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(hintText: context.t.cmPstQuestion),
          ),
          for (final (index, option) in _options.indexed)
            TextField(
              key: ObjectKey(option),
              controller: option,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                hintText: context.t.cmPstOption(number: '${index + 1}'),
                suffixIcon: _options.length <= _minOptions
                    ? null
                    : IconButton(
                        tooltip: context.t.delete.capitalizeFirst(),
                        onPressed: () => _removeOption(index),
                        icon: Icon(
                          LucideIcons.x,
                          size: 18,
                          color: theme.highlightColor,
                        ),
                      ),
              ),
            ),
          if (_options.length < _maxOptions)
            OutlinedButton.icon(
              onPressed: () =>
                  setState(() => _options.add(TextEditingController())),
              icon: const Icon(LucideIcons.plus, size: 16),
              label: Text(context.t.cmPstAddOption),
            ),
          CommunityPostRow(
            label: context.t.cmPstMultiple,
            child: FluidSwitch(
              value: _isMultiple,
              activeTrackColor: theme.primaryColor,
              onChanged: (value) => setState(() => _isMultiple = value),
            ),
          ),
          CommunityPostRow(
            label: context.t.cmPstEndsIn,
            child: FluidPullDownButton(
              routeTheme: PullDownMenuRouteTheme(
                backgroundColor: theme.cardColor,
              ),
              itemBuilder: (context) => [
                for (final days in _durations)
                  PullDownMenuItem.selectable(
                    title: _durationLabel(days),
                    selected: days == _days,
                    onTap: () => setState(() => _days = days),
                    itemTheme: PullDownMenuItemTheme(
                      textStyle: theme.textTheme.labelLarge,
                    ),
                  ),
              ],
              buttonBuilder: (context, showMenu) => OutlinedButton.icon(
                onPressed: showMenu,
                iconAlignment: IconAlignment.end,
                icon: const Icon(LucideIcons.chevronsUpDown, size: 14),
                label: Text(_durationLabel(_days)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
