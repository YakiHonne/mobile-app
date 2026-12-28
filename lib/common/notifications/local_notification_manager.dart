import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../models/app_models/diverse_functions.dart';
import '../../utils/utils.dart';
import 'grouped_notifications.dart';
import 'notification_tap.dart';
import 'push_core.dart';

NotificationChannel? notificationChannel;

typedef NotificationTapCallback = void Function(Map<String, dynamic> data);

class LocalNotificationManager with WidgetsBindingObserver {
  LocalNotificationManager._internal();

  static final LocalNotificationManager _instance =
      LocalNotificationManager._internal();
  static LocalNotificationManager get instance => _instance;
  bool _isInitialized = false;
  bool _observingLifecycle = false;
  Future<void>? _initialization;
  int _lastNotificationId = 0;

  /// Initialize Awesome Notifications and permissions
  Future<void> initNotifications() async {
    // The registered desktop plugin does not implement notification methods.
    if (!isMobilePlatform) {
      return;
    }
    if (!_observingLifecycle) {
      WidgetsBinding.instance.addObserver(this);
      _observingLifecycle = true;
    }

    if (!_isInitialized) {
      final runningInitialization = _initialization;
      if (runningInitialization != null) {
        await runningInitialization;
      } else {
        final initialization = _initializeNotifications();
        _initialization = initialization;
        try {
          await initialization;
        } finally {
          if (identical(_initialization, initialization)) {
            _initialization = null;
          }
        }
      }
    }

    await _requestPermissionIfNeeded();
  }

  Future<void> _initializeNotifications() async {
    notificationChannel = NotificationChannel(
      channelGroupKey: 'yaki_group',
      channelKey: 'yaki_channel',
      channelShowBadge: true,
      channelName: 'Basic notifications',
      channelDescription: 'Notification channel for YakiHonne alerts',
      importance: NotificationImportance.High,
      icon: 'resource://drawable/ic_notification',
      ledColor: kPurple,
    );

    await AwesomeNotifications().initialize(
      'resource://drawable/ic_notification',
      [notificationChannel!],
    );
    AwesomeNotifications().setListeners(
      onActionReceivedMethod: onActionReceivedMethod,
      onNotificationCreatedMethod: onNotificationCreatedMethod,
      onNotificationDisplayedMethod: onNotificationDisplayedMethod,
      onDismissActionReceivedMethod: onDismissActionReceivedMethod,
    );
    _isInitialized = true;
  }

  Future<void> _requestPermissionIfNeeded() async {
    final isEnabled =
        nostrRepository.currentAppCustomization?.enablePushNotification ??
            false;
    if (!isEnabled ||
        !canSign() ||
        !Platform.isAndroid ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }

    final isAllowed = await AwesomeNotifications().isNotificationAllowed();
    if (!isAllowed &&
        localDatabaseRepository.getNotificationPrompter() == null) {
      try {
        await AwesomeNotifications().requestPermissionToSendNotifications(
          permissions: [
            NotificationPermission.Vibration,
            NotificationPermission.Sound,
            NotificationPermission.Light,
            NotificationPermission.PreciseAlarms,
          ],
        );
      } catch (e) {
        // ponytail: awesome_notifications throws a native NPE when there's no
        // attached Activity (e.g. triggered from a background push callback
        // with a detached isolate); permission prompt just won't show this
        // time, retried on next app launch.
        if (kDebugMode) {
          print('Failed to request notification permission: $e');
        }
        await localDatabaseRepository.removeNotificationPrompter();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_requestPermissionIfNeeded());
    }
  }

  /// Called by UnifiedPush (Android)
  Future<void> onNewEndpoint(String endpoint, String instance) async {
    final token = endpoint.split('token=').last;
    if (token.isNotEmpty) {
      PushCore.sharedInstance.registration.onToken();
    }
    final isEnabled =
        nostrRepository.currentAppCustomization?.enablePushNotification ??
            false;
    if (token.isNotEmpty && isEnabled && canSign()) {
      notificationsCubit.setPushNotifications(token);
    }
  }

