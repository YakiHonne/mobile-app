import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../../models/article_model.dart';
import '../../../models/curation_model.dart';
import '../../../models/detailed_note_model.dart';
import '../../../models/flash_news_model.dart';
import '../../../models/video_model.dart';
import '../../../repositories/nostr_functions_repository.dart';
import '../../../utils/bot_toast_util.dart';
import '../../../utils/utils.dart';

part 'dashboard_home_state.dart';

class DashboardHomeCubit extends Cubit<DashboardHomeState> {
  DashboardHomeCubit() : super(const DashboardHomeState()) {
    init();
  }

  static const int _latestPerType = 2;

  Future<void> init() async {
    final pubkey = currentSigner?.getPublicKey();

    if (pubkey == null) {
      _emit(state.copyWith(isLoading: false, isLoadingDrafts: false));
      return;
    }

    await Future.wait([
      _loadPosts(pubkey),
      _guard(() async {
        final stats = await NostrFunctionsRepository.getRcUserStats(pubkey);
        _emit(state.copyWith(stats: {...state.stats, ...stats}));
      }),
      getArticlesDrafts(),
    ]);
  }

  Future<void> _loadPosts(String pubkey) async {
    await Future.wait([
      _guard(() async {
        final notes = await NostrFunctionsRepository.getRcPopularNotes(pubkey);
        _emit(state.copyWith(popular: notes));
      }),
      getLatestContent(),
    ]);
    _emit(state.copyWith(isLoading: false));
  }

  Future<void> getArticlesDrafts() async {
    await _guard(() async {
      final events = await NostrFunctionsRepository.getEventsAsync(
        kinds: [EventKind.LONG_FORM_DRAFT],
        pubkeys: [currentSigner!.getPublicKey()],
      );
      _emit(
        state.copyWith(
          drafts: [
            for (final event in events) Article.fromEvent(event, isDraft: true),
          ],
        ),
      );
    });
    _emit(state.copyWith(isLoadingDrafts: false));
  }

  Future<void> getLatestContent() => _guard(() async {
        final events = await NostrFunctionsRepository.getEventsAsync(
          kinds: [
            EventKind.LONG_FORM,
            EventKind.CURATION_ARTICLES,
            EventKind.CURATION_VIDEOS,
            EventKind.VIDEO_HORIZONTAL,
            EventKind.VIDEO_VERTICAL,
            EventKind.LEGACY_VIDEO_HORIZONTAL,
            EventKind.LEGACY_VIDEO_VERTICAL,
          ],
          pubkeys: [currentSigner!.getPublicKey()],
          limit: 10,
        );
        _emit(state.copyWith(latest: latestOf(events)));
      });

  static List<BaseEventModel> latestOf(List<Event> events) {
    final sorted = [...events]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    Iterable<Event> pick(bool Function(int kind) isType) =>
        sorted.where((event) => isType(event.kind)).take(_latestPerType);

    final latest = <BaseEventModel>[
      ...pick((kind) => kind == EventKind.LONG_FORM).map(Article.fromEvent),
      ...pick(VideoModel.isVideo).map(VideoModel.fromEvent),
      ...pick(
        (kind) =>
            kind == EventKind.CURATION_ARTICLES ||
            kind == EventKind.CURATION_VIDEOS,
      ).map((event) => Curation.fromEvent(event, '')),
    ];

    return latest..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<void> onDeleteContent(String id) async {
    final cancel = BotToastUtils.showLoading();
    final isSuccessful =
        await NostrFunctionsRepository.deleteEvent(eventId: id);

    if (isSuccessful) {
      getLatestContent();
      getArticlesDrafts();
    } else {
      BotToastUtils.showError(t.errorDeletingContent.capitalizeFirst());
    }

    cancel.call();
  }

  Future<void> _guard(Future<void> Function() load) async {
    try {
      await load();
    } catch (error, stack) {
      lg.w('Dashboard could not load: $error\n$stack');
    }
  }

  void _emit(DashboardHomeState state) {
    if (!isClosed) {
      emit(state);
    }
  }
}
