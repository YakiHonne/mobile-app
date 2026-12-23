import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../utils/utils.dart';

class CommunityOptionCard extends StatelessWidget {
  const CommunityOptionCard({
    super.key,
    required this.isSelected,
    required this.onTap,
    required this.child,
    this.isLocked = false,
  });

  final bool isLocked;
  final bool isSelected;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: double.infinity,
        padding: const EdgeInsets.all(kDefaultPadding / 1.5),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(kDefaultPadding / 1.25),
          border: Border.all(
            color: isSelected ? theme.primaryColor : theme.dividerColor,
            width: isSelected ? 1 : 0.5,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: kDefaultPadding / 1.5,
          children: [
            Icon(
              isLocked
                  ? LucideIcons.lock
                  : isSelected
                      ? LucideIcons.circleDot
                      : LucideIcons.circle,
              size: 20,
              color: isSelected ? theme.primaryColor : theme.highlightColor,
            ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

class CommunityAccessOptions extends StatelessWidget {
  const CommunityAccessOptions({
    super.key,
    required this.isInviteOnly,
    required this.onChanged,
  });

  final bool? isInviteOnly;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Column(
        spacing: kDefaultPadding / 1.5,
        children: [
          for (final option in [false, true])
            CommunityOptionCard(
              isSelected: isInviteOnly == option,
              onTap: () => onChanged(option),
              child: CommunityAccessLabel(
                icon: option ? LucideIcons.lock : LucideIcons.globe,
                title: option ? context.t.cmInviteOnly : context.t.cmPublic,
                description:
                    option ? context.t.cmInviteOnlyDesc : context.t.cmPublicDesc,
              ),
            ),
        ],
      );
}

class CommunityAccessLabel extends StatelessWidget {
  const CommunityAccessLabel({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: kDefaultPadding / 4,
      children: [
        Row(
          spacing: kDefaultPadding / 3,
          children: [
            Icon(icon, size: 16),
            Expanded(
              child: Text(
                title,
                style: theme.textTheme.titleSmall!.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        Text(
          description,
          style: theme.textTheme.labelLarge!.copyWith(
            color: theme.highlightColor,
          ),
        ),
      ],
    );
  }
}
