import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';

import '../../../../utils/utils.dart';
import '../community_common.dart';
import 'community_post_helpers.dart';

class CommunityPostButton extends HookWidget {
  const CommunityPostButton({
    super.key,
    required this.label,
    required this.onPost,
  });

  final String label;
  final Future<GroupSendResult?> Function()? onPost;

  @override
  Widget build(BuildContext context) {
    final isSending = useState(false);
    final onPost = this.onPost;

    Future<void> post() async {
      isSending.value = true;
      final result = await onPost!();
      if (!context.mounted) {
        return;
      }
      isSending.value = false;
      if (checkCommunityPost(context, result)) {
        Navigator.pop(context, result!.event);
      }
    }

    return SizedBox(
      width: double.infinity,
      height: 48,
      child: TextButton(
        style: communityPrimaryButtonStyle(context),
        onPressed:
            onPost == null || isSending.value ? null : () => unawaited(post()),
        child: isSending.value
            ? SpinKitCircle(
                color: Theme.of(context).primaryColorDark,
                size: 20,
              )
            : Text(label),
      ),
    );
  }
}

class CommunityPostRow extends StatelessWidget {
  const CommunityPostRow({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Row(
        spacing: kDefaultPadding / 2,
        children: [
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ),
          child,
        ],
      );
}

class CommunityPostHint extends StatelessWidget {
  const CommunityPostHint(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.labelLarge!.copyWith(
        color: color ?? theme.highlightColor,
      ),
    );
  }
}
