import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../logic/write_note_cubit/write_note_cubit.dart';
import '../../../../models/detailed_note_model.dart';
import '../../../../models/unpaid_note.dart';
import '../../../../routes/navigator.dart';
import '../../../../utils/utils.dart';
import '../../../widgets/fluid_sheet.dart';
import '../../../write_note_view/widgets/paid_note_process.dart';
import '../dashboard_items.dart';
import '../dashboard_layout.dart';

class PaidNotesDashboard extends StatefulWidget {
  const PaidNotesDashboard({super.key});

  @override
  State<PaidNotesDashboard> createState() => _PaidNotesDashboardState();
}

class _PaidNotesDashboardState extends State<PaidNotesDashboard> {
  late List<UnpaidNote> _notes = _load();

  List<UnpaidNote> _load() {
    final signer = currentSigner;
    return signer == null
        ? []
        : localDatabaseRepository.getUnpaidNotes(signer.getPublicKey());
  }

  void _reload() {
    if (mounted) {
      setState(() => _notes = _load());
    }
  }

  Future<void> _pay(UnpaidNote unpaid) async {
    await showAppModalSheet(
      context: context,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      builder: (_) => BlocProvider(
        create: (_) => WriteNoteCubit(null, isMention: false, isQuote: false)
          ..toBeSubmittedEvent = unpaid.event
          ..relays = unpaid.relays,
        child: const PaidNoteProcess(checkZap: true),
      ),
    );
    _reload();
  }

  Future<void> _delete(UnpaidNote unpaid) async {
    YNavigator.pop(context);
    await localDatabaseRepository.removeUnpaidNote(
      currentSigner!.getPublicKey(),
      unpaid.event.id,
    );
    _reload();
  }

  @override
  Widget build(BuildContext context) => DashboardPage(
        title: context.t.unpaidNotes,
        slivers: [
          if (_notes.isEmpty)
            DashboardEmpty(
              description: context.t.noUnpaidNotes,
              icon: LucideIcons.wallet,
            )
          else
            DashboardSliverCard(
              itemCount: _notes.length,
              itemBuilder: (_, index) {
                final unpaid = _notes[index];
                final item = DashboardItem.of(
                  DetailedNoteModel.fromEvent(unpaid.event),
                )!;

                return DashboardItemRow(
                  item: item,
                  showStats: false,
                  date: dateFormat4.format(item.model.createdAt),
                  onTap: () => _pay(unpaid),
                  onDelete: (_) => _delete(unpaid),
                );
              },
            ),
        ],
      );
}
