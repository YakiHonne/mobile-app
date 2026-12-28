import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../utils/utils.dart';

class PushRegistration {
  PushRegistration({required this.retry});

  static const _tokenLimit = Duration(seconds: 30);
  static const _firstRetryDelay = Duration(minutes: 1);
  static const _maxRetryDelay = Duration(minutes: 30);

  final VoidCallback retry;
  final ValueNotifier<bool> _isFailing = ValueNotifier(false);

  Timer? _timer;
  Duration _retryDelay = _firstRetryDelay;

  ValueListenable<bool> get isFailing => _isFailing;

  void start() {
    _timer?.cancel();
    _timer = Timer(_tokenLimit, onFailed);
  }

  void onToken() {
    stop();
  }

  void onFailed() {
    lg.w('Push registration failed, next try in $_retryDelay');
    _isFailing.value = true;
    _timer?.cancel();
    _timer = Timer(_retryDelay, retry);
    final next = _retryDelay * 2;
    _retryDelay = next > _maxRetryDelay ? _maxRetryDelay : next;
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    _retryDelay = _firstRetryDelay;
    _isFailing.value = false;
  }
}
