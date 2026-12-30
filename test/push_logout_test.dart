import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/core/nostr_core_repository.dart';
import 'package:nostr_core_enhanced/db/nostr_cache_manager.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unifiedpush_android/unifiedpush_android.dart';
import 'package:yakihonne/common/notifications/notification_helper.dart';
import 'package:yakihonne/common/notifications/push_core.dart';
import 'package:yakihonne/logic/app_settings_manager_cubit/app_settings_manager_cubit.dart';
import 'package:yakihonne/logic/contact_list_cubit/contact_list_cubit.dart';
import 'package:yakihonne/logic/creator_subscriptions_cubit/creator_subscriptions_cubit.dart';
import 'package:yakihonne/logic/dms_cubit/dms_cubit.dart';
import 'package:yakihonne/logic/notifications_cubit/customize_notifications_cubit/customize_notifications_cubit.dart';
import 'package:yakihonne/logic/notifications_cubit/notifications_cubit.dart';
import 'package:yakihonne/logic/points_management_cubit/points_management_cubit.dart';
import 'package:yakihonne/logic/relay_info_cubit/relay_info_cubit.dart';
import 'package:yakihonne/logic/subscription_cubit/subscription_cubit.dart';
import 'package:yakihonne/models/app_models/app_customization.dart';
import 'package:yakihonne/repositories/communities_repository.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
import 'package:yakihonne/utils/utils.dart';

const _token = 'phone-1';

