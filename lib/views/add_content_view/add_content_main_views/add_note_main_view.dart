import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:mention_tag_text_field/mention_tag_text_field.dart';
import 'package:nostr_core_enhanced/models/metadata.dart';
import 'package:nostr_core_enhanced/nostr/event.dart';
import 'package:nostr_core_enhanced/nostr/event_signer/event_signer.dart';
import 'package:nostr_core_enhanced/nostr/nips/nip_019.dart';

import '../../../logic/add_content_cubit/add_content_cubit.dart';
import '../../../logic/write_note_cubit/write_note_cubit.dart';
import '../../../models/detailed_note_model.dart';
import '../../../models/flash_news_model.dart';
import '../../../routes/navigator.dart';
import '../../../utils/utils.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/content_published_modal.dart';
import '../../widgets/custom_icon_buttons.dart';
import '../../widgets/fluid_sheet.dart';
import '../../widgets/parsed_content_display.dart';
import '../../write_note_view/widgets/paid_note_process.dart';
import '../../write_note_view/write_note_view.dart';
import '../widgets/add_content_appbar.dart';

class AddNoteMainView extends HookWidget {
  const AddNoteMainView({
    super.key,
    this.attachedEvent,
    this.isMention,
    this.isQuote,
    this.content,
    this.onSuccess,
    this.selectedExternalRelay,
  });

  final BaseEventModel? attachedEvent;
  final String? content;
  final bool? isMention;
  final bool? isQuote;
  final String? selectedExternalRelay;
  final Function(Event)? onSuccess;

