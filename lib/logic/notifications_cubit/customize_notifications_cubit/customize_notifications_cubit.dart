import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common/notifications/local_notification_manager.dart';
import '../../../common/notifications/notification_helper.dart';
import '../../../common/notifications/notification_topics.dart';
import '../../../common/notifications/push_core.dart';
import '../../../utils/bot_toast_util.dart';
import '../../../utils/utils.dart';

part 'customize_notifications_state.dart';

class CustomizeNotificationsCubit extends Cubit<CustomizeNotificationsState> {
  CustomizeNotificationsCubit()
      : super(
          const CustomizeNotificationsState(
            notifFollowings: false,
            notifMentionsReplies: true,
            notifReactions: true,
            notifReposts: true,
            notifZaps: true,
            refresh: true,
            enablePushNotification: true,
            notifPrivateMessage: true,
            notifMaxMentions: true,
          ),
        ) {
    init();
  }

  bool isUpdated = false;

  void init() {
    final c = nostrRepository.currentAppCustomization!;
    if (!isClosed) {
      emit(
        state.copyWith(
          notifFollowings: c.notifFollowings,
          notifMentionsReplies: c.notifMentionsReplies,
          notifHighlights: c.notifHighlights,
          notifReactions: c.notifReactions,
          notifReposts: c.notifReposts,
          notifZaps: c.notifZaps,
          enablePushNotification: c.enablePushNotification,
          notifPrivateMessage: c.notifPrivateMessage,
          notifMaxMentions: c.notifMaxMentions,
          notifDigest: c.notifDigest,
          notifNews: c.notifNews,
        ),
      );
    }
  }

  void setFollowings() {
    if (state.notifFollowings && abort()) {
      BotToastUtils.showError(t.oneNotifOptionAvailable.capitalizeFirst());
      return;
    }

    isUpdated = true;

    if (!isClosed) {
      emit(
        state.copyWith(
          notifFollowings: !state.notifFollowings,
        ),
      );
    }
  }

  void setPushNotification() {
    isUpdated = true;

    if (!isClosed) {
      emit(
        state.copyWith(
          enablePushNotification: !state.enablePushNotification,
        ),
      );
    }
  }

  void setMaxMentions() {
    isUpdated = true;

    if (!isClosed) {
      emit(
        state.copyWith(
          notifMaxMentions: !state.notifMaxMentions,
        ),
      );
    }
  }

  void setDigest(bool value) {
    NotificationTopics.save(digest: value);

    if (!isClosed) {
      emit(state.copyWith(notifDigest: value));
    }
  }

  void setNews(bool value) {
    NotificationTopics.save(news: value);

    if (!isClosed) {
      emit(state.copyWith(notifNews: value));
    }
  }

  void setPrivateMessages() {
    isUpdated = true;

    if (!isClosed) {
      emit(
        state.copyWith(
          notifPrivateMessage: !state.notifPrivateMessage,
        ),
      );
    }
  }

  void setMentionsReplies() {
    if (state.notifMentionsReplies && abort()) {
      BotToastUtils.showError(t.oneNotifOptionAvailable.capitalizeFirst());
      return;
    }

    isUpdated = true;
    if (!isClosed) {
      emit(
        state.copyWith(
          notifMentionsReplies: !state.notifMentionsReplies,
        ),
      );
    }
  }

  void setZaps() {
    if (state.notifZaps && abort()) {
      BotToastUtils.showError(t.oneNotifOptionAvailable.capitalizeFirst());
      return;
    }

    isUpdated = true;
    if (!isClosed) {
      emit(
        state.copyWith(
          notifZaps: !state.notifZaps,
        ),
      );
    }
  }

  void setHighlights() {
    if (state.notifHighlights && abort()) {
      BotToastUtils.showError(t.oneNotifOptionAvailable.capitalizeFirst());
      return;
    }

    isUpdated = true;
    if (!isClosed) {
      emit(state.copyWith(notifHighlights: !state.notifHighlights));
    }
  }

  void setReactions() {
    if (state.notifReactions && abort()) {
      BotToastUtils.showError(t.oneNotifOptionAvailable.capitalizeFirst());
      return;
    }

    isUpdated = true;
    if (!isClosed) {
      emit(
        state.copyWith(
          notifReactions: !state.notifReactions,
        ),
      );
    }
  }

  void setReposts() {
    if (state.notifReposts && abort()) {
      BotToastUtils.showError(t.oneNotifOptionAvailable.capitalizeFirst());
      return;
    }

    isUpdated = true;

    emit(
      state.copyWith(
        notifReposts: !state.notifReposts,
      ),
    );
  }

  bool abort() {
    int count = 0;

    if (state.notifFollowings) {
      count++;
    }

    if (state.notifMentionsReplies) {
      count++;
    }

    if (state.notifHighlights) {
      count++;
    }

    if (state.notifReactions) {
      count++;
    }

    if (state.notifReposts) {
      count++;
    }

    if (state.notifZaps) {
      count++;
    }

    return count == 1;
  }

  @override
  Future<void> close() async {
    if (isUpdated) {
      final c = nostrRepository.currentAppCustomization;

      c!.notifFollowings = state.notifFollowings;
      c.notifMentionsReplies = state.notifMentionsReplies;
      c.notifHighlights = state.notifHighlights;
      c.notifReactions = state.notifReactions;
      c.notifReposts = state.notifReposts;
      c.notifZaps = state.notifZaps;
      c.enablePushNotification = state.enablePushNotification;
      c.notifPrivateMessage = state.notifPrivateMessage;
      c.notifMaxMentions = state.notifMaxMentions;

      nostrRepository.appCustomizations[c.pubkey] = c;

      if (state.enablePushNotification) {
        await LocalNotificationManager.instance.initNotifications();
        await notificationsCubit.refreshPushConfiguration();
      } else {
        await NotificationHelper.sharedInstance.logout();
        await PushCore.sharedInstance.disable();
      }

      nostrRepository.broadcastCurrentAppCustomization();
      nostrRepository.saveAppCustomization();
      notificationsCubit.cleanAndSubscribe();
    }

    return super.close();
  }
}
