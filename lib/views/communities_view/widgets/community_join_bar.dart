import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../logic/community_room_cubit/community_room_cubit.dart';
import '../../../models/app_models/diverse_functions.dart';
import '../../../repositories/communities_repository.dart';
import '../../../utils/utils.dart';
import 'community_common.dart';
import 'community_join_messages.dart';

class CommunityJoinBar extends HookWidget {
  const CommunityJoinBar({super.key, this.inviteCode});

  final String? inviteCode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final code = useTextEditingController(text: inviteCode);
    final hasCode = useListenableSelector(
      code,
      () => code.text.trim().isNotEmpty,
    );

    return BlocBuilder<CommunityRoomCubit, CommunityRoomState>(
      buildWhen: (previous, current) =>
          previous.isJoining != current.isJoining ||
          previous.needsInvite != current.needsInvite ||
          previous.status != current.status,
      builder: (context, state) {
        final needsInvite = state.needsInvite;
        final canJoin = !state.isJoining && (!needsInvite || hasCode);

        final button = TextButton(
          onPressed: canJoin
              ? () => doIfCanSign(
                    context: context,
                    func: () => unawaited(
                      _join(context, needsInvite ? code.text.trim() : null),
                    ),
                  )
              : null,
          style: communityPrimaryButtonStyle(context),
          child: state.isJoining
              ? SpinKitCircle(color: theme.primaryColorDark, size: 20)
              : Text(context.t.cmJoin),
        );

        return DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: theme.dividerColor, width: 0.5),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: communitySideInset(context),
                vertical: kDefaultPadding / 1.5,
              ),
              child: needsInvite
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      spacing: kDefaultPadding / 2,
                      children: [
                        _note(
                          theme,
                          LucideIcons.lock,
                          context.t.cmNeedsInvite,
                        ),
                        Row(
                          spacing: kDefaultPadding / 2,
                          children: [
                            Expanded(
                              child: TextField(
                                controller: code,
                                enabled: !state.isJoining,
                                autocorrect: false,
                                enableSuggestions: false,
                                decoration: InputDecoration(
                                  hintText: context.t.cmInviteCode,
                                ),
                              ),
                            ),
                            button,
                          ],
                        ),
                      ],
                    )
                  : Row(
                      spacing: kDefaultPadding / 2,
                      children: [
                        Expanded(
                          child: state.canRead
                              ? _note(
                                  theme,
                                  LucideIcons.eye,
                                  context.t.cmVisitor,
                                )
                              : const SizedBox.shrink(),
                        ),
                        button,
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }

  Widget _note(ThemeData theme, IconData icon, String text) => Row(
        spacing: kDefaultPadding / 2,
        children: [
          Icon(icon, size: 16, color: theme.highlightColor),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.labelLarge!.copyWith(
                color: theme.highlightColor,
              ),
            ),
          ),
        ],
      );

  Future<void> _join(BuildContext context, String? code) async {
    FocusScope.of(context).unfocus();
    final cubit = context.read<CommunityRoomCubit>();
    final status = await cubit.join(code: code);
    if (!context.mounted ||
        (status == CommunityJoinStatus.signInNeeded &&
            cubit.state.askToSignIn)) {
      return;
    }
    showCommunityJoinResult(context, status);
  }
}
