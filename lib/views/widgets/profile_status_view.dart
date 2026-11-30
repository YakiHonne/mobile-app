import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/models/metadata.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart' show Event;

import '../../common/nostr_features/custom_emojis.dart';
import '../../common/nostr_features/event_queries.dart';
import '../../common/nostr_features/profile_status.dart';
import '../../utils/bot_toast_util.dart';
import '../../utils/utils.dart';
import 'app_icon.dart';
import 'buttons_containers_widgets.dart';
import 'common_thumbnail.dart';
import 'custom_emoji_picker.dart';
import 'custom_emoji_text.dart';
import 'custom_icon_buttons.dart';

Event? useVisibleProfileStatus(String pubkey) {
  final event = useValueListenable(profileStatuses.watch(pubkey));
  final expired = useState(false);
  useEffect(() {
    profileStatuses.load(pubkey);
    return null;
  }, [pubkey]);

  final expiresAt = profileStatusExpiry(event);
  useEffect(() {
    if (expiresAt == null) {
      return null;
    }
    final delay = expiresAt.difference(DateTime.now());
    if (delay <= Duration.zero) {
      return null;
    }
    final timer = Timer(delay, () => expired.value = !expired.value);
    return timer.cancel;
  }, [expiresAt]);

  return isProfileStatusVisible(event, DateTime.now()) ? event : null;
}

class NoteProfileStatus extends HookWidget {
  const NoteProfileStatus({super.key, required this.pubkey});

  final String pubkey;

  @override
  Widget build(BuildContext context) {
    final status = useVisibleProfileStatus(pubkey);
    return status == null
        ? const SizedBox.shrink()
        : ProfileStatusBubble(status: status);
  }
}

class ProfileStatusBubble extends HookWidget {
  const ProfileStatusBubble({
    super.key,
    required this.status,
    this.onEdit,
    this.tailAbove = false,
  });

  final Event? status;
  final VoidCallback? onEdit;
  final bool tailAbove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = useMemoized(MenuController.new);
    final outline = BorderSide(color: theme.dividerColor, width: 0.5);
    final event = status;
    final message = event?.content.trim() ?? context.t.setProfileStatus;
    final preview = message.characters.length > 100
        ? '${message.characters.take(100)}…'
        : message;
    final emojis = CustomEmoji.fromTags(event?.tags ?? const []);
    final destination = event == null ? null : webUri(eventTag(event, 'r'));
    final radius = BorderRadius.circular(kDefaultPadding * 2);
    final edit = onEdit;

