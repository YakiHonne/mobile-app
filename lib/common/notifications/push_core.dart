import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:unifiedpush/unifiedpush.dart';

import '../../models/app_models/diverse_functions.dart';
import '../../utils/utils.dart';
import 'grouped_notifications.dart';
import 'local_notification_manager.dart';
import 'notification_helper.dart';
import 'notification_tap.dart';
import 'push_registration.dart';
import 'up_functions.dart';

/// Handles communication between the native platform and Flutter
/// for push notifications (APNs / UnifiedPush).
class PushCore {
  PushCore._internal()
      : _isAndroid = Platform.isAndroid,
        _isIOS = Platform.isIOS;

  @visibleForTesting
  PushCore.forTest({bool isAndroid = false, bool isIOS = false})
      : _isAndroid = isAndroid,
        _isIOS = isIOS;

  static final PushCore sharedInstance = PushCore._internal();

  static const MethodChannel _channel = MethodChannel('apn_notifications');
  final bool _isAndroid;
  final bool _isIOS;
  Future<void>? _setupInFlight;
  bool _isSetup = false;
  int _generation = 0;

  late final PushRegistration registration = PushRegistration(
    retry: () => unawaited(notificationsCubit.refreshPushConfiguration()),
  );

  /// Initializes push handling depending on the platform.
  Future<void> setup() async {
    if (NotificationHelper.sharedInstance.isLeaving ||
        (_isSetup && !registration.isFailing.value)) {
      return;
    }

    final inFlight = _setupInFlight;
    if (inFlight != null) {
      try {
        await inFlight;
      } catch (e) {
        lg.e('Error initializing push notifications: $e');
      }
      return;
    }

    final generation = _generation;
    final task = _setupPlatform();
    _setupInFlight = task;
    try {
      await task;
      if (generation == _generation) {
        _isSetup = true;
      }
    } catch (e) {
      lg.e('Error initializing push notifications: $e');
    } finally {
      if (identical(_setupInFlight, task)) {
        _setupInFlight = null;
      }
    }
  }

  Future<void> skipIfUnused() async {
    final isUsed = canSign() &&
        (nostrRepository.currentAppCustomization?.enablePushNotification ??
            false);
    if ((_isAndroid || _isIOS) && !isUsed) {
      if (_isAndroid) {
        await GroupedNotifications.setListening(false);
      }
      if (currentSigner != null ||
          await localDatabaseRepository.getKeysMap() == '{}') {
        await _unregister();
      }
    }
  }

  Future<void> _setupPlatform() async {
    if (_isIOS) {
      await _setupIOS();
    } else if (_isAndroid) {
      await _setupAndroid();
    }
  }

  Future<void> _unregister() async {
    try {
      if (_isIOS) {
        await _channel.invokeMethod('stopNotifications');
      } else {
        await UPFunctions.unregister();
      }
    } catch (e) {
      lg.e('Error unregistering push notifications: $e');
    }
  }

  /// Stops push endpoint registration when the user disables push.
  Future<void> disable() async {
    _generation++;
    final wasSetup = _isSetup;
    _isSetup = false;
    final runningSetup = _setupInFlight;
    if (runningSetup != null) {
      try {
        await runningSetup;
      } catch (_) {
        // Continue with platform unregistration after a failed setup attempt.
      }
    }
    registration.stop();

    if (_isAndroid && !wasSetup && runningSetup == null) {
      await GroupedNotifications.setListening(false);
    }
    if (_isAndroid || _isIOS) {
      await _unregister();
    }
  }

  /// Initializes APNs on iOS and listens for events from native side.
  Future<void> _setupIOS() async {
    _channel.setMethodCallHandler(_handleNativeCall);

    try {
      await _channel.invokeMethod('requestNotificationPermission');
    } catch (e) {
      lg.e('Error requesting APN permission: $e');
    }
  }

  /// Initializes UnifiedPush (FOSS FCM) on Android.
  Future<void> _setupAndroid() async {
    registration.start();
    await UnifiedPush.initialize(
      onNewEndpoint: LocalNotificationManager.instance.onNewEndpoint,
      onMessage: LocalNotificationManager.instance.onMessage,
      onRegistrationFailed: (_) => registration.onFailed(),
      onUnregistered: UPFunctions.onUnregistered,
    );
    await GroupedNotifications.setListening(true);

    await UPFunctions.initRegisterApp();
  }

  /// Handles calls coming from the native platform (iOS side).
  static Future<dynamic> _handleNativeCall(MethodCall call) async {
    try {
      switch (call.method) {
        case 'onAPNToken':
          final rawToken = call.arguments as String? ?? '';
          final cleanedToken = rawToken.replaceAll(RegExp(r'\s+'), '');
          notificationsCubit.setPushNotifications(cleanedToken);
        case 'onNotificationTapped':
          LocalNotificationManager.instance.handleNotificationTap(
            NotificationTap.fromPayload(_parseArgs(call.arguments)),
          );

        default:
          lg.w('Unknown method call from native: ${call.method}');
      }
    } catch (e, st) {
      lg.e('Error in _handleNativeCall: $e\n$st');
    }
  }

  /// Safely parse notification payloads from native side
  static Map<String, dynamic> _parseArgs(dynamic args) {
    if (args == null) {
      return {};
    }
    if (args is String) {
      try {
        return jsonDecode(args) as Map<String, dynamic>;
      } catch (_) {
        return {'message': args};
      }
    }
    if (args is Map) {
      return args.map((k, v) => MapEntry(k.toString(), v));
    }
    return {};
  }
}