  /// Called by UnifiedPush (Android)
  Future<void> onMessage(Uint8List message, String instance) async {
    if (!canSign() ||
        !(nostrRepository.currentAppCustomization?.enablePushNotification ??
            false)) {
      return;
    }

    int notificationID = message.hashCode;
    String showTitle = '';
    String showContent = '';
    Map<String, String> payload = const {};

    try {
      final result = utf8.decode(message);
      final jsonMap = json.decode(result);

      notificationID = jsonMap.hashCode;
      showTitle = jsonMap['gcm.notification.title'] ?? 'YakiHonne';
      showContent = jsonMap['gcm.notification.body'] ?? 'New message';
      payload = NotificationTap.payloadOf(jsonMap);
    } catch (e) {
      showContent = "You've received a message";
    }

    showLocalNotification(
      notificationID,
      showTitle,
      showContent,
      payload: payload,
    );
  }

  @visibleForTesting
  int nextNotificationId() {
    final now = DateTime.now().millisecondsSinceEpoch;
    _lastNotificationId =
        now > _lastNotificationId ? now : _lastNotificationId + 1;
    return _lastNotificationId % 10000;
  }

  /// Show a local notification
  Future<void> showLocalNotification(
    int notificationID,
    String title,
    String body, {
    Map<String, String>? payload,
  }) async {
    if (!isMobilePlatform) {
      return;
    }
    if (notificationChannel == null) {
      await initNotifications();
    }

    final isAllowed = await AwesomeNotifications().isNotificationAllowed();
    if (!isAllowed) {
      if (kDebugMode) {
        print('Notifications not allowed');
      }
      return;
    }

    try {
      final content = NotificationContent(
        id: nextNotificationId(),
        channelKey: 'yaki_channel',
        title: title,
        body: body,
        payload: payload,
        wakeUpScreen: true,
        icon: 'resource://drawable/ic_notification',
        backgroundColor: kPurple,
      );

      if (!Platform.isAndroid || !await GroupedNotifications.show(content)) {
        await AwesomeNotifications().createNotification(content: content);
      }
    } catch (e) {
      // ponytail: user disabled the yaki_channel notification channel at OS level;
      // isNotificationAllowed() doesn't catch this per-channel case.
      if (kDebugMode) {
        print('Failed to show notification: $e');
      }
    }
  }

  /// Handle notification taps from both platforms
  void handleNotificationTap(NotificationTap tap) {
    if (kDebugMode) {
      print('Notification tapped: $tap');
    }

    singleEventCubit.handleNotificationTap(tap);
  }

  // ===================== AwesomeNotifications listeners =====================

  @pragma('vm:entry-point')
  static Future<void> onActionReceivedMethod(
      ReceivedAction receivedAction) async {
    if (receivedAction.actionType == ActionType.Default) {
      LocalNotificationManager.instance.handleNotificationTap(
        NotificationTap.fromPayload(receivedAction.payload ?? const {}),
      );
    }
  }

  @pragma('vm:entry-point')
  static Future<void> onNotificationCreatedMethod(
    ReceivedNotification receivedNotification,
  ) async {
    if (kDebugMode) {
      print('Notification created: ${receivedNotification.id}');
    }
  }

  @pragma('vm:entry-point')
  static Future<void> onNotificationDisplayedMethod(
    ReceivedNotification receivedNotification,
  ) async {
    if (kDebugMode) {
      print('Notification displayed: ${receivedNotification.id}');
    }
  }

  @pragma('vm:entry-point')
  static Future<void> onDismissActionReceivedMethod(
    ReceivedAction receivedAction,
  ) async {
    if (kDebugMode) {
      print('Notification dismissed: ${receivedAction.id}');
    }
  }
}
