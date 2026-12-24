import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/services/schedule_dvm_service.dart';

import '../../../../logic/dashboard_cubits/dashboard_scheduled_cubit/dashboard_scheduled_cubit.dart';
import '../../../../models/detailed_note_model.dart';
import '../../../../routes/navigator.dart';
import '../../../../utils/utils.dart';
import '../../../widgets/dotted_container.dart';
import '../../../widgets/fluid_sheet.dart';
import '../../../widgets/modal_sheet_container.dart';
import '../../../widgets/parsed_content_display.dart';
import '../../../widgets/pull_down_global_button.dart';
import '../dashboard_items.dart';
import '../dashboard_layout.dart';

class ScheduledDashboard extends StatefulWidget {
  const ScheduledDashboard({super.key, this.isModal = false});

  final bool isModal;

  @override
  State<ScheduledDashboard> createState() => _ScheduledDashboardState();
}

class _ScheduledDashboardState extends State<ScheduledDashboard> {
  @override
  void initState() {
    super.initState();
    context.read<DashboardScheduledCubit>().getScheduledNotes();
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<DashboardScheduledCubit, DashboardScheduledState>(
        builder: (context, state) {
          final content = _content(context, state);

          if (!widget.isModal) {
            return DashboardPage(
              title: context.t.scheduled.capitalizeFirst(),
              slivers: [content],
            );
          }

          return DraggableScrollableSheet(
            initialChildSize: 0.7,
            maxChildSize: 0.9,
            snap: true,
            snapSizes: const [0.7],
            expand: false,
            builder: (_, scrollController) => CustomScrollView(
              controller: scrollController,
              slivers: [
                SliverPadding(
                  padding:
                      const EdgeInsets.symmetric(vertical: kDefaultPadding),
                  sliver: content,
                ),
              ],
            ),
          );
        },
      );

  Widget _content(BuildContext context, DashboardScheduledState state) {
    if (state.notes.isNotEmpty) {
      return DashboardSliverCard(
        itemCount: state.notes.length,
        itemBuilder: (_, index) => _ScheduledRow(note: state.notes[index]),
      );
    }

    return state.isLoading
        ? const DashboardLoading()
        : DashboardEmpty(
            title: context.t.noScheduledNotesFound,
            description: context.t.noScheduledNotesFoundDesc,
            icon: LucideIcons.calendar,
          );
  }
}

class _ScheduledRow extends StatelessWidget {
  const _ScheduledRow({required this.note});

  final DvmPendingItem note;

  void _open(BuildContext context, DetailedNoteModel model) =>
      showAppModalSheet(
        context: context,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        builder: (_) => ParsedContentDisplay(
          content: model.content,
          emojis: model.emojis,
        ),
      );

  void _delete(BuildContext context) => confirmDashboardDelete(
        context,
        type: context.t.note,
        onDelete: () async {
          final isDeleted = await context
              .read<DashboardScheduledCubit>()
              .deleteNote(note.jobId);

          if (isDeleted && context.mounted) {
            YNavigator.pop(context);
          }
        },
      );

  void _reschedule(BuildContext context) {
    final now = DateTime.now();
    final scheduled =
        DateTime.fromMillisecondsSinceEpoch(note.scheduledAt * 1000);
    var selected = scheduled.isBefore(now) ? now : scheduled;

    showCupertinoModalPopup(
      context: context,
      builder: (sheetContext) => ModalSheetContainer(
        height: MediaQuery.sizeOf(context).height * 0.4,
        padding: const EdgeInsets.symmetric(horizontal: kDefaultPadding / 2),
        child: Column(
          children: [
            const ModalBottomSheetHandle(),
            Text(
              context.t.reschedule.capitalizeFirst(),
              style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            Expanded(
              child: CupertinoDatePicker(
                initialDateTime: selected,
                minimumDate: now.subtract(const Duration(seconds: 1)),
                onDateTimeChanged: (value) => selected = value,
              ),
            ),
            SafeArea(
              top: false,
              child: SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () async {
                    await context
                        .read<DashboardScheduledCubit>()
                        .rescheduleNote(note, selected);

                    if (sheetContext.mounted) {
                      Navigator.pop(sheetContext);
                    }
                  },
                  child: Text(context.t.reschedule.capitalizeFirst()),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final model = DetailedNoteModel.fromEvent(
      note.toPreviewEvent(currentSigner!.getPublicKey()),
    );
    final cubit = context.read<DashboardScheduledCubit>();

    return DashboardItemRow(
      item: DashboardItem.of(model)!,
      showStats: false,
      date: dateFormat3.format(model.createdAt),
      onTap: () => _open(context, model),
      menu: PullDownGlobalButton(
        model: model,
        icon: LucideIcons.ellipsis,
        iconColor: Theme.of(context).highlightColor,
        iconSize: 20,
        size: 32,
        enableRepublish: true,
        publishTitle: context.t.publish.capitalizeFirst(),
        onRepublish: () => cubit.publishNote(note),
        enableReschedule: true,
        onReschedule: () => _reschedule(context),
        enableDelete: true,
        onDelete: () => _delete(context),
      ),
    );
  }
}