  @override
  Widget build(BuildContext context) {
    final isPaid = useState(false);
    final useSourceRelay =
        useState(appSettingsManagerCubit.getNoteSourceRelay() != null);
    final controller = useMemoized(() => MentionTagTextEditingController(), []);
    final scheduled = useState<DateTime?>(null);
    final signer = useState(currentSigner!);

    useEffect(() {
      return () {
        controller.dispose();
      };
    }, [controller]);

    useEffect(
      () {
        if (controller.text.isEmpty) {
          try {
            final text =
                (content ?? nostrRepository.userDrafts?.noteDraft ?? '')
                    .replaceAll('‡', '');

            controller.setText = text;
          } catch (e) {
            lg.i(e);
          }
        }
        return null;
      },
      [],
    );

    final components = <Widget>[];

    components.add(
      BlocBuilder<WriteNoteCubit, WriteNoteState>(
        builder: (context, state) {
          return Padding(
            padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
            child: AddContentAppbar(
              actionButtonText: scheduled.value != null
                  ? context.t.schedule.capitalize()
                  : context.t.publish.capitalize(),
              isActionButtonEnabled: true,
              extra: _titleRow(controller, signer, context),
              onActionClicked: () {
                context.read<WriteNoteCubit>().postNote(
                      content: getRawText(controller),
                      signer: signer.value,
                      isPaid: isPaid.value,
                      useSourceRelay: useSourceRelay.value,
                      selectedExternalRelay: selectedExternalRelay,
                      scheduled: scheduled.value,
                      onPaymentProcess: () {
                        showAppModalSheet(
                          context: context,
                          builder: (_) {
                            return BlocProvider.value(
                              value: context.read<WriteNoteCubit>(),
                              child: const PaidNoteProcess(
                                checkZap: false,
                              ),
                            );
                          },
                          backgroundColor:
                              Theme.of(context).scaffoldBackgroundColor,
                        );
                      },
                      onSuccess: (ev) {
                        Navigator.pop(context);
                        onSuccess?.call(ev);
                        if (!isPaid.value) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            final rootContext =
                                YNavigator.navigatorKey.currentContext ??
                                    nostrRepository.currentContext();
                            if (rootContext.mounted) {
                              showContentPublishedModalSheet(
                                rootContext,
                                event: DetailedNoteModel.fromEvent(ev),
                                contentType: AppContentType.note,
                              );
                            }
                          });
                        }
                      },
                    );
              },
            ),
          );
        },
      ),
    );

    if (scheduled.value != null) {
      components.add(
        GestureDetector(
          onTap: () {
            showScheduledNoteDatePicker(
              context: context,
              onDateTimeChanged: (value) {
                scheduled.value = value;
              },
              scheduled: scheduled.value,
            );
          },
          behavior: HitTestBehavior.opaque,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: kDefaultPadding / 2,
              vertical: kDefaultPadding / 4,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(kDefaultPadding / 2),
              color: Theme.of(context).cardColor,
              border: Border.all(
                color: Theme.of(context).dividerColor,
                width: 0.5,
              ),
            ),
            margin: const EdgeInsets.only(
              left: kDefaultPadding / 2,
              right: kDefaultPadding / 2,
              top: kDefaultPadding / 2,
            ),
            child: Row(
              children: [
                AppIcon(
                  FeatureIcons.calendar,
                  size: 20,
                  color: Theme.of(context).highlightColor,
                ),
                const SizedBox(width: kDefaultPadding / 4),
                Expanded(
                  child: Text(
                    context.t.scheduledOn(
                      date: dateFormat3.format(scheduled.value!),
                    ),
                  ),
                ),
                CustomIconButton(
                  onClicked: () {
                    scheduled.value = null;
                  },
                  icon: FeatureIcons.closeRaw,
                  size: 17,
                  backgroundColor: kTransparent,
                  vd: -2,
                ),
              ],
            ),
          ),
        ),
      );
    }

    components.add(
      Expanded(
        child: BlocBuilder<AddContentCubit, AddContentState>(
          builder: (context, state) {
            return NoteWritingComponent(
              isPaid: isPaid,
              useSourceRelay: useSourceRelay,
              scheduled: scheduled,
              selectedExternalRelay: selectedExternalRelay,
              isNewNote:
                  state.displayBottomNavigationBar && attachedEvent == null,
              controller: controller,
              isMention: isMention,
              attachedEvent: attachedEvent,
              signer: signer,
              onSignerChanged: (s) {
                signer.value = s;
              },
            );
          },
        ),
      ),
    );

    return BlocProvider(
      create: (context) => WriteNoteCubit(
        attachedEvent,
        isMention: isMention ?? false,
        isQuote: isQuote ?? false,
      ),
      child: Column(
        children: components,
      ),
    );
  }

  Row _titleRow(
    MentionTagTextEditingController controller,
    ValueNotifier<EventSigner> signer,
    BuildContext context,
  ) {
    return Row(
      children: [
        TextButton(
          onPressed: () async {
            final content = getRawText(controller);

            if (content.trim().isNotEmpty) {
              final emojis = await context
                  .read<WriteNoteCubit>()
                  .previewEmojis(content, signer.value);
              if (!context.mounted) {
                return;
              }
              showAppModalSheet(
                context: context,
                builder: (_) {
                  return ParsedContentDisplay(
                    content: content,
                    baseEventModel: attachedEvent,
                    emojis: emojis,
                  );
                },
                backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              );
            }
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: kDefaultPadding / 1.5,
            ),
            child: Text(context.t.preview,
                style: Theme.of(context).textTheme.labelMedium!.copyWith(
                      fontWeight: FontWeight.w600,
                      color: isFluid()
                          ? Theme.of(context).primaryColorDark
                          : kWhite,
                    )),
          ),
        ),
        const SizedBox(
          width: kDefaultPadding / 4,
        ),
      ],
    );
  }

  String getRawText(MentionTagTextEditingController controller) {
    final text = controller.text;
    final mentions = controller.mentions;

    final rawContent = text.replaceAllMapped(mentionToken, (match) {
      final removedMention = mentions.removeAt(0);

      if (removedMention is Metadata) {
        return 'nostr:${Nip19.encodePubkey(removedMention.pubkey)}';
      } else {
        return '#$removedMention';
      }
    });

    return rawContent;
  }
}
