import 'dart:async';

import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:flutter/widgets.dart';

import '../../models/app_models/app_customization.dart';
import '../../models/app_models/diverse_functions.dart';
import '../../utils/utils.dart';
import '../../views/notifications_view/widgets/notification_topics_card.dart';

class NotificationTopics {
  NotificationTopics._();

  static const digest = 'digest';
  static const news = 'news';

  static const _registerDelay = Duration(seconds: 1);
  static const _askDelay = Duration(seconds: 2);
  static const _askAttempts = 150;

  static Timer? _registerTimer;
  static Timer? _askTimer;

  static List<String> of(AppCustomization? customization) => [
        if (customization?.notifDigest ?? false) digest,
        if (customization?.notifNews ?? false) news,
      ];

  static void save({bool? digest, bool? news}) {
    final customization = nostrRepository.currentAppCustomization;
    if (customization == null) {
      return;
    }

    final before = of(customization);
    customization
      ..notifDigest = digest ?? customization.notifDigest
      ..notifNews = news ?? customization.notifNews;
    _markAsked(customization);
    _registerTimer?.cancel();

    if (before.every(of(customization).contains)) {
      _registerTimer = Timer(_registerDelay, _register);
    } else {
      _register();
    }
  }

  static void _register() =>
      unawaited(notificationsCubit.refreshPushConfiguration());

  static void _markAsked(AppCustomization customization) {
    customization.askedNotifTopics = true;
    nostrRepository.broadcastCurrentAppCustomization();
    nostrRepository.saveAppCustomization();
  }

  static bool get canAsk {
    final customization = nostrRepository.currentAppCustomization;
    return canSign() &&
        customization != null &&
        customization.enablePushNotification &&
        !customization.askedNotifTopics &&
        of(customization).isEmpty;
  }

  static void askLater() {
    if (!isMobilePlatform) {
      return;
    }
    scheduleAsk();
  }

  @visibleForTesting
  static Future<bool> Function() isAllowedByPhone =
      () => AwesomeNotifications().isNotificationAllowed();

  @visibleForTesting
  static void scheduleAsk() {
    if (!canAsk) {
      return;
    }

    final pubkey = currentSigner!.getPublicKey();
    var attempts = 0;
    _askTimer?.cancel();
    _askTimer = Timer.periodic(_askDelay, (timer) async {
      attempts++;

      bool isStillWanted() =>
          timer.isActive &&
          canAsk &&
          currentSigner!.getPublicKey() == pubkey;

      if (!isStillWanted() || attempts > _askAttempts) {
        timer.cancel();
        return;
      }

      if (!_isMainScreenOnTop()) {
        return;
      }

      if (!await isAllowedByPhone()) {
        timer.cancel();
        return;
      }

      if (!isStillWanted() || !_isMainScreenOnTop()) {
        return;
      }

      timer.cancel();
      _markAsked(nostrRepository.currentAppCustomization!);
      final context = nostrRepository.currentContext();
      if (!context.mounted) {
        return;
      }
      showAdaptiveModal<void>(
        context,
        backgroundColor: kTransparent,
        builder: (_) => const NotificationTopicsCard(),
      );
    });
  }

  static bool _isMainScreenOnTop() {
    final context = nostrRepository.currentContext();
    return context.mounted &&
        !Navigator.of(context, rootNavigator: true).canPop();
  }
}
