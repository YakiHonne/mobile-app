import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';

import '../../../../common/nostr_features/zap_goals.dart';
import '../../../../models/app_models/diverse_functions.dart';
import '../../../../utils/bot_toast_util.dart';
import '../../../../utils/utils.dart';
import '../../../wallet_view/send_zaps_view/send_zaps_view.dart';
import '../../../widgets/data_providers.dart';
import '../../../widgets/fluid_sheet.dart';
import '../threads/community_thread_helpers.dart';

const Duration _longestTimer = Duration(days: 1);

void useRebuildAt(DateTime? date) {
  final passed = useState(false);
  useEffect(() {
    final delay = date?.difference(DateTime.now());
    if (delay == null || delay <= Duration.zero || delay > _longestTimer) {
      return null;
    }
    final timer = Timer(
      delay + const Duration(seconds: 1),
      () => passed.value = true,
    );
    return timer.cancel;
  }, [date]);
}

bool checkCommunityPost(BuildContext context, GroupSendResult? result) {
  if (result == null) {
    BotToastUtils.showError(context.t.cmActionFailed);
    return false;
  }
  return showCommunitySendError(context, result);
}

void contributeToCommunityGoal(BuildContext context, ZapGoal goal) =>
    doIfCanSign(
      context: context,
      func: () => showAppModalSheet(
        context: context,
        builder: (_) => MetadataProvider(
          pubkey: goal.event.pubkey,
          child: (metadata, _) => SendZapsView(
            metadata: metadata,
            isZapSplit: false,
            zapSplits: const [],
            eventId: goal.event.id,
            receiptRelays: goal.relays,
          ),
        ),
      ),
    );
