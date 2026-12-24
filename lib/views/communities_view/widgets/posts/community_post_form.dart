import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';

import '../../../../utils/utils.dart';
import '../../../widgets/fluid_sheet.dart';
import '../../../widgets/fluid_switch.dart';
import '../../../widgets/form_sheet.dart';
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

    return _FooterButton(
      onPressed:
          onPost == null || isSending.value ? null : () => unawaited(post()),
      child: isSending.value
          ? SpinKitCircle(
              color: Theme.of(context).primaryColorDark,
              size: 20,
            )
          : Text(label),
    );
  }
}

class _FooterButton extends StatelessWidget {
  const _FooterButton({required this.onPressed, required this.child});

  final VoidCallback? onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        height: 48,
        margin: const EdgeInsets.symmetric(horizontal: kDefaultPadding / 2),
        child: TextButton(
          style: communityPrimaryButtonStyle(context),
          onPressed: onPressed,
          child: child,
        ),
      );
}

class CommunityPostInput extends StatelessWidget {
  const CommunityPostInput({
    super.key,
    required this.controller,
    required this.hint,
    this.style,
    this.autofocus = false,
    this.minLines = 1,
    this.maxLines = 1,
    this.keyboardType,
    this.textInputAction,
    this.textAlign = TextAlign.start,
    this.inputFormatters,
    this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final TextStyle? style;
  final bool autofocus;
  final int minLines;
  final int maxLines;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextAlign textAlign;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = this.style ?? theme.textTheme.bodyMedium!;
    return TextField(
      controller: controller,
      autofocus: autofocus,
      minLines: minLines,
      maxLines: maxLines,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textAlign: textAlign,
      inputFormatters: inputFormatters,
      onChanged: onChanged,
      textCapitalization: TextCapitalization.sentences,
      style: style,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: style.copyWith(color: theme.highlightColor),
        hintMaxLines: 2,
        filled: false,
        isDense: true,
        contentPadding: EdgeInsets.zero,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
      ),
    );
  }
}

class CommunityPostTitle extends StatelessWidget {
  const CommunityPostTitle({
    super.key,
    required this.controller,
    required this.hint,
    this.maxLines = 4,
  });

  final TextEditingController controller;
  final String hint;
  final int maxLines;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: kDefaultPadding / 4,
          vertical: kDefaultPadding / 4,
        ),
        child: CommunityPostInput(
          controller: controller,
          hint: hint,
          autofocus: true,
          maxLines: maxLines,
          textInputAction: TextInputAction.next,
          style: Theme.of(context).textTheme.titleLarge!.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
      );
}

class CommunityPostCard extends StatelessWidget {
  const CommunityPostCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(kDefaultPadding / 1.25),
        border: Border.all(color: theme.dividerColor, width: 0.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (index, child) in children.indexed) ...[
            if (index > 0)
              Divider(
                height: 0.5,
                thickness: 0.5,
                indent: CommunityPostRow.textStart,
                color: theme.dividerColor,
              ),
            child,
          ],
        ],
      ),
    );
  }
}

class CommunityPostRow extends StatelessWidget {
  const CommunityPostRow({
    super.key,
    required this.leading,
    required this.child,
    this.trailing,
    this.onTap,
    this.isTall = false,
  });

  CommunityPostRow.icon({
    super.key,
    required IconData icon,
    required this.child,
    this.trailing,
    this.onTap,
    this.isTall = false,
  }) : leading = _RowIcon(icon);

  static const double _minHeight = 52;
  static const double _leadingSize = 24;
  static const double _padding = kDefaultPadding / 1.5;
  static const double _gap = kDefaultPadding / 1.75;
  static const double textStart = _padding + _leadingSize + _gap;

  final Widget leading;
  final Widget child;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool isTall;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _minHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: _padding,
              vertical: kDefaultPadding / 2,
            ),
            child: Row(
              crossAxisAlignment:
                  isTall ? CrossAxisAlignment.start : CrossAxisAlignment.center,
              children: [
                SizedBox.square(
                  dimension: _leadingSize,
                  child: Center(child: leading),
                ),
                const SizedBox(width: _gap),
                Expanded(child: child),
                if (trailing != null) ...[
                  const SizedBox(width: kDefaultPadding / 2),
                  trailing!,
                ],
              ],
            ),
          ),
        ),
      );
}

class _RowIcon extends StatelessWidget {
  const _RowIcon(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) =>
      Icon(icon, size: 20, color: Theme.of(context).highlightColor);
}

class CommunityPostSwitch extends StatelessWidget {
  const CommunityPostSwitch({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: CommunityPostRow.icon(
          icon: icon,
          onTap: () => onChanged(!value),
          trailing: FluidSwitch(
            value: value,
            activeTrackColor: Theme.of(context).primaryColor,
            onChanged: onChanged,
          ),
          child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
        ),
      );
}

class CommunityPostHint extends StatelessWidget {
  const CommunityPostHint(this.text, {super.key, this.isError = false});

  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = isError ? kRed : theme.highlightColor;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: kDefaultPadding / 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: kDefaultPadding / 2.5,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              isError ? LucideIcons.circleAlert : LucideIcons.info,
              size: 14,
              color: color,
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.labelMedium!.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

Future<DateTime?> pickCommunityDay(
  BuildContext context, {
  required String title,
  DateTime? initial,
}) {
  final today = DateUtils.dateOnly(DateTime.now());
  return showAppModalSheet<DateTime>(
    context: context,
    backgroundColor: kTransparent,
    builder: (context) => FormSheet(
      title: title,
      child: CalendarDatePicker(
        firstDate: today,
        lastDate: DateTime(today.year + 10, 12, 31),
        initialDate: initial == null || initial.isBefore(today)
            ? today
            : DateUtils.dateOnly(initial),
        onDateChanged: (date) => Navigator.pop(context, date),
      ),
    ),
  );
}

Future<TimeOfDay?> pickCommunityTime(
  BuildContext context, {
  required String title,
  required DateTime initial,
}) {
  var picked = TimeOfDay.fromDateTime(initial);
  return showAppModalSheet<TimeOfDay>(
    context: context,
    backgroundColor: kTransparent,
    builder: (context) => FormSheet(
      title: title,
      footer: _FooterButton(
        onPressed: () => Navigator.pop(context, picked),
        child: Text(context.t.tourDone),
      ),
      child: SizedBox(
        height: 180,
        child: CupertinoTheme(
          data: CupertinoThemeData(
            brightness: Theme.of(context).brightness,
            textTheme: CupertinoTextThemeData(
              dateTimePickerTextStyle:
                  Theme.of(context).textTheme.titleLarge!.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
            ),
          ),
          child: CupertinoDatePicker(
            mode: CupertinoDatePickerMode.time,
            initialDateTime: initial,
            use24hFormat: MediaQuery.alwaysUse24HourFormatOf(context),
            onDateTimeChanged: (date) => picked = TimeOfDay.fromDateTime(date),
          ),
        ),
      ),
    ),
  );
}
