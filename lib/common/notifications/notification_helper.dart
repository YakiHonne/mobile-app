import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/nostr_core.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../logic/spam_filter/nspam_safety_service.dart';
import '../../models/app_models/app_customization.dart';
import '../../models/app_models/diverse_functions.dart';
import '../../repositories/nostr_functions_repository.dart';
import '../../utils/utils.dart';
import 'notification_topics.dart';

class NotificationHelper {
  factory NotificationHelper() => sharedInstance;

  NotificationHelper._internal();

  @visibleForTesting
  NotificationHelper.forTest({this.encodeContent, this.sendRegistration});

  static final NotificationHelper sharedInstance =
      NotificationHelper._internal();

  String serverPubkey =
      'e3593b53fe645f71d23fa666659cdff22aeb9ebff301cea686f23dfed6924738';

  // String serverPubkey =
  //     'a4f46cb124eaa5eef7a9cbed0707b8a80868ac7d1e2163869a46048b3438f656';

  Timer? timer;
  List<String> toRelays = DEFAULT_BOOTSTRAP_RELAYS;

  Event? unSendNotification;
  bool forwardedToAmber = false;
  bool _connectListenerRegistered = false;
  bool _heartBeatInFlight = false;
  String deviceId = '';
  String? configuredPubkey;

  static const _retryDelay = Duration(minutes: 3);
  static const _signerWait = Duration(milliseconds: 500);
  static const _signerWaits = 60;

  _Registration? _wanted;
  _Registration? _lastRegistered;
  DateTime? _failedAt;
  Future<void>? _registering;

  @visibleForTesting
  Future<Event?> Function(String receiver, String content)? encodeContent;

  @visibleForTesting
  Future<bool> Function(Event event)? sendRegistration;

  Future<void> init() async {
    startHeartBeat();
    if (!_connectListenerRegistered) {
      _connectListenerRegistered = true;
      nc.addConnectStatusListener(
        (relay, status) async {
          if (status == 1 && toRelays.contains(relay)) {
            final pendingEvent = unSendNotification;
            if (pendingEvent != null) {
              final res = await NostrFunctionsRepository.sendEvent(
                event: pendingEvent,
                setProgress: false,
                relyOnUnsentEvents: false,
              );

              if (res && identical(unSendNotification, pendingEvent)) {
                unSendNotification = null;
              }
            }
          }
        },
      );
    }
  }

  void startHeartBeat() {
    if (timer?.isActive ?? false) {
      return;
    }

    if (!isPushNotificationEnabled() || !canSign()) {
      return;
    }

    timer = Timer.periodic(
      const Duration(minutes: 3),
      (Timer t) => unawaited(_heartBeat()),
    );
  }

  void _stopHeartBeat() {
    if (timer != null && timer!.isActive) {
      timer!.cancel();
    }
    timer = null;
  }

  bool isPushNotificationEnabled() {
    final pn =
        nostrRepository.currentAppCustomization?.enablePushNotification ??
            false;

    return pn;
  }

  Future<Event?> _encode(
    String receiver,
    String content,
  ) async {
    try {
      final enContent = await currentSigner!.encrypt04(content, receiver);
      final tags = Nip4.toTags(receiver, '', null);

      if (enContent == null) {
        return null;
      }

      if (currentSigner is AmberEventSigner) {
        forwardedToAmber = true;
      }

      final event = await Event.genEvent(
        kind: EventKind.PUSH_CONFIG,
        tags: tags,
        content: enContent,
        signer: currentSigner,
      );

      if (currentSigner is AmberEventSigner) {
        await Future.delayed(const Duration(seconds: 1));
      }

      return event;
    } catch (e) {
      lg.i(e);
      return null;
    } finally {
      forwardedToAmber = false;
    }
  }

  Future<void> _heartBeat() async {
    if (!isPushNotificationEnabled()) {
      _stopHeartBeat();
      return;
    }
    if (_heartBeatInFlight || !canSign()) {
      return;
    }
    if (_wanted != null) {
      await (_registering ??=
          _registerWanted().whenComplete(() => _registering = null));
      return;
    }

    _heartBeatInFlight = true;
    try {
      final map = {'online': 1};
      final event = await _encode(serverPubkey, jsonEncode(map));
      if (event != null && isPushNotificationEnabled()) {
        await NostrFunctionsRepository.sendEvent(
          event: event,
          setProgress: false,
          relyOnUnsentEvents: false,
        );
      }
    } finally {
      _heartBeatInFlight = false;
    }
  }

