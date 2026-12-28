import 'package:flutter_test/flutter_test.dart';
import 'package:yakihonne/common/notifications/push_registration.dart';

void main() {
  late int retries;
  late PushRegistration registration;

  setUp(() {
    retries = 0;
    registration = PushRegistration(retry: () => retries++);
  });

  testWidgets('a token in time shows nothing and never retries',
      (tester) async {
    registration.start();
    await tester.pump(const Duration(seconds: 5));
    registration.onToken();
    await tester.pump(const Duration(hours: 2));
    expect(registration.isFailing.value, isFalse);
    expect(retries, 0);
    registration.stop();
  });

  testWidgets('no answer counts as a failure and is tried again',
      (tester) async {
    registration.start();
    await tester.pump(const Duration(seconds: 29));
    expect(registration.isFailing.value, isFalse);
    await tester.pump(const Duration(seconds: 1));
    expect(registration.isFailing.value, isTrue);
    expect(retries, 0);
    await tester.pump(const Duration(minutes: 1));
    expect(retries, 1);
    registration.stop();
  });

  testWidgets('a refusal waits longer each time, at most 30 minutes',
      (tester) async {
    for (final minutes in [1, 2, 4, 8, 16, 30, 30]) {
      final before = retries;
      registration
        ..start()
        ..onFailed();
      await tester
          .pump(Duration(minutes: minutes) - const Duration(seconds: 1));
      expect(retries, before);
      await tester.pump(const Duration(seconds: 1));
      expect(retries, before + 1);
    }
    registration.stop();
  });

  testWidgets('a late token clears the failure and the waiting',
      (tester) async {
    registration.start();
    await tester.pump(const Duration(seconds: 40));
    registration.onToken();
    expect(registration.isFailing.value, isFalse);
    await tester.pump(const Duration(hours: 1));
    expect(retries, 0);
    registration.stop();
  });

  testWidgets('turning push off stops the retries', (tester) async {
    registration.onFailed();
    registration.stop();
    await tester.pump(const Duration(hours: 1));
    expect(registration.isFailing.value, isFalse);
    expect(retries, 0);
    registration.stop();
  });
}
