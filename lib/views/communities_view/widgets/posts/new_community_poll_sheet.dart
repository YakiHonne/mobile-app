import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:pull_down_button/pull_down_button.dart';

import '../../../../logic/community_room_cubit/community_room_cubit.dart';
import '../../../../utils/utils.dart';
import '../../../widgets/fluid_pull_down_button.dart';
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
        spacing: kDefaultPadding / 1.25,
        children: [
          CommunityPostTitle(
            controller: _question,
            hint: context.t.cmPstQuestion,
          ),
          CommunityPostCard(
            children: [
              for (final (index, option) in _options.indexed)
                CommunityPostRow(
                  key: ObjectKey(option),
                  leading: _OptionNumber(index + 1),
                  trailing: _options.length <= _minOptions
                      ? null
                      : IconButton(
                          tooltip: context.t.delete.capitalizeFirst(),
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _removeOption(index),
                          icon: Icon(
                            LucideIcons.x,
                            size: 18,
                            color: theme.highlightColor,
                          ),
                        ),
                  child: CommunityPostInput(
                    controller: option,
                    hint: context.t.cmPstOption(number: '${index + 1}'),
                    textInputAction: TextInputAction.next,
                  ),
                ),
              if (_options.length < _maxOptions)
                CommunityPostRow(
                  leading: Icon(
                    LucideIcons.plus,
                    size: 20,
                    color: theme.primaryColor,
                  ),
                  onTap: () =>
                      setState(() => _options.add(TextEditingController())),
                  child: Text(
                    context.t.cmPstAddOption,
                    style: theme.textTheme.bodyMedium!.copyWith(
                      color: theme.primaryColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          CommunityPostCard(
            children: [
              CommunityPostSwitch(
                icon: LucideIcons.listChecks,
                label: context.t.cmPstMultiple,
                value: _isMultiple,
                onChanged: (value) => setState(() => _isMultiple = value),
              ),
              FluidPullDownButton(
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
                buttonBuilder: (context, showMenu) => CommunityPostRow.icon(
                  icon: LucideIcons.clock,
                  onTap: showMenu,
                  trailing: Row(
                    spacing: kDefaultPadding / 4,
                    children: [
                      Text(
                        _durationLabel(_days),
                        style: theme.textTheme.bodyMedium!.copyWith(
                          color: theme.highlightColor,
                        ),
                      ),
                      Icon(
                        LucideIcons.chevronsUpDown,
                        size: 14,
                        color: theme.highlightColor,
                      ),
                    ],
                  ),
                  child: Text(
                    context.t.cmPstEndsIn,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OptionNumber extends StatelessWidget {
  const _OptionNumber(this.number);

  final int number;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: theme.highlightColor, width: 0.5),
      ),
      child: Text(
        '$number',
        style: theme.textTheme.labelMedium!.copyWith(
          color: theme.highlightColor,
          height: 1,
        ),
      ),
    );
  }
}
