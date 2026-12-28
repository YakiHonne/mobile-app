import 'package:flutter_test/flutter_test.dart';
import 'package:yakihonne/common/notifications/local_notification_manager.dart';

void main() {
  test('notifications shown at the same moment get different ids', () {
    final manager = LocalNotificationManager.instance;
    final ids = [for (var i = 0; i < 200; i++) manager.nextNotificationId()];

    expect(ids.toSet(), hasLength(ids.length));
    expect(ids.every((id) => id >= 0 && id < 10000), isTrue);
  });
}