mixin _Quiet on Fake {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

class _Communities extends Fake with _Quiet implements CommunitiesRepository {}

class _Points extends Fake with _Quiet implements PointsManagementCubit {}

class _Subscription extends Fake with _Quiet implements SubscriptionCubit {}

class _Creators extends Fake with _Quiet implements CreatorSubscriptionsCubit {}

class _Contacts extends Fake with _Quiet implements ContactListCubit {}

class _Dms extends Fake with _Quiet implements DmsCubit {}

class _AppSettings extends Fake
    with _Quiet
    implements AppSettingsManagerCubit {}

class _RelayInfo extends Fake with _Quiet implements RelayInfoCubit {}

class _Notifications extends Fake with _Quiet implements NotificationsCubit {
  Future<void> Function()? onClear;

  @override
  Future<void> clear() async => onClear?.call();

  @override
  Future<void> refreshPushConfiguration() =>
      NotificationHelper.sharedInstance.setNotification(_token, [1]);
}

class _NoNetwork extends NostrCore {
  _NoNetwork() : super(db: NostrDB(), loadRemoteCache: false);

  @override
  Future<void> connectRelays(
    List<String> relays, {
    bool? fromIdleState,
    bool? waitForAuth,
    Duration? connectTimeout,
  }) async {}
}

class _Signer extends Bip340EventSigner {
  _Signer(super.privateKey, super.publicKey);

  final answers = <Completer<bool>>[];

  Future<bool> _ask() {
    final answer = Completer<bool>();
    answers.add(answer);
    return answer.future;
  }

  @override
  Future<String?> encrypt04(String msg, String destPubKey,
          {String? id}) async =>
      await _ask() ? super.encrypt04(msg, destPubKey) : null;

  @override
  Future<void> sign(Event event) async {
    if (await _ask()) {
      await super.sign(event);
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final server = Keychain.generate();
  late NotificationHelper helper;
  late List<Event> sent;
  late NostrCore core;
  late _Notifications notifications;
  late bool isOnline;

  Bip340EventSigner account() {
    final keys = Keychain.generate();
    return Bip340EventSigner(keys.private, keys.public);
  }

  void logIn(EventSigner signer) {
    currentSigner = signer;
    nostrRepository.currentAppCustomization =
        AppCustomization(pubkey: signer.getPublicKey());
  }

  Future<Map<String, dynamic>> read(Event event) async =>
      jsonDecode((await Bip340EventSigner(server.private, server.public)
          .decrypt04(event.content, event.pubkey))!) as Map<String, dynamic>;

  Future<List<Map<String, dynamic>>> messages() async =>
      [for (final event in sent) await read(event)];

  Future<void> settle([int milliseconds = 30]) =>
      Future<void>.delayed(Duration(milliseconds: milliseconds));

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    localDatabaseRepository = LocalDatabaseRepository();
    core = nc = _NoNetwork();
    nostrRepository = NostrDataRepository();
    notificationsCubit = notifications = _Notifications();
    communitiesRepository = _Communities();
    pointsManagementCubit = _Points();
    subscriptionCubit = _Subscription();
    creatorSubscriptionsCubit = _Creators();
    contactListCubit = _Contacts();
    dmsCubit = _Dms();
    appSettingsManagerCubit = _AppSettings();
    relayInfoCubit = _RelayInfo();
    sent = [];
    isOnline = true;
    helper = NotificationHelper.sharedInstance
      ..serverPubkey = server.public
      ..deviceId = ''
      ..unSendNotification = null
      ..sendRegistration = (event) async {
        sent.add(event);
        return isOnline;
      };
    logIn(account());
  });

  tearDown(() async {
    helper.timer?.cancel();
    helper.sendRegistration = null;
    currentSigner = null;
    await core.dispose();
  });

  Future<void> register() async {
    await helper.setNotification(_token, [1]);
    sent.clear();
  }

  test('logging out removes only this phone', () async {
    await register();
    expect(await helper.logout(), isTrue);
    expect(await messages(), [
      {'online': 0, 'removeDevice': _token},
    ]);
    expect(helper.deviceId, isEmpty);
  });

  test('without a token nothing is sent', () async {
    expect(await helper.logout(), isFalse);
    expect(sent, isEmpty);
  });

  test('a second logout sends nothing', () async {
    await register();
    await helper.logout();
    await helper.logout();
    expect(sent, hasLength(1));
  });

  test('a view only account sends nothing', () async {
    await register();
    currentSigner = Bip340EventSigner(null, Keychain.generate().public);
    expect(await helper.logout(), isFalse);
    expect(sent, isEmpty);
  });

  group('push in settings', () {
    Future<void> toggle({bool other = false}) async {
      final cubit = CustomizeNotificationsCubit();
      other ? cubit.setFollowings() : cubit.setPushNotification();
      await cubit.close();
    }

    test('off removes only this phone, and on registers it again', () async {
      await register();
      await toggle();
      expect(await messages(), [
        {'online': 0, 'removeDevice': _token},
      ]);

      sent.clear();
      await toggle();
      final registration = (await messages()).single;
      expect(registration['deviceId'], _token);
      expect(registration['online'], 1);
      expect(registration.containsKey('removeDevice'), isFalse);
    });

    test('another choice while push is off sends nothing', () async {
      nostrRepository.currentAppCustomization!.enablePushNotification = false;
      await toggle(other: true);
      expect(sent, isEmpty);
    });
  });

  test('a registration has the topics and time zone, and no removal', () async {
    nostrRepository.currentAppCustomization!.notifNews = true;
    await helper.setNotification(_token, [1, 1059]);
    final registration = (await messages()).single;
    expect(registration['topics'], ['news']);
    expect(registration['tzOffset'], DateTime.now().timeZoneOffset.inMinutes);
    expect(registration['deviceId'], _token);
    expect(registration['kinds'], [1, 1059]);
    expect(registration.containsKey('removeDevice'), isFalse);
  });

  test('switching accounts signs the removal as the old one', () async {
    final a = currentSigner!;
    await register();
    await nostrRepository.clearData();
    logIn(account());
    await helper.setNotification(_token, [1]);
    expect(sent.map((e) => e.pubkey),
        [a.getPublicKey(), currentSigner!.getPublicKey()]);
    expect((await messages()).map((m) => m['removeDevice'] ?? m['deviceId']),
        [_token, _token]);
  });

  test('logging in again to the same account registers again', () async {
    final a = currentSigner!;
    await register();
    await nostrRepository.clearData();
    sent.clear();
    logIn(a);
    await helper.setNotification(_token, [1]);
    expect((await messages()).single['deviceId'], _token);
  });

  group('offline', () {
    test('the removal is kept for when the relays are back', () async {
      await register();
      isOnline = false;
      expect(await helper.logout(), isFalse);
      expect(await read(helper.unSendNotification!),
          {'online': 0, 'removeDevice': _token});
    });

    test('a kept removal is dropped when this phone registers', () async {
      await register();
      isOnline = false;
      await helper.logout();
      isOnline = true;
      await helper.setNotification(_token, [1]);
      expect(helper.unSendNotification, isNull);
    });

    test('a kept removal waits until the next account registers', () async {
      final a = currentSigner!.getPublicKey();
      await register();
      isOnline = false;
      await helper.logout();

      final keys = Keychain.generate();
      final b = _Signer(keys.private, keys.public);
      logIn(b);
      final registering = helper.setNotification(_token, [1]);
      await settle();
      expect(helper.unSendNotification!.pubkey, a);

      b.answers.last.complete(true);
      await settle();
      b.answers.last.complete(true);
      await registering;
      expect(helper.unSendNotification!.pubkey, b.publicKey);
    });
  });

  test('push stops on the phone before the signer is asked', () async {
    final registration = PushCore.sharedInstance.registration..onFailed();
    addTearDown(registration.stop);
    bool? isStillOn;
    helper
      ..deviceId = _token
      ..encodeContent = (_, __) async {
        isStillOn = registration.isFailing.value;
        return null;
      };
    addTearDown(() => helper.encodeContent = null);
    await nostrRepository.clearData();
    expect(isStillOn, isFalse);
  });

  group('a remote signer', () {
    late _Signer signer;

    setUp(() async {
      final keys = Keychain.generate();
      signer = _Signer(keys.private, keys.public);
      logIn(signer);
      helper
        ..logoutLimit = const Duration(milliseconds: 200)
        ..deviceId = _token;
      addTearDown(
          () => helper.logoutLimit = NotificationHelper.defaultLogoutLimit);
    });

    test('signs before the account is gone', () async {
      var isGone = false;
      final leaving = nostrRepository.clearData().then((_) {
        isGone = true;
        currentSigner = null;
      });
      await settle();
      expect(isGone, isFalse);
      signer.answers.last.complete(true);
      await settle();
      signer.answers.last.complete(true);
      await leaving;
      expect(sent.single.pubkey, signer.publicKey);
      expect(await messages(), [
        {'online': 0, 'removeDevice': _token},
      ]);
    });

    test('that refuses does not stop the logout', () async {
      final leaving = nostrRepository.clearData();
      await settle();
      signer.answers.last.complete(false);
      await leaving;
      expect(sent, isEmpty);
    });

    test('that never answers does not stop the logout', () async {
      await nostrRepository.clearData().timeout(const Duration(seconds: 3));
      expect(sent, isEmpty);
    });

    test('that answers late still removes this phone', () async {
      await nostrRepository.clearData();
      logIn(account());
      signer.answers.last.complete(true);
      await settle();
      signer.answers.last.complete(true);
      await settle();
      expect(sent.single.pubkey, signer.publicKey);
      expect((await messages()).single['removeDevice'], _token);
    });

    test('that answers after a second logout still removes this phone',
        () async {
      final leaving = helper.logout();
      await helper.logout();
      signer.answers.last.complete(true);
      await settle();
      signer.answers.last.complete(true);
      await leaving;
      expect((await messages()).single['removeDevice'], _token);
    });

    test('that answers after another account registered is not kept', () async {
      await nostrRepository.clearData();
      logIn(account());
      isOnline = false;
      await helper.setNotification(_token, [1]);
      final kept = helper.unSendNotification;
      signer.answers.last.complete(true);
      await settle();
      signer.answers.last.complete(true);
      await settle();
      expect(sent.last.pubkey, signer.publicKey);
      expect(helper.unSendNotification, same(kept));
    });

    test('that answers after a new login removes nothing', () async {
      await nostrRepository.clearData();
      signer.answers.last.complete(true);
      await settle();
      logIn(Bip340EventSigner(signer.privateKey, signer.publicKey));
      await helper.setNotification(_token, [1]);
      signer.answers.last.complete(true);
      await settle();
      expect((await messages()).single['deviceId'], _token);
    });

    test('that answers a heartbeat after the logout is ignored', () async {
      final beat = helper.heartBeat();
      await settle();
      final asked = signer.answers.single;
      await helper.logout();
      asked.complete(true);
      await settle();
      signer.answers.last.complete(true);
      await beat;
      expect(sent, isEmpty);
    });
  });

  group('while the account is leaving', () {
    test('a token or a return to the app does not register it again', () async {
      await register();
      notifications.onClear = () async {
        await helper.setNotification(_token, [1]);
        await helper.setOffline();
      };
      await nostrRepository.clearData();
      expect(await messages(), [
        {'online': 0, 'removeDevice': _token},
      ]);
      expect(helper.isLeaving, isFalse);
    });

    test('the phone is not set up again', () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const push =
          MethodChannel('org.unifiedpush.flutter.connector.PLUGIN_CHANNEL');
      const grouped = MethodChannel('grouped_notifications');
      final calls = <String>[];
      UnifiedPushAndroid.registerWith();
      messenger
        ..setMockMethodCallHandler(push, (call) async {
          calls.add(call.method);
          return true;
        })
        ..setMockMethodCallHandler(grouped, (_) async => null);
      final core = PushCore.forTest(isAndroid: true);
      addTearDown(() {
        core.registration.stop();
        messenger
          ..setMockMethodCallHandler(push, null)
          ..setMockMethodCallHandler(grouped, null);
      });
      notifications.onClear = core.setup;
      await nostrRepository.clearData();
      expect(calls, isEmpty);
      await core.setup();
      expect(calls, contains('registerApp'));
    });

    test('one logout that ends does not end another', () async {
      final first = Completer<void>();
      final leaving = helper.whileLeaving(() => first.future);
      await helper.whileLeaving(() async {});
      expect(helper.isLeaving, isTrue);
      first.complete();
      await leaving;
      expect(helper.isLeaving, isFalse);
    });

    test('a failed clean up does not block the next login', () async {
      notifications.onClear = () async => throw StateError('disk');
      await expectLater(nostrRepository.clearData(), throwsStateError);
      expect(helper.isLeaving, isFalse);
    });
  });
}