    Widget pill(VoidCallback onTap) {
      return ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: kDefaultPadding * 8),
        child: Material(
          color: theme.scaffoldBackgroundColor,
          shape: StadiumBorder(side: outline),
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: kDefaultPadding / 2,
                vertical: kDefaultPadding / 3,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: kDefaultPadding / 4,
                children: [
                  if (event == null)
                    AppIcon(LucideIcons.plus,
                        size: kDefaultPadding * 0.65, color: theme.hintColor),
                  Flexible(
                    child: CustomEmojiText(
                      preview,
                      emojis: emojis,
                      maxLines: 1,
                      style: theme.textTheme.labelMedium,
                    ),
                  ),
                  if (event != null && (edit != null || destination != null))
                    AppIcon(
                      edit != null ? LucideIcons.pencil : LucideIcons.link,
                      size: kDefaultPadding * 0.65,
                      color: theme.hintColor,
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final tail = Padding(
      padding: EdgeInsetsDirectional.only(
        start: tailAbove ? kDefaultPadding / 4 : kDefaultPadding / 2,
        top: 1,
        bottom: 1,
      ),
      child: Column(
        crossAxisAlignment:
            tailAbove ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        spacing: 1,
        children: [
          for (final diameter in tailAbove
              ? const [kDefaultPadding * 0.15, kDefaultPadding * 0.3]
              : const [kDefaultPadding * 0.3, kDefaultPadding * 0.15])
            Padding(
              padding: EdgeInsetsDirectional.only(
                start: tailAbove && diameter == kDefaultPadding * 0.3
                    ? kDefaultPadding / 5
                    : 0,
              ),
              child: SizedBox.square(
                dimension: diameter,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: tailAbove ? theme.scaffoldBackgroundColor : null,
                    shape: BoxShape.circle,
                    border: Border.fromBorderSide(outline),
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (tailAbove) tail,
        if (edit != null)
          pill(edit)
        else
          MenuAnchor(
            controller: controller,
            consumeOutsideTap: true,
            crossAxisUnconstrained: false,
            style: MenuStyle(
              backgroundColor:
                  WidgetStatePropertyAll(theme.scaffoldBackgroundColor),
              padding: const WidgetStatePropertyAll(EdgeInsets.zero),
              maximumSize: const WidgetStatePropertyAll(
                Size(kDefaultPadding * 14, kDefaultPadding * 12),
              ),
              shape: WidgetStatePropertyAll(RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(kDefaultPadding / 1.5),
                side: outline,
              )),
            ),
            menuChildren: [
              Padding(
                padding: const EdgeInsets.all(kDefaultPadding / 2),
                child: _StatusReadContent(
                  message: message,
                  emojis: emojis,
                  link: destination,
                  onLinkTap: controller.close,
                ),
              ),
            ],
            builder: (context, controller, _) =>
                pill(() => controller.open(position: Offset.zero)),
          ),
        if (!tailAbove) tail,
      ],
    );
  }
}

class _StatusReadContent extends StatelessWidget {
  const _StatusReadContent({
    required this.message,
    required this.emojis,
    required this.link,
    this.onLinkTap,
  });

  final String message;
  final Map<String, CustomEmoji> emojis;
  final Uri? link;
  final VoidCallback? onLinkTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final destination = link;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: kDefaultPadding / 4,
      children: [
        CustomEmojiText(
          message,
          emojis: emojis,
          style: theme.textTheme.bodySmall?.copyWith(height: 1.35),
        ),
        if (destination != null)
          Semantics(
            link: true,
            child: InkWell(
              onTap: () {
                onLinkTap?.call();
                openWebPage(url: destination.toString());
              },
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: kDefaultPadding / 5),
                child: Text(
                  destination.host,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.primaryColor,
                    decoration: TextDecoration.underline,
                    decorationColor: theme.primaryColor,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _StatusCloseButton extends StatelessWidget {
  const _StatusCloseButton({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    const size = kDefaultPadding * 1.6;
    return Tooltip(
      message: MaterialLocalizations.of(context).closeButtonTooltip,
      child: SizedBox.square(
        dimension: size,
        child: AppIconButton(
          icon: FeatureIcons.closeRaw,
          size: size,
          iconSize: kDefaultPadding * 0.7,
          onClicked: onTap,
        ),
      ),
    );
  }
}

Future<void> showProfileStatusEditor(BuildContext context, Metadata author) {
  final status = profileStatuses.watch(author.pubkey).value;
  final event = isProfileStatusVisible(status, DateTime.now()) ? status : null;
  return showDialog<void>(
    context: context,
    builder: (_) => _EditProfileStatus(
      author: author,
      message: event?.content ?? '',
      expiresAt: profileStatusExpiry(event),
      link: event == null ? '' : webUri(eventTag(event, 'r'))?.toString() ?? '',
      emojis: event == null
          ? const []
          : CustomEmoji.fromTags(event.tags).values.toList(),
      hasStatus: event != null,
    ),
  );
}

class _EditProfileStatus extends HookWidget {
  const _EditProfileStatus({
    required this.author,
    required this.message,
    required this.expiresAt,
    required this.link,
    required this.emojis,
    required this.hasStatus,
  });

  final Metadata author;
  final String message;
  final DateTime? expiresAt;
  final String link;
  final List<CustomEmoji> emojis;
  final bool hasStatus;

  @override
  Widget build(BuildContext context) {
    final messageController = useTextEditingController(text: message);
    final linkController = useTextEditingController(text: link);
    final selected = useState(emojis);
    final expiry = useState(expiresAt == null ? 0 : -1);
    final saving = useState(false);
    final showLink = useState(link.isNotEmpty);
    useListenable(messageController);
    final theme = Theme.of(context);
    final strings = context.t;
    final labels = [
      strings.statusNever,
      strings.statusOneHour,
      strings.statusFourHours,
      strings.statusOneDay,
      strings.statusOneWeek,
    ];
    const lifetimes = [
      null,
      Duration(hours: 1),
      Duration(hours: 4),
      Duration(days: 1),
      Duration(days: 7),
    ];

    Future<void> save({bool clear = false}) async {
      final signer = currentSigner;
      if (signer == null ||
          signer.getPublicKey() != author.pubkey ||
          saving.value) {
        return;
      }
      final text = clear ? '' : messageController.text.trim();
      final rawLink = clear ? '' : linkController.text.trim();
      final uri = webUri(rawLink);
      if ((!clear && (text.isEmpty || text.characters.length > 100)) ||
          (rawLink.isNotEmpty && uri == null)) {
        BotToastUtils.showError(context.t.invalidProfileStatus);
        return;
      }
      saving.value = true;
      var success = false;
      try {
        success = await profileStatuses.publish(
          signer: signer,
          message: text,
          link: uri,
          expires: expiry.value == -1
              ? expiresAt
              : lifetimes[expiry.value] == null
                  ? null
                  : DateTime.now().add(lifetimes[expiry.value]!),
          emojis: selected.value,
        );
      } catch (_) {
        success = false;
      } finally {
        if (context.mounted) {
          saving.value = false;
          if (success) {
            Navigator.pop(context);
          } else {
            BotToastUtils.showUnreachableRelaysError();
          }
        }
      }
    }

    final title =
        hasStatus ? strings.editProfileStatus : strings.setProfileStatus;
    final count = messageController.text.characters.length;
    final radius = BorderRadius.circular(kDefaultPadding);
    const inset = kDefaultPadding / 1.5;

    return Dialog(
      insetPadding: const EdgeInsets.all(kDefaultPadding * 0.75),
      backgroundColor: theme.scaffoldBackgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: theme.dividerColor, width: 0.5),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: kDefaultPadding * 16),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(inset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: kDefaultPadding / 2,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(title,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                  ),
                  _StatusCloseButton(
                    onTap: saving.value ? null : () => Navigator.pop(context),
                  ),
                ],
              ),
              Center(
                child: ConstrainedBox(
                  constraints:
                      const BoxConstraints(maxWidth: kDefaultPadding * 11),
                  child: Column(
                    spacing: kDefaultPadding / 4,
                    children: [
                      TextField(
                        controller: messageController,
                        style: theme.textTheme.bodyMedium,
                        enabled: !saving.value,
                        maxLength: 100,
                        maxLines: 3,
                        minLines: 1,
                        textAlign: TextAlign.center,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          hintText: strings.profileStatusLabel,
                          counterText: '',
                          fillColor: theme.cardColor,
                          filled: true,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: kDefaultPadding / 2,
                          ),
                          prefixIconConstraints: const BoxConstraints.tightFor(
                            width: kDefaultPadding * 1.8,
                            height: kDefaultPadding * 1.8,
                          ),
                          suffixIconConstraints: const BoxConstraints.tightFor(
                            width: kDefaultPadding * 1.8,
                            height: kDefaultPadding * 1.8,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: radius,
                            borderSide: BorderSide(
                                color: theme.dividerColor, width: 0.5),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: radius,
                            borderSide: BorderSide(color: theme.primaryColor),
                          ),
                          prefixIcon: const SizedBox.shrink(),
                          suffixIcon: CustomIconButtonWithTooltip(
                            message: strings.customEmojis,
                            icon: LucideIcons.smile,
                            size: kDefaultPadding * 0.75,
                            backgroundColor: kTransparent,
                            onClicked: () async {
                              if (saving.value) {
                                return;
                              }
                              final emoji =
                                  await showCustomEmojiPicker(context);
                              if (emoji != null && context.mounted) {
                                final entry = emoji.withAvailableShortcode({
                                  for (final item in selected.value)
                                    item.shortcode: item.image,
                                });
                                insertCustomEmoji(messageController, entry);
                                selected.value = [...selected.value, entry];
                              }
                            },
                          ),
                        ),
                      ),
                      Center(
                        child: CommonThumbnail(
                          image: author.picture,
                          width: kDefaultPadding * 2.2,
                          height: kDefaultPadding * 2.2,
                          radius: kDefaultPadding * 1.1,
                          isRound: true,
                          isPfp: true,
                        ),
                      ),
                      Text(
                        '$count/100',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelSmall
                            ?.copyWith(color: theme.hintColor),
                      ),
                    ],
                  ),
                ),
              ),
              if (showLink.value)
                TextField(
                  controller: linkController,
                  enabled: !saving.value,
                  keyboardType: TextInputType.url,
                  decoration: InputDecoration(
                    hintText: strings.statusLink,
                    prefixIcon: const Icon(FeatureIcons.link),
                  ),
                )
              else
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed:
                        saving.value ? null : () => showLink.value = true,
                    style: TextButton.styleFrom(
                      backgroundBuilder: (_, __, child) => child!,
                      backgroundColor: kTransparent,
                      foregroundColor: theme.primaryColor,
                      padding: const EdgeInsets.symmetric(
                          vertical: kDefaultPadding / 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: theme.textTheme.labelMedium,
                    ),
                    icon: const Icon(LucideIcons.plus,
                        size: kDefaultPadding * 0.7),
                    label: Text(strings.statusAddLink),
                  ),
                ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: kDefaultPadding / 4,
                children: [
                  Text(strings.statusClearAfter,
                      style: theme.textTheme.labelMedium),
                  _StatusExpiryStrip(
                    labels: labels,
                    value: expiry.value,
                    onChanged:
                        saving.value ? null : (value) => expiry.value = value,
                  ),
                  if (expiresAt != null)
                    Semantics(
                      selected: expiry.value == -1,
                      child: InkWell(
                        onTap: saving.value ? null : () => expiry.value = -1,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              vertical: kDefaultPadding / 4),
                          child: Text(
                            strings.statusKeepExpiry,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: expiry.value == -1
                                  ? theme.primaryColor
                                  : theme.hintColor,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              Wrap(
                alignment:
                    hasStatus ? WrapAlignment.spaceBetween : WrapAlignment.end,
                spacing: kDefaultPadding / 2,
                runSpacing: kDefaultPadding / 4,
                children: [
                  if (hasStatus)
                    TextButton(
                      style: TextButton.styleFrom(
                        backgroundBuilder: (_, __, child) => child!,
                        backgroundColor: kTransparent,
                        foregroundColor: kRed,
                        textStyle: theme.textTheme.labelMedium,
                      ),
                      onPressed: saving.value ? null : () => save(clear: true),
                      child: Text(strings.clearProfileStatus),
                    ),
                  TextButton(
                    onPressed:
                        saving.value || messageController.text.trim().isEmpty
                            ? null
                            : save,
                    child: saving.value
                        ? SpinKitCircle(
                            color: theme.primaryColorDark,
                            size: kDefaultPadding,
                          )
                        : Text(strings.share.capitalizeFirst()),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusExpiryStrip extends StatelessWidget {
  const _StatusExpiryStrip({
    required this.labels,
    required this.value,
    required this.onChanged,
  });

  final List<String> labels;
  final int value;
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onSelect = onChanged;
    final segmentRadius = BorderRadius.circular(kDefaultPadding / 4);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(kDefaultPadding / 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(kDefaultPadding / 5),
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final (index, label) in labels.indexed)
                    Semantics(
                      selected: index == value,
                      button: true,
                      child: Material(
                        color: index == value
                            ? theme.scaffoldBackgroundColor
                            : kTransparent,
                        borderRadius: segmentRadius,
                        child: InkWell(
                          borderRadius: segmentRadius,
                          onTap:
                              onSelect == null ? null : () => onSelect(index),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: kDefaultPadding / 3,
                              vertical: kDefaultPadding / 4,
                            ),
                            child: Text(
                              label,
                              maxLines: 1,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: index == value
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
