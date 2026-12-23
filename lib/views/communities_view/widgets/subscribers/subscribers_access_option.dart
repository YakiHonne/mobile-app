import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../repositories/subscriber_communities_repository.dart';
import '../../../../utils/utils.dart';
import '../community_access_options.dart';

class SubscribersAccessOption extends StatelessWidget {
  const SubscribersAccessOption({
    super.key,
    required this.isSelected,
    required this.ownPlans,
    required this.onSelected,
    required this.onRetry,
  });

  final bool isSelected;
  final OwnPlansStatus? ownPlans;
  final VoidCallback onSelected;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final note = switch (ownPlans) {
      OwnPlansStatus.none => context.t.cmSubNeedsPlans,
      OwnPlansStatus.notLoaded => context.t.cmSubPlansNotLoaded,
      _ => null,
    };

    return CommunityOptionCard(
      isSelected: isSelected,
      isLocked: note != null,
      onTap: switch (ownPlans) {
        OwnPlansStatus.loaded => onSelected,
        OwnPlansStatus.none || OwnPlansStatus.notLoaded => onRetry,
        null => null,
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: kDefaultPadding / 3,
        children: [
          CommunityAccessLabel(
            icon: LucideIcons.crown,
            title: context.t.cmSubType,
            description: context.t.cmSubTypeDesc,
          ),
          if (ownPlans == null)
            SpinKitCircle(color: theme.primaryColorDark, size: 16),
          if (note != null) Text(note, style: theme.textTheme.labelLarge),
        ],
      ),
    );
  }
}
