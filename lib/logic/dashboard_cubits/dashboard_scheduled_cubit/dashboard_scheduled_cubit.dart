import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nostr_core_enhanced/services/schedule_dvm_service.dart';

import '../../../repositories/nostr_functions_repository.dart';
import '../../../utils/bot_toast_util.dart';
import '../../../utils/utils.dart';

part 'dashboard_scheduled_state.dart';

class DashboardScheduledCubit extends Cubit<DashboardScheduledState> {
  DashboardScheduledCubit() : super(const DashboardScheduledState());

  ScheduleDvmService get _service => NostrFunctionsRepository.scheduleDvm;

  Future<void> getScheduledNotes() async {
    final signer = currentSigner;

    if (isClosed || signer == null) {
      return;
    }

    emit(state.copyWith(isLoading: true));

    final notes = await _service.getPending(signer);

    if (isClosed) {
      return;
    }

    emit(state.copyWith(notes: notes, isLoading: false));
  }

  Future<bool> deleteNote(String jobId) async {
    final signer = currentSigner;

    if (signer == null) {
      return false;
    }

    final cancel = BotToastUtils.showLoading();
    final result = await _service.cancel(signer: signer, jobId: jobId);
    cancel.call();

    if (result.isSuccess) {
      _updateScheduledNotes();
      return true;
    }

    _showError(result.status);
    return false;
  }

  Future<void> publishNote(DvmPendingItem item) async {
    final signer = currentSigner;

    if (signer == null) {
      return;
    }

    final cancel = BotToastUtils.showLoading();
    final result = await _service.publishNow(signer: signer, item: item);
    cancel.call();

    if (result.isSuccess) {
      BotToastUtils.showSuccess(t.notePublished.capitalizeFirst());
      _updateScheduledNotes();
    } else {
      _showError(result.status);
    }
  }

  Future<void> rescheduleNote(DvmPendingItem item, DateTime newDate) async {
    final signer = currentSigner;

    if (signer == null) {
      return;
    }

    final cancel = BotToastUtils.showLoading();
    final result = await _service.reschedule(
      signer: signer,
      item: item,
      at: newDate,
    );
    cancel.call();

    if (result.isSuccess) {
      BotToastUtils.showSuccess(t.noteScheduled.capitalizeFirst());
      _updateScheduledNotes();
    } else {
      _showError(result.status);
    }
  }

  void _showError(ScheduleDvmStatus status) {
    BotToastUtils.showError(
      status == ScheduleDvmStatus.cancelFailed
          ? t.errorDeletingContent.capitalizeFirst()
          : t.errorSendingEvent.capitalizeFirst(),
    );
  }

  void _updateScheduledNotes() {
    Future.delayed(const Duration(seconds: 2)).then((_) => getScheduledNotes());
  }
}
