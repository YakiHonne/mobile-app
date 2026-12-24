import 'package:flutter/material.dart';
import 'package:nostr_core_enhanced/models/models.dart';

import '../../../utils/utils.dart';
import 'properties_relay_list.dart';

String relayLabel(String relay) {
  final label = relay.replaceFirst(RegExp('^wss://'), '');
  return label.endsWith('/') ? label.substring(0, label.length - 1) : label;
}

class RelaySettingsCard extends StatelessWidget {
  const RelaySettingsCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.cardColor,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kDefaultPadding / 1.25),
        side: BorderSide(color: theme.dividerColor, width: 0.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (index, child) in children.indexed) ...[
            if (index > 0)
              Divider(
                height: 0.5,
                thickness: 0.5,
                indent: RelaySettingsRow.textStart,
                color: theme.dividerColor,
              ),
            child,
          ],
        ],
      ),
    );
  }
}

class RelaySettingsRow extends StatelessWidget {
  const RelaySettingsRow({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.subtitleColor,
    this.titleColor,
    this.trailing = const [],
    this.onTap,
  });

  RelaySettingsRow.icon({
    super.key,
    required IconData icon,
    required this.title,
    this.subtitle,
    this.subtitleColor,
    this.titleColor,
    this.trailing = const [],
    this.onTap,
  }) : leading = _RowIcon(icon: icon, color: titleColor);

  static const double leadingSize = 28;
  static const double _padding = kDefaultPadding / 1.5;
  static const double _gap = kDefaultPadding / 2;
  static const double textStart = _padding + leadingSize + _gap;

  final Widget leading;
  final String title;
  final String? subtitle;
  final Color? subtitleColor;
  final Color? titleColor;
  final List<Widget> trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsetsDirectional.only(
            start: _padding,
            end: kDefaultPadding / 2,
            top: kDefaultPadding / 4,
            bottom: kDefaultPadding / 4,
          ),
          child: Row(
            children: [
              SizedBox.square(
                dimension: leadingSize,
                child: Center(child: leading),
              ),
              const SizedBox(width: _gap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge!.copyWith(
                        fontWeight: FontWeight.w500,
                        color: titleColor,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium!.copyWith(
                          color: subtitleColor ?? theme.highlightColor,
                        ),
                      ),
                  ],
                ),
              ),
              if (trailing.isNotEmpty) ...[
                const SizedBox(width: kDefaultPadding / 4),
                ...trailing,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RowIcon extends StatelessWidget {
  const _RowIcon({required this.icon, this.color});

  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) =>
      Icon(icon, size: 20, color: color ?? Theme.of(context).highlightColor);
}

class RelayRowAvatar extends StatelessWidget {
  const RelayRowAvatar({super.key, required this.relay, this.relayInfo});

  final String relay;
  final RelayInfo? relayInfo;

  @override
  Widget build(BuildContext context) => RelayImage(
        relay: relay,
        relayInfo: relayInfo,
        size: RelaySettingsRow.leadingSize,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      );
}

class RelayRowAction extends StatelessWidget {
  const RelayRowAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.isSelected,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool? isSelected;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOn = isSelected ?? false;
    final isOff = isSelected == false;
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            width: 38,
            height: 44,
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: isOn ? theme.scaffoldBackgroundColor : kTransparent,
                  borderRadius: BorderRadius.circular(kDefaultPadding / 2),
                  border: Border.all(
                    color: isOn ? theme.dividerColor : kTransparent,
                    width: 0.5,
                  ),
                ),
                child: Icon(
                  icon,
                  size: 17,
                  color: color ??
                      (isOn
                          ? theme.primaryColorDark
                          : theme.highlightColor
                              .withValues(alpha: isOff ? 0.45 : 1)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RelaySection extends StatelessWidget {
  const RelaySection({
    super.key,
    required this.title,
    required this.children,
    this.count,
    this.dotColor,
  });

  final String title;
  final int? count;
  final Color? dotColor;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: kDefaultPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: kDefaultPadding / 4,
            ),
            child: Row(
              spacing: kDefaultPadding / 3,
              children: [
                if (dotColor != null)
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: dotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                Flexible(
                  child: Text(
                    title,
                    style: theme.textTheme.labelLarge!.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (count != null)
                  Text(
                    '$count',
                    style: theme.textTheme.labelLarge!.copyWith(
                      color: theme.highlightColor,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: kDefaultPadding / 2.5),
          RelaySettingsCard(children: children),
        ],
      ),
    );
  }
}

class RelayHint extends StatelessWidget {
  const RelayHint(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: kDefaultPadding / 4),
      child: Text(
        text,
        style: theme.textTheme.labelMedium!.copyWith(
          color: theme.highlightColor,
        ),
      ),
    );
  }
}
