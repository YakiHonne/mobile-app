import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../logic/community_room_cubit/community_timeline.dart';
import '../../../../utils/bot_toast_util.dart';
import '../../../../utils/utils.dart';
import '../../../widgets/custom_emoji_picker.dart';
import '../../../widgets/dotted_container.dart';
import '../../../widgets/fluid_sheet.dart';
import '../../../widgets/modal_sheet_container.dart';
import '../../../widgets/response_snackbar.dart';

enum _Action { copy, delete, moreEmojis }

const _quickEmojis = [CommunityTimeline.heart, '👍', '😂', '🔥', '👏'];

Future<void> showCommunityThreadActions(
  BuildContext context, {
  required String text,
  required bool canReact,
  required bool canDelete,
  required bool isThread,
  required ValueChanged<EmojiChoice> onReact,
  required VoidCallback onDelete,
}) async {
  final picked = await showAppModalSheet<Object>(
    context: context,
    backgroundColor: kTransparent,
    builder: (_) => _ActionsSheet(canReact: canReact, canDelete: canDelete),
  );
  if (!context.mounted) {
    return;
  }

  switch (picked) {
    case final String emoji:
      onReact((text: emoji, custom: null));
    case _Action.moreEmojis:
      final choice = await showEmojiPicker(context);
      if (choice != null) {
        onReact(choice);
      }
    case _Action.copy:
      await Clipboard.setData(ClipboardData(text: text));
      if (context.mounted) {
        BotToastUtils.showSuccess(context.t.textSuccesfulyCopied);
      }
    case _Action.delete:
      showCupertinoDeletionDialogue(
        context: context,
        title: isThread
            ? context.t.cmDeleteThreadTitle
            : context.t.cmDeleteTitle,
        description: context.t.cmDeleteDesc,
        buttonText: context.t.delete.capitalizeFirst(),
        onDelete: () {
          Navigator.of(context, rootNavigator: true).pop();
          onDelete();
        },
      );
  }
}

class _ActionsSheet extends StatelessWidget {
  const _ActionsSheet({required this.canReact, required this.canDelete});

  final bool canReact;
  final bool canDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ModalSheetContainer(
      child: SafeArea(
        top: false,
        child: Material(
          type: MaterialType.transparency,
          child: Padding(
            padding: const EdgeInsets.only(bottom: kDefaultPadding / 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Center(child: ModalBottomSheetHandle()),
                if (canReact)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: kDefaultPadding / 2,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        for (final emoji in _quickEmojis)
                          IconButton(
                            onPressed: () => Navigator.pop(context, emoji),
                            icon: Text(
                              emoji,
                              style: theme.textTheme.headlineSmall,
                            ),
                          ),
                        IconButton(
                          onPressed: () =>
                              Navigator.pop(context, _Action.moreEmojis),
                          icon: Icon(
                            LucideIcons.smilePlus,
                            color: theme.highlightColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                _row(
                  context,
                  icon: LucideIcons.copy,
                  label: context.t.copyText,
                  color: theme.primaryColorDark,
                  action: _Action.copy,
                ),
                if (canDelete)
                  _row(
                    context,
                    icon: LucideIcons.trash2,
                    label: context.t.delete.capitalizeFirst(),
                    color: kRed,
                    action: _Action.delete,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required _Action action,
  }) =>
      ListTile(
        leading: Icon(icon, size: 20, color: color),
        title: Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: color),
        ),
        onTap: () => Navigator.pop(context, action),
      );
}
