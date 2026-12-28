import 'package:equatable/equatable.dart';

enum NotificationType { event, privateMessage, news, group }

class NotificationTap extends Equatable {
  const NotificationTap({
    this.type = NotificationType.event,
    this.eventId = '',
    this.screen = '',
  });

  factory NotificationTap.fromPayload(Map<dynamic, dynamic> payload) {
    String text(String key) {
      final value = payload[key];
      return value is String ? value.trim() : '';
    }

    final eventId = text('event_id');

    return NotificationTap(
      type: switch (text('type')) {
        'private_message' => NotificationType.privateMessage,
        'news' => NotificationType.news,
        _group => NotificationType.group,
        _ => NotificationType.event,
      },
      eventId: eventId.isNotEmpty ? eventId : text('id'),
      screen: text('screen'),
    );
  }

  static const _group = 'notification_group';
  static const groupPayload = {'type': _group};

  static const _keys = ['type', 'event_id', 'screen'];

  static Map<String, String> payloadOf(Map<dynamic, dynamic> message) => {
        for (final key in _keys)
          if (message[key] case final String value) key: value,
      };

  final NotificationType type;
  final String eventId;
  final String screen;

  bool get opensNothing =>
      type != NotificationType.privateMessage &&
      type != NotificationType.group &&
      eventId.isEmpty &&
      (type != NotificationType.news || screen.isEmpty);

  @override
  List<Object> get props => [type, eventId, screen];
}
