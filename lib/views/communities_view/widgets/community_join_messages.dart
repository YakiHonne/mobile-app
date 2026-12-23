import 'package:flutter/material.dart';

import '../../../repositories/communities_repository.dart';
import '../../../utils/bot_toast_util.dart';
import '../../../utils/utils.dart';

String communityJoinMessage(
  BuildContext context,
  CommunityJoinStatus status,
) =>
    switch (status) {
      CommunityJoinStatus.joined => context.t.cmJoined,
      CommunityJoinStatus.joinedListNotSaved => context.t.cmJoinedNotSaved,
      CommunityJoinStatus.badInvite => context.t.cmBadInvite,
      CommunityJoinStatus.removed => context.t.cmRemoved,
      CommunityJoinStatus.signInNeeded => context.t.cmSignInNeeded,
      CommunityJoinStatus.noAnswer => context.t.cmNoAnswer,
      CommunityJoinStatus.notSigned => context.t.cmActionFailed,
      CommunityJoinStatus.refused => context.t.cmRefused,
    };

void showCommunityJoinResult(BuildContext context, CommunityJoinStatus status) {
  final message = communityJoinMessage(context, status);
  switch (status) {
    case CommunityJoinStatus.joined:
      BotToastUtils.showSuccess(message);
    case CommunityJoinStatus.joinedListNotSaved:
      BotToastUtils.showWarning(message);
    case CommunityJoinStatus.badInvite:
    case CommunityJoinStatus.removed:
    case CommunityJoinStatus.signInNeeded:
    case CommunityJoinStatus.noAnswer:
    case CommunityJoinStatus.notSigned:
    case CommunityJoinStatus.refused:
      BotToastUtils.showError(message);
  }
}
