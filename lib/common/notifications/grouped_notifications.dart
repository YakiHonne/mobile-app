import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:flutter/services.dart';

import '../../utils/utils.dart';
import 'notification_tap.dart';

class GroupedNotifications {
  static const _channel = MethodChannel('grouped_notifications');
  static const _key = 'yaki_notifications';
  static const _summaryId = 10000;

  static Future<void> setListening(bool isListening) async {
    try {
      await _channel.invokeMethod<void>('setListening', isListening);
    } catch (e) {
      lg.w('Push state not reported: $e');
    }
  }

  static Future<bool> show(NotificationContent content) async {
    final summary = NotificationContent(
      id: _summaryId,
      channelKey: content.channelKey!,
      groupKey: _key,
      title: 'YakiHonne',
      payload: NotificationTap.groupPayload,
      icon: content.icon,
      backgroundColor: content.backgroundColor,
    );

    try {
      return await _channel.invokeMethod<bool>('show', {
            'notification': {...content.toMap(), 'groupKey': _key},
            'summary': summary.toMap(),
          }) ??
          false;
    } catch (e) {
      lg.w('Notification shown without its group: $e');
      return false;
    }
  }
}
