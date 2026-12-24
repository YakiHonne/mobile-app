import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';

import '../../../../common/nostr_features/zap_goals.dart';
import '../../../../logic/community_room_cubit/community_room_cubit.dart';
import '../../../../utils/bot_toast_util.dart';
import '../../../../utils/utils.dart';
import '../../../widgets/form_sheet.dart';
import '../../../widgets/zap_goal_fields.dart';
import 'community_post_form.dart';

class NewCommunityGoalSheet extends StatefulWidget {
  const NewCommunityGoalSheet({super.key, required this.room});

  final CommunityRoomCubit room;

  @override
  State<NewCommunityGoalSheet> createState() => _NewCommunityGoalSheetState();
}

class _NewCommunityGoalSheetState extends State<NewCommunityGoalSheet> {
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _description = TextEditingController();
  final ValueNotifier<DateTime?> _endDate = ValueNotifier(null);
  final String _me = currentSigner?.getPublicKey() ?? '';
  late final Future<bool> _hasWallet =
      ZapGoals.hasCompatibleWallet(nostrRepository.currentMetadata);

  late final bool _canPin = widget.room.state.canPin(_me);
  late bool _isPinned = _canPin;

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    _endDate.dispose();
    super.dispose();
  }

  ZapGoalDraft? get _draft {
    final draft = ZapGoalFields.read(_amount, _description, _endDate.value);
    return draft != null && ZapGoals.canCreate(draft.sats, _me) ? draft : null;
  }

  Future<GroupSendResult?> _post() async {
    final draft = _draft;
    if (draft == null) {
      return null;
    }
    final result = await widget.room.createGoal(draft);
    final event = result?.event;
    if (_isPinned && event != null && result!.isAccepted) {
      final isPinned = await widget.room.setPinned(event, isPinned: true);
      if (!isPinned && mounted) {
        BotToastUtils.showError(context.t.cmPstPinFailed);
      }
    }
    return result;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: _hasWallet,
        builder: (context, wallet) => FormSheet(
          title: context.t.cmPstNewGoal,
          footer: ListenableBuilder(
            listenable: Listenable.merge([_amount, _description, _endDate]),
            builder: (context, _) => CommunityPostButton(
              label: context.t.cmPstCreateGoal,
              onPost: (wallet.data ?? false) && _draft != null ? _post : null,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: kDefaultPadding / 1.25,
            children: [
              if (wallet.data == false)
                CommunityPostHint(
                  context.t.zapGoalWalletRequired,
                  isError: true,
                ),
              _GoalAmount(sats: _amount),
              ZapGoalUpgrade(pubkey: _me, amount: _amount),
              CommunityPostCard(
                children: [
                  CommunityPostRow.icon(
                    icon: LucideIcons.target,
                    child: CommunityPostInput(
                      controller: _description,
                      hint: context.t.zapGoalDescription,
                      maxLines: 3,
                      textInputAction: TextInputAction.done,
                    ),
                  ),
                  ValueListenableBuilder(
                    valueListenable: _endDate,
                    builder: (context, date, _) => _endDateRow(context, date),
                  ),
                  if (_canPin)
                    CommunityPostSwitch(
                      icon: LucideIcons.pin,
                      label: context.t.cmPstPinGoal,
                      value: _isPinned,
                      onChanged: (value) => setState(() => _isPinned = value),
                    ),
                ],
              ),
              CommunityPostHint(context.t.cmPstGoalHint),
            ],
          ),
        ),
      );

  Widget _endDateRow(BuildContext context, DateTime? date) {
    final theme = Theme.of(context);
    return CommunityPostRow.icon(
      icon: LucideIcons.calendar,
      onTap: () => unawaited(_pickEndDate(date)),
      trailing: date == null
          ? Icon(
              LucideIcons.chevronRight,
              size: 16,
              color: theme.highlightColor,
            )
          : IconButton(
              tooltip: context.t.clearDate.capitalizeFirst(),
              visualDensity: VisualDensity.compact,
              onPressed: () => _endDate.value = null,
              icon: Icon(
                LucideIcons.x,
                size: 18,
                color: theme.highlightColor,
              ),
            ),
      child: Text(
        date == null
            ? context.t.zapGoalEndDate
            : MaterialLocalizations.of(context).formatFullDate(date),
        style: theme.textTheme.bodyMedium!.copyWith(
          color: date == null ? theme.highlightColor : null,
        ),
      ),
    );
  }

  Future<void> _pickEndDate(DateTime? current) async {
    final picked = await pickCommunityDay(
      context,
      title: context.t.cmPstNewGoal,
      initial: current,
    );
    if (picked != null && mounted) {
      _endDate.value =
          DateTime(picked.year, picked.month, picked.day, 23, 59, 59);
    }
  }
}

class _GoalAmount extends HookWidget {
  const _GoalAmount({required this.sats});

  final TextEditingController sats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final amount = useTextEditingController();
    return Semantics(
      label: context.t.zapGoalAmount,
      child: Column(
        children: [
          const SizedBox(height: kDefaultPadding / 4),
          CommunityPostInput(
            controller: amount,
            onChanged: (value) => sats.text = value.replaceAll(',', ''),
            hint: '0',
            autofocus: true,
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            inputFormatters: const [_ThousandsFormatter()],
            style: theme.textTheme.displaySmall!.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            context.t.sats,
            style: theme.textTheme.labelLarge!.copyWith(
              color: theme.highlightColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _ThousandsFormatter extends TextInputFormatter {
  const _ThousandsFormatter();

  static const int _maxDigits = 12;
  static final RegExp _notDigit = RegExp('[^0-9]');
  static final RegExp _leadingZeros = RegExp('^0+(?=[0-9])');
  static final RegExp _groups = RegExp(r'\B(?=(\d{3})+$)');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text
        .replaceAll(_notDigit, '')
        .replaceFirst(_leadingZeros, '');
    if (digits.length > _maxDigits) {
      return oldValue;
    }
    final text = digits.replaceAll(_groups, ',');
    final end = newValue.selection.extentOffset
        .clamp(0, newValue.text.length);
    final digitsAfter =
        newValue.text.substring(end).replaceAll(_notDigit, '').length;
    var offset = text.length;
    for (var left = digitsAfter; left > 0 && offset > 0; offset--) {
      if (text[offset - 1] != ',') {
        left--;
      }
    }
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
