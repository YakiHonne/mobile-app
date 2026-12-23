import 'package:flutter/material.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';

import '../../../../common/nostr_features/zap_goals.dart';
import '../../../../logic/community_room_cubit/community_room_cubit.dart';
import '../../../../utils/bot_toast_util.dart';
import '../../../../utils/utils.dart';
import '../../../widgets/fluid_switch.dart';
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
            spacing: kDefaultPadding / 2,
            children: [
              if (wallet.data == false)
                CommunityPostHint(
                  context.t.zapGoalWalletRequired,
                  color: kRed,
                ),
              ListenableBuilder(
                listenable: _endDate,
                builder: (context, _) => ZapGoalFields(
                  pubkey: _me,
                  amount: _amount,
                  description: _description,
                  endDate: _endDate,
                ),
              ),
              if (_canPin)
                CommunityPostRow(
                  label: context.t.cmPstPinGoal,
                  child: FluidSwitch(
                    value: _isPinned,
                    activeTrackColor: Theme.of(context).primaryColor,
                    onChanged: (value) => setState(() => _isPinned = value),
                  ),
                ),
              CommunityPostHint(context.t.cmPstGoalHint),
            ],
          ),
        ),
      );
}
