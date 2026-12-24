import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../utils/utils.dart';
import 'community_common.dart';

class CommunityLockedView extends StatelessWidget {
  const CommunityLockedView({super.key, this.child});

  final Widget? child;

  static const _bubbles = <({List<double> lines, bool isEnd})>[
    (lines: [210, 130], isEnd: false),
    (lines: [240, 80], isEnd: false),
    (lines: [150], isEnd: true),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: communitySideInset(context),
        vertical: kDefaultPadding / 1.5,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: kDefaultPadding / 1.5,
        children: [
          for (final bubble in _bubbles)
            Align(
              alignment: bubble.isEnd
                  ? AlignmentDirectional.centerEnd
                  : AlignmentDirectional.centerStart,
              child: Container(
                padding: const EdgeInsets.all(kDefaultPadding / 1.5),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(kDefaultPadding),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  spacing: kDefaultPadding / 2.5,
                  children: [
                    for (final width in bubble.lines)
                      Container(
                        width: width,
                        height: 12,
                        decoration: BoxDecoration(
                          color: theme.dividerColor,
                          borderRadius: BorderRadius.circular(300),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          child ??
              CommunityNotice(
                icon: LucideIcons.lock,
                title: context.t.cmOnlyMembers,
              ),
        ],
      ),
    );
  }
}
