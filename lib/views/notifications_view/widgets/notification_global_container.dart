// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../../models/app_models/diverse_functions.dart';
import '../../../models/app_models/extended_model.dart';
import '../../../models/detailed_note_model.dart';
import '../../../models/event_relation.dart';
import '../../../routes/navigator.dart';
import '../../../utils/utils.dart';
import '../../dm_view/widgets/dm_details.dart';
import '../../wallet_cashu_view/widgets/cashu_history.dart';
import '../../wallet_view/send_zaps_view/send_zaps_view.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/data_providers.dart';
import '../../widgets/event_page.dart';
import '../../widgets/note_stats.dart';
import '../../write_note_view/write_note_view.dart';
import 'notification_event_quote.dart';
import 'notification_image_container.dart';

class NotificationGlobalContainer extends StatefulWidget {
  const NotificationGlobalContainer({
    super.key,
    required this.mainEvent,
    this.filterButton,
    this.isRestored = false,
  });

  final Event mainEvent;
  final Widget? filterButton;
  final bool isRestored;

  @override
  State<NotificationGlobalContainer> createState() =>
      _NotificationGlobalContainerState();
}

class _NotificationGlobalContainerState
    extends State<NotificationGlobalContainer> {
  Event? relatedEvent;
  late ExtendedEvent _ev;
  late EventRelation _eventRelation;

  @override
  void initState() {
    super.initState();
    _ev = ExtendedEvent.fromEv(widget.mainEvent);
    _eventRelation = EventRelation.fromEvent(widget.mainEvent);
    metadataCubit.requestMetadata(getPubkey(widget.mainEvent));
  }

  @override
  Widget build(BuildContext context) {
    final ev = _ev;

    return Slidable(
      key: ValueKey(widget.mainEvent.id),
      enabled:
          (ev.kind == EventKind.TEXT_NOTE || ev.kind == EventKind.COMMENT) &&
              ev.isUserTagged() &&
              widget.filterButton == null &&
              canSign(),
      endActionPane: ActionPane(
        motion: const DrawerMotion(),
        children: [
          _zapButton(context),
          _replyButton(context),
          _dmButton(context),
        ],
      ),
      child: _notificationContent(context),
    );
  }

  Padding _notificationContent(BuildContext context) {
    final isPremium = getPremiumStatus(widget.mainEvent);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: kDefaultPadding / 2),
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => onClick.call(context),
        child: MetadataProvider(
          pubkey: getPubkey(widget.mainEvent),
          child: (metadata, isNip05Valid) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Opacity(
                  opacity: widget.isRestored ? 0.4 : 1,
                  child: NotificationImageContainer(
                    metadata: metadata,
                    event: _eventRelation,
                    isPremium: isPremium,
                  ),
                ),
                const SizedBox(
                  width: kDefaultPadding / 2,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    StringUtil.formatTimeDifference(
                                      DateTime.fromMillisecondsSinceEpoch(
                                        widget.mainEvent.createdAt * 1000,
                                      ),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelMedium!
                                        .copyWith(
                                          color:
                                              Theme.of(context).highlightColor,
                                        ),
                                  ),
                                ),
                                if (isPremium) ...[
                                  const SizedBox(
                                    width: kDefaultPadding / 4,
                                  ),
                                  const PremiumBadge(),
                                ],
                              ],
                            ),
                          ),
                          if (widget.filterButton != null) widget.filterButton!,
                        ],
                      ),
                      const SizedBox(
                        height: kDefaultPadding / 8,
                      ),
                      IgnorePointer(
                        ignoring: widget.filterButton != null,
                        child: Opacity(
                          opacity: widget.isRestored ? 0.4 : 1,
                          child: NotificationEventQuote(
                            eventRelation: _eventRelation,
                            metadata: metadata,
                            onRelatedEvent: (event) {
                              relatedEvent = event;
                            },
                            onClick: () => onClick.call(context),
                            maxLines: widget.isRestored ? 1 : 3,
                            isTextOnly: widget.filterButton != null,
                          ),
                        ),
                      ),
                      if (widget.isRestored)
                        Text(
                          context.t.spamRestored,
                          style:
                              Theme.of(context).textTheme.labelMedium!.copyWith(
                                    color: Theme.of(context).highlightColor,
                                  ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Expanded _dmButton(BuildContext context) {
    return Expanded(
      child: SlidableButton(
        onClick: () {
          YNavigator.pushPage(
            context,
            (context) => DmDetails(pubkey: widget.mainEvent.pubkey),
          );
        },
        label: context.t.chat,
        backgroundColor: noGreen,
        borderRadius: 0,
        effectiveForegroundColor: kWhite,
        icon: FeatureIcons.messageFilled,
      ),
    );
  }

  Expanded _replyButton(BuildContext context) {
    return Expanded(
      child: SlidableButton(
        onClick: () {
          final note = DetailedNoteModel.fromEvent(widget.mainEvent);

          showAdaptiveModal(
            context,
            builder: (_) {
              final isComment = shouldReplyAsComment(note);

              return AddReply(
                attachedEvent: note,
                isComment: isComment,
                onSuccess: (ev) {
                  notesEventsCubit.addEventRelatedData(
                    event: ev,
                    replyNoteId: note.id,
                  );
                },
                replyContent: {
                  'pubkey': note.pubkey,
                  'pTags': note.cleanPtags(),
                  'date': note.createdAt,
                  'content': note.content,
                  'replyData': note.replyData(),
                },
              );
            },
            dialogHeight: 640,
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          );
        },
        label: context.t.reply,
        backgroundColor: noBlue,
        borderRadius: 0,
        effectiveForegroundColor: kWhite,
        icon: FeatureIcons.commentsFilled,
      ),
    );
  }

  Expanded _zapButton(BuildContext context) {
    return Expanded(
      child: SlidableButton(
        onClick: () async {
          final m =
              await metadataCubit.getAvailableMetadata(widget.mainEvent.pubkey);

          if (context.mounted) {
            showAdaptiveModal(
              context,
              builder: (_) {
                return SendZapsView(
                  metadata: m,
                  eventId: widget.mainEvent.id,
                  isZapSplit: false,
                  zapSplits: const [],
                );
              },
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            );
          }
        },
        label: context.t.zap,
        backgroundColor: noOrange,
        borderRadius: 0,
        effectiveForegroundColor: kWhite,
        icon: FeatureIcons.zapFilled,
      ),
    );
  }

  void onClick(BuildContext context) {
    // Open Cashu history modal for NutZaps
    if (widget.mainEvent.kind == EventKind.CASHU_NUTZAP) {
      showAdaptiveModal(
        context,
        dialogHeight: 620,
        backgroundColor: Colors.transparent,
        builder: (context) => const CashuHistory(initialIndex: 2),
      );
      return;
    }

    if (relatedEvent != null) {
      final page = eventPage(
        widget.mainEvent.kind == EventKind.REACTION ||
                widget.mainEvent.kind == EventKind.REPOST ||
                widget.mainEvent.kind == EventKind.ZAP ||
                widget.mainEvent.kind == EventKind.CASHU_NUTZAP
            ? relatedEvent!
            : widget.mainEvent,
      );

      if (page != null) {
        YNavigator.pushPage(context, (context) => page);
      }
    } else {
      final page = eventPage(widget.mainEvent);

      if (page != null) {
        YNavigator.pushPage(
          context,
          (context) => page,
        );
      }
    }
  }

  String getZapContent() {
    if (widget.mainEvent.kind == EventKind.ZAP ||
        widget.mainEvent.kind == EventKind.CASHU_NUTZAP) {
      final result = getZapPubkey(widget.mainEvent.tags);
      return result.last;
    }

    return '';
  }
}

class SlidableButton extends StatelessWidget {
  const SlidableButton({
    super.key,
    required this.backgroundColor,
    required this.effectiveForegroundColor,
    required this.borderRadius,
    required this.icon,
    required this.label,
    required this.onClick,
  });

  final Color backgroundColor;
  final Color effectiveForegroundColor;
  final double borderRadius;
  final IconData icon;
  final String label;
  final Function() onClick;

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: OutlinedButton(
        onPressed: () {
          onClick.call();
          Slidable.of(context)?.close();
        },
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.all(kDefaultPadding / 4),
          backgroundColor: backgroundColor,
          disabledForegroundColor: effectiveForegroundColor.withValues(
            alpha: 0.38,
          ),
          iconColor: effectiveForegroundColor,
          foregroundColor: effectiveForegroundColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius),
          ),
          side: BorderSide.none,
        ).copyWith(
            overlayColor: desktopNoHoverOverlay(effectiveForegroundColor)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: kDefaultPadding / 4,
          children: [
            AppIcon(
              icon,
              size: 20,
              color: effectiveForegroundColor,
            ),
            Text(
              label.capitalizeFirst(),
              style: Theme.of(context).textTheme.labelMedium!.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

String getPubkey(Event event) {
  if (event.kind == EventKind.ZAP) {
    final result = getZapPubkey(event.tags);
    return result.first;
  } else {
    return event.pubkey;
  }
}
