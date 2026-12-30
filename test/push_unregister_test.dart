import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unifiedpush_android/unifiedpush_android.dart';
import 'package:yakihonne/common/notifications/push_core.dart';
import 'package:yakihonne/models/app_models/app_customization.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
import 'package:yakihonne/utils/utils.dart';

const _app = 'yakihonne-instance';
const _old = 'default';

class _Phone {
  final registered = <String>{};
  final calls = <String>[];
  bool? isListening;
  bool failUnregister = false;
  Completer<void>? holdRegister;

  Future<Object?> push(MethodCall call) async {
    calls.add(call.method);
    final instance = (call.arguments as List?)?.firstOrNull as String?;
    if (call.method == 'registerApp') {
      await holdRegister?.future;
      registered.add(instance!);
    }
    if (call.method == 'unregister') {
      if (failUnregister) {
        throw PlatformException(code: 'refused');
      }
      registered.remove(instance);
    }
    return true;
  }

  Future<Object?> grouped(MethodCall call) async {
    if (call.method == 'setListening') {
      isListening = call.arguments as bool;
    }
    return null;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const pushChannel =
      MethodChannel('org.unifiedpush.flutter.connector.PLUGIN_CHANNEL');
  const groupedChannel = MethodChannel('grouped_notifications');
  const apnChannel = MethodChannel('apn_notifications');

  late _Phone phone;
  late PushCore core;
  late List<String> apnCalls;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    localDatabaseRepository = LocalDatabaseRepository();
    nostrRepository = NostrDataRepository()
      ..currentAppCustomization = AppCustomization(pubkey: 'me');
    final keys = Keychain.generate();
    currentSigner = Bip340EventSigner(keys.private, keys.public);

    UnifiedPushAndroid.registerWith();
    phone = _Phone();
    apnCalls = [];
    core = PushCore.forTest(isAndroid: true);
    messenger
      ..setMockMethodCallHandler(pushChannel, phone.push)
      ..setMockMethodCallHandler(groupedChannel, phone.grouped)
      ..setMockMethodCallHandler(apnChannel, (call) async {
        apnCalls.add(call.method);
        return null;
      });
  });

  tearDown(() {
    core.registration.stop();
    currentSigner = null;
    for (final channel in [pushChannel, groupedChannel, apnChannel]) {
      messenger.setMockMethodCallHandler(channel, null);
    }
  });

  test('turning push off unregisters what was registered', () async {
    await core.setup();
    expect(phone.registered, {_app});

    await core.disable();
    expect(phone.registered, isEmpty);
  });

  test('a phone registered under the old name is cleared too', () async {
    phone.registered.addAll([_old, _app]);
    await core.disable();
    expect(phone.registered, isEmpty);
  });

  test('push can be turned on again, as after switching accounts', () async {
    for (var i = 0; i < 3; i++) {
      await core.setup();
      expect(phone.registered, {_app});
      expect(phone.isListening, isTrue);
      await core.disable();
      expect(phone.registered, isEmpty);
    }
  });

  test('turning off while registering still ends unregistered', () async {
    phone.holdRegister = Completer();
    final setup = core.setup();
    await pumpEventQueue();
    final disable = core.disable();
    await pumpEventQueue();
    phone.holdRegister!.complete();
    await Future.wait([setup, disable]);
    expect(phone.registered, isEmpty);

    phone.holdRegister = null;
    await core.setup();
    expect(phone.registered, {_app});
  });

  test('a refused unregister does not stop logout or a new start', () async {
    await core.setup();
    phone.failUnregister = true;
    await core.disable();
    expect(phone.registered, {_app});

    phone.failUnregister = false;
    await core.setup();
    await core.disable();
    expect(phone.registered, isEmpty);
  });

  group('at start', () {
    setUp(() => phone.registered.add(_app));

    test('a signed in account with push on stays registered', () async {
      await core.skipIfUnused();
      expect(phone.registered, {_app});
      expect(phone.calls, isEmpty);
      expect(phone.isListening, isNull);
    });

    test('push off clears an old registration', () async {
      nostrRepository.currentAppCustomization!.enablePushNotification = false;
      await core.skipIfUnused();
      expect(phone.registered, isEmpty);
      expect(phone.isListening, isFalse);
    });

    test('signed out clears an old registration', () async {
      FlutterSecureStorage.setMockInitialValues({'private_keys_map': '{}'});
      currentSigner = null;
      nostrRepository.currentAppCustomization = null;
      await core.skipIfUnused();
      expect(phone.registered, isEmpty);
    });

    for (final keys in [null, '{"0":"key"}']) {
      test('an account that did not load stays registered, $keys', () async {
        FlutterSecureStorage.setMockInitialValues({
          if (keys != null) 'private_keys_map': keys,
        });
        currentSigner = null;
        await core.skipIfUnused();
        expect(phone.registered, {_app});
        expect(phone.isListening, isFalse);
      });
    }

    test('a view only account clears an old registration', () async {
      currentSigner = Bip340EventSigner(null, Keychain.generate().public);
      await core.skipIfUnused();
      expect(phone.registered, isEmpty);
    });

    test('a refusal does not stop the start', () async {
      phone.failUnregister = true;
      nostrRepository.currentAppCustomization!.enablePushNotification = false;
      await core.skipIfUnused();
      expect(phone.calls, ['unregister']);
      expect(phone.registered, {_app});
    });
  });

  group('iPhone', () {
    const start = 'requestNotificationPermission';
    const stop = 'stopNotifications';

    setUp(() => core = PushCore.forTest(isIOS: true));

    tearDown(() {
      expect(phone.calls, isEmpty);
      expect(phone.isListening, isNull);
    });

    test('stops push by itself, and starts it again', () async {
      await core.setup();
      await core.disable();
      await core.setup();
      expect(apnCalls, [start, stop, start]);
    });

    test('a refusal does not stop the logout', () async {
      messenger.setMockMethodCallHandler(
        apnChannel,
        (_) async => throw PlatformException(code: 'refused'),
      );
      await core.disable();
    });

    test('stays on at start for an account with push on', () async {
      await core.skipIfUnused();
      expect(apnCalls, isEmpty);
    });

    test('stops at start when push is off', () async {
      nostrRepository.currentAppCustomization!.enablePushNotification = false;
      await core.skipIfUnused();
      expect(apnCalls, [stop]);
    });

    test('stops at start for a view only account', () async {
      currentSigner = Bip340EventSigner(null, Keychain.generate().public);
      await core.skipIfUnused();
      expect(apnCalls, [stop]);
    });

    test('stops at start when signed out', () async {
      FlutterSecureStorage.setMockInitialValues({'private_keys_map': '{}'});
      currentSigner = null;
      await core.skipIfUnused();
      expect(apnCalls, [stop]);
    });

    for (final keys in [null, '{"0":"key"}']) {
      test('stays on when the account did not load, $keys', () async {
        FlutterSecureStorage.setMockInitialValues({
          if (keys != null) 'private_keys_map': keys,
        });
        currentSigner = null;
        await core.skipIfUnused();
        expect(apnCalls, isEmpty);
      });
    }
  });

  test('desktop calls nothing', () async {
    core = PushCore.forTest();
    await core.setup();
    await core.disable();
    await core.skipIfUnused();
    expect(apnCalls, isEmpty);
    expect(phone.calls, isEmpty);
  });
}