  Future<void> setOffline() async {
    _stopHeartBeat();
    if (!isPushNotificationEnabled()) {
      return;
    }

    if (!forwardedToAmber) {
      final map = {'online': 0};
      final event = await _encode(
        serverPubkey,
        jsonEncode(map),
      );

      if (event != null) {
        final isSuccessful = await NostrFunctionsRepository.sendEvent(
          event: event,
          setProgress: false,
          relyOnUnsentEvents: false,
        );

        lg.i(isSuccessful
            ? 'Notification event sent successfully'
            : 'Failed to send notification event');
      }
    }
  }

  Future<bool> logout() async {
    _stopHeartBeat();
    deviceId = '';
    configuredPubkey = null;
    _wanted = null;
    _lastRegistered = null;

    if (canSign()) {
      final map = {'online': 0, 'deviceId': ''};
      unSendNotification = null;
      final event = await _encode(serverPubkey, jsonEncode(map));

      if (event != null) {
        unSendNotification = event;
        final isSuccessful = await NostrFunctionsRepository.sendEvent(
          event: event,
          setProgress: false,
          timeout: 4,
          relyOnUnsentEvents: false,
        );
        if (isSuccessful && identical(unSendNotification, event)) {
          unSendNotification = null;
        }
        return isSuccessful;
      }
    }

    return false;
  }

  @visibleForTesting
  static Map<String, dynamic> topicChoices(AppCustomization? customization) => {
        'topics': NotificationTopics.of(customization),
        'tzOffset': DateTime.now().timeZoneOffset.inMinutes,
      };

  Future<void> setNotification(
    String deviceId,
    List<int> kinds,
  ) async {
    if (!isPushNotificationEnabled() || serverPubkey.isEmpty) {
      return;
    }

    this.deviceId = deviceId;
    configuredPubkey = currentSigner?.getPublicKey();

    final registration = _Registration(
      pubkey: configuredPubkey ?? '',
      content: jsonEncode({
        'online': deviceId.isEmpty ? 0 : 1,
        'kinds': kinds,
        'deviceId': deviceId,
        if (Platform.isAndroid || Platform.isIOS)
          'deviceOs': Platform.isAndroid ? 'android' : 'ios',
        'enableMaxMentions':
            nostrRepository.currentAppCustomization?.notifMaxMentions ?? true,
        'spamFilter': NSpamSafetyService.instance.isEnabled,
        ...topicChoices(nostrRepository.currentAppCustomization),
      }),
    );

    if (_isRepeated(registration)) {
      return;
    }

    _wanted = registration;
    unSendNotification = null;
    await init();
    await (_registering ??=
        _registerWanted().whenComplete(() => _registering = null));
  }

  bool _isRepeated(_Registration registration) {
    if (registration == _wanted) {
      final failedAt = _failedAt;
      return failedAt == null ||
          DateTime.now().difference(failedAt) < _retryDelay;
    }

    return _wanted == null &&
        forwardedToAmber &&
        registration == _lastRegistered;
  }

  Future<void> _registerWanted() async {
    while (_wanted != null) {
      final wanted = _wanted!;

      if (!isPushNotificationEnabled() ||
          currentSigner?.getPublicKey() != wanted.pubkey) {
        _wanted = null;
        return;
      }

      _failedAt = null;

      for (var i = 0; i < _signerWaits && forwardedToAmber; i++) {
        await Future<void>.delayed(_signerWait);
      }

      final event = forwardedToAmber
          ? null
          : await (encodeContent ?? _encode)(serverPubkey, wanted.content);

      if (_wanted != wanted) {
        continue;
      }

      if (event == null) {
        _failedAt = DateTime.now();
        return;
      }

      if (!isPushNotificationEnabled()) {
        _wanted = null;
        return;
      }

      _wanted = null;
      _lastRegistered = wanted;
      unSendNotification = event;

      final isSuccessful = await (sendRegistration ?? _send)(event);
      if (isSuccessful && identical(unSendNotification, event)) {
        unSendNotification = null;
      }

      lg.i(isSuccessful
          ? 'Notification event sent successfully'
          : 'Failed to send notification event');
    }
  }

  static Future<bool> _send(Event event) => NostrFunctionsRepository.sendEvent(
        event: event,
        setProgress: false,
        relyOnUnsentEvents: false,
      );
}

class _Registration extends Equatable {
  const _Registration({required this.pubkey, required this.content});

  final String pubkey;
  final String content;

  @override
  List<Object> get props => [pubkey, content];
}
