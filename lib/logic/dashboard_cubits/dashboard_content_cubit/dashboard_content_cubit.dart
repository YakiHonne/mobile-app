import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../../models/article_model.dart';
import '../../../models/curation_model.dart';
import '../../../models/detailed_note_model.dart';
import '../../../models/flash_news_model.dart';
import '../../../models/picture_model.dart';
import '../../../models/smart_widgets_components.dart';
import '../../../models/video_model.dart';
import '../../../repositories/nostr_functions_repository.dart';
import '../../../utils/bot_toast_util.dart';
import '../../../utils/utils.dart';

part 'dashboard_content_state.dart';

class DashboardContentCubit extends Cubit<DashboardContentState> {
  DashboardContentCubit(this.type) : super(const DashboardContentState()) {
    load();
  }

  static const int _pageSize = 20;

  final AppContentType type;
  int _lastLoad = 0;

  Future<void> load({bool isMore = false}) async {
    final signer = currentSigner;

    if (isClosed) {
      return;
    }

    if (signer == null || (isMore && state.content.isEmpty)) {
      emit(state.copyWith(isLoading: false, updatingState: UpdatingState.idle));
      return;
    }

    final loadId = ++_lastLoad;
    emit(
      state.copyWith(
        updatingState: isMore ? UpdatingState.progress : UpdatingState.success,
      ),
    );

    List<Event> events = [];

    try {
      events = await NostrFunctionsRepository.getEventsAsync(
        kinds: _kinds,
        pubkeys: [signer.getPublicKey()],
        limit: _pageSize,
        until: isMore
            ? state.content.last.createdAt.toSecondsSinceEpoch() - 1
            : null,
      );
    } catch (error, stack) {
      lg.w('Dashboard could not load ${type.name}: $error\n$stack');
    }

    if (isClosed || loadId != _lastLoad) {
      return;
    }

    emit(
      state.copyWith(
        content: [
          if (isMore) ...state.content,
          ...events.map(_tryModelOf).nonNulls,
        ],
        isLoading: false,
        updatingState:
            events.isEmpty ? UpdatingState.idle : UpdatingState.success,
      ),
    );
  }

  List<int> get _kinds => switch (type) {
        AppContentType.article => [EventKind.LONG_FORM],
        AppContentType.note => [EventKind.TEXT_NOTE, EventKind.REPOST],
        AppContentType.curation => [
            EventKind.CURATION_ARTICLES,
            EventKind.CURATION_VIDEOS,
          ],
        AppContentType.video => [
            EventKind.VIDEO_HORIZONTAL,
            EventKind.VIDEO_VERTICAL,
            EventKind.LEGACY_VIDEO_HORIZONTAL,
            EventKind.LEGACY_VIDEO_VERTICAL,
          ],
        AppContentType.picture => [EventKind.PICTURE],
        AppContentType.smartWidget => [EventKind.SMART_WIDGET_ENH],
      };

  BaseEventModel? _tryModelOf(Event event) {
    try {
      return _modelOf(event);
    } catch (error) {
      lg.w('Dashboard skipped event ${event.id}: $error');
      return null;
    }
  }

  BaseEventModel _modelOf(Event event) => switch (type) {
        AppContentType.article => Article.fromEvent(event),
        AppContentType.curation => Curation.fromEvent(event, ''),
        AppContentType.video => VideoModel.fromEvent(event),
        AppContentType.picture => PictureModel.fromEvent(event),
        AppContentType.smartWidget => SmartWidget.fromEvent(event),
        AppContentType.note => event.kind == EventKind.TEXT_NOTE
            ? DetailedNoteModel.fromEvent(event)
            : RepostModel.fromEvent(event),
      };

  Future<void> onDeleteContent(String id) async {
    final cancel = BotToastUtils.showLoading();
    final isSuccessful = type == AppContentType.note
        ? await notesEventsCubit.deleteNote(id)
        : await NostrFunctionsRepository.deleteEvent(eventId: id);

    if (isSuccessful) {
      load();
    } else {
      BotToastUtils.showError(t.errorDeletingContent.capitalizeFirst());
    }

    cancel.call();
  }
}
