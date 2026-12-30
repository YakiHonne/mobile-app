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

  static const _logoutSendTicks = 4;
  int _turn = 0;
  int _leaving = 0;
  String? _removedPubkey;

  bool get isLeaving => _leaving > 0;

  @visibleForTesting
  static const defaultLogoutLimit = Duration(seconds: 10);

  @visibleForTesting
  Duration logoutLimit = defaultLogoutLimit;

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
      (Timer t) => unawaited(heartBeat()),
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
    final signer = currentSigner;

    try {
      final enContent = await signer!.encrypt04(content, receiver);
      final tags = Nip4.toTags(receiver, '', null);

      if (enContent == null) {
        return null;
      }

      if (signer is AmberEventSigner) {
        forwardedToAmber = true;
      }

      final event = await Event.genEvent(
        kind: EventKind.PUSH_CONFIG,
        tags: tags,
        content: enContent,
        signer: signer,
      );

      if (signer is AmberEventSigner) {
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

  Future<void> heartBeat() async {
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
    final turn = _turn;
    try {
      final map = {'online': 1};
      final event = await _encode(serverPubkey, jsonEncode(map));
      if (event != null && turn == _turn && isPushNotificationEnabled()) {
        await (sendRegistration ?? _send)(event);
      }
    } finally {
      _heartBeatInFlight = false;
    }
  }

  Future<void> setOffline() async {
    _stopHeartBeat();
    if (isLeaving || !isPushNotificationEnabled()) {
      return;
    }

    if (!forwardedToAmber) {
      final map = {'online': 0};
      final event = await _encode(
        serverPubkey,
        jsonEncode(map),
      );

      if (event != null) {
        final isSuccessful = await (sendRegistration ?? _send)(event);

        lg.i(isSuccessful
            ? 'Notification event sent successfully'
            : 'Failed to send notification event');
      }
    }
  }

  Future<void> whileLeaving(Future<void> Function() leave) async {
    _leaving++;
    try {
      await leave();
    } finally {
      _leaving--;
    }
  }

  void _dropUnsentOf(String? pubkey) {
    if (unSendNotification?.pubkey == pubkey) {
      unSendNotification = null;
    }
  }

  Future<bool> logout() async {
    _stopHeartBeat();
    final token = deviceId;
    deviceId = '';
    configuredPubkey = null;
    _wanted = null;
    _lastRegistered = null;

    if (token.isEmpty) {
      return false;
    }

    final turn = ++_turn;
    _removedPubkey = currentSigner?.getPublicKey();
    _dropUnsentOf(_removedPubkey);

    if (!canSign()) {
      return false;
    }

    final removal = (encodeContent ?? _encode)(
      serverPubkey,
      jsonEncode({'online': 0, 'removeDevice': token}),
    ).then((event) => _sendRemoval(event, turn));

    return removal.timeout(
      logoutLimit,
      onTimeout: () {
        if (turn == _turn) {
          forwardedToAmber = false;
        }
        return false;
      },
    );
  }

  Future<bool> _sendRemoval(Event? event, int turn) async {
    if (event == null || turn != _turn) {
      return false;
    }

    if (configuredPubkey == null) {
      unSendNotification = event;
    }
    final isSuccessful = await (sendRegistration?.call(event) ??
        _send(event, timeout: _logoutSendTicks));
    if (isSuccessful && identical(unSendNotification, event)) {
      unSendNotification = null;
    }
    return isSuccessful;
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
    if (isLeaving || !isPushNotificationEnabled() || serverPubkey.isEmpty) {
      return;
    }

    this.deviceId = deviceId;
    configuredPubkey = currentSigner?.getPublicKey();
    if (configuredPubkey == _removedPubkey) {
      _turn++;
    }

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
    _dropUnsentOf(configuredPubkey);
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

  static Future<bool> _send(Event event, {int? timeout}) =>
      NostrFunctionsRepository.sendEvent(
        event: event,
        setProgress: false,
        timeout: timeout,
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
