import 'package:flutter/material.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';

import '../../../../models/community_models.dart';
import '../../../../utils/bot_toast_util.dart';
import '../../../../utils/utils.dart';

final RegExp _mention = RegExp(
  '(?:nostr:)?((?:npub1|nprofile1)[0-9a-z]+)',
  caseSensitive: false,
);

final RegExp _spaces = RegExp(r'\s+');

List<String> _linesOf(Event thread) => thread.content
    .split('\n')
    .map((l) => l.trim())
    .where((l) => l.isNotEmpty)
    .toList();

String communityThreadTitle(Event thread) {
  final title = communityTagValue(thread, 'title')?.trim() ?? '';
  return title.isNotEmpty ? title : _linesOf(thread).firstOrNull ?? '';
}

bool communityThreadHasTitle(Event thread) =>
    communityTagValue(thread, 'title')?.trim().isNotEmpty ?? false;

String communityThreadPreview(
  Event thread, {
  required String Function(String pubkey) nameOf,
}) {
  final lines = _linesOf(thread);
  return lines
      .skip(communityThreadHasTitle(thread) ? 0 : 1)
      .join(' ')
      .replaceAll(_spaces, ' ')
      .replaceAllMapped(_mention, (match) {
    final code = match.group(1)!.toLowerCase();
    final pubkey = code.startsWith('npub1')
        ? Nip19.decodePubkey(code)
        : (Nip19.decodeShareableEntity(code)['special'] as String? ?? '');
    return pubkey.length == 64 ? '@${nameOf(pubkey)}' : match.group(0)!;
  });
}

String communitySendError(BuildContext context, GroupSendResult result) =>
    switch (result.status) {
      GroupSendStatus.timeout => context.t.cmNoAnswer,
      GroupSendStatus.refused
          when result.refusal?.code == GroupRefusalCode.authRequired =>
        context.t.cmSignInNeeded,
      GroupSendStatus.refused => context.t.cmRefused,
      _ => context.t.cmActionFailed,
    };

bool showCommunitySendError(BuildContext context, GroupSendResult? result) {
  if (result == null || result.isAccepted) {
    return true;
  }
  if (context.mounted) {
    BotToastUtils.showError(communitySendError(context, result));
  }
  return false;
}
