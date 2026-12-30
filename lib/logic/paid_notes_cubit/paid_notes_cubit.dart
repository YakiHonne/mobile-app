import 'dart:async';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';

import '../../models/paid_note.dart';
import '../../repositories/api_session.dart';
import '../../repositories/http_functions_repository.dart';
import '../../utils/utils.dart';

class PaidNotesCubit extends Cubit<Set<PaidClaim>> {
  PaidNotesCubit({this.now = DateTime.now}) : super(const {});

  static const maxPages = 5;
  static const _batchSize = 100;
  static const _maxRemembered = 2000;
  static const _maxPending = 500;
  static const _gatherTime = Duration(milliseconds: 300);
  static const _callGap = Duration(seconds: 2);
  static const _unpaidFor = Duration(hours: 1);
  static const _firstPause = Duration(minutes: 1);
  static const _longestPause = Duration(minutes: 10);
  static final _hex = RegExp(r'^[0-9a-f]{64}$');

  final DateTime Function() now;

  final _pending = <PaidClaim>{};
  final _unpaidUntil = <PaidClaim, DateTime>{};
  Timer? _timer;
  Future<void>? _running;
  DateTime? _pausedUntil;
  DateTime? _lastCallAt;
  bool _isLimited = false;
  int _failures = 0;

  void load() {
    emit({
      for (final saved in localDatabaseRepository.getConfirmedPaidNotes())
        if (_claimOf(saved.split(':')) case final claim?) claim,
      ...state,
    });
  }

  bool isPaid(PaidClaim? claim) => claim != null && state.contains(claim);

  void watch(PaidClaim claim) {
    if (_needsAnswer(claim) && !isClosed) {
      _pending.add(claim);
      _schedule();
    }
  }

  Future<bool> check(
    Iterable<PaidClaim> claims, {
    bool retryNow = false,
  }) async {
    if (retryNow && !_isLimited) {
      _pausedUntil = null;
    }
    var missing = claims.where(_needsAnswer).toSet();
    while (missing.isNotEmpty && !_isPaused && !isClosed) {
      _pending.addAll(missing);
      await (_running ??= _askPending().whenComplete(() => _running = null));
      missing = missing.where(_needsAnswer).toSet();
    }
    return missing.isEmpty;
  }

  Future<({List<Event> events, bool isAnswered})> confirmed(
    List<Event> events, {
    bool retryNow = false,
  }) async {
    final isAnswered = await check(
      events.map(paidClaimOf).nonNulls,
      retryNow: retryNow,
    );
    return (
      events: events.where((event) => isPaid(paidClaimOf(event))).toList(),
      isAnswered: isAnswered,
    );
  }

  Future<({List<Event> events, int? until})> confirmedPage({
    required Future<List<Event>> Function(int? until) fetch,
    required int? until,
    bool retryNow = false,
  }) async {
    var next = until;
    for (var page = 0; page < maxPages; page++) {
      final found = await fetch(next);
      if (found.isEmpty) {
        break;
      }
      final result = await confirmed(found, retryNow: retryNow);
      if (result.isAnswered) {
        next = found.map((event) => event.createdAt).reduce(min) - 1;
      }
      if (result.events.isNotEmpty || !result.isAnswered) {
        return (events: result.events, until: next);
      }
    }
    return (events: <Event>[], until: next);
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }

  bool get _isPaused => _pausedUntil?.isAfter(now()) ?? false;

  bool _needsAnswer(PaidClaim claim) =>
      !state.contains(claim) &&
      !(_unpaidUntil[claim]?.isAfter(now()) ?? false) &&
      _hex.hasMatch(claim.id) &&
      _hex.hasMatch(claim.pubkey);

  void _schedule() {
    if (_timer?.isActive ?? false) {
      return;
    }
    final readyAt = [
      now().add(_gatherTime),
      if (_pausedUntil != null) _pausedUntil!,
      if (_lastCallAt != null) _lastCallAt!.add(_callGap),
    ].reduce((a, b) => a.isAfter(b) ? a : b);
    _timer = Timer(readyAt.difference(now()), () {
      _timer = null;
      if (_isPaused) {
        _schedule();
      } else {
        unawaited(check(_pending.toList()));
      }
    });
  }

  Future<void> _askPending() async {
    while (_pending.isNotEmpty && !_isPaused && !isClosed) {
      final ids = <String>{};
      final batch = _pending
          .where((claim) => ids.add(claim.id))
          .take(_batchSize)
          .toList();
      _lastCallAt = now();
      try {
        final paid = await HttpFunctionsRepository.checkPaidNotes(batch);
        _failures = 0;
        _isLimited = false;
        _pausedUntil = null;
        _pending.removeAll(batch);
        _remember(batch, paid);
      } catch (e) {
        _pause(e);
      }
    }
  }

  void _pause(Object error) {
    final response = error is DioException ? error.response : null;
    _isLimited = response?.statusCode == 429;
    final Duration wait;
    if (_isLimited) {
      wait = ApiSession.waitOf(response!);
    } else {
      final longer = _firstPause * pow(2, min(_failures, 4)).toInt();
      wait = longer > _longestPause ? _longestPause : longer;
      _failures++;
    }
    lg.i('[paid notes] not checked: ${error.runtimeType}');
    _pausedUntil = now().add(wait);
    while (_pending.length > _maxPending) {
      _pending.remove(_pending.first);
    }
    if (!isClosed) {
      _timer?.cancel();
      _timer = null;
      _schedule();
    }
  }

  void _remember(List<PaidClaim> batch, Set<String> paid) {
    _unpaidUntil.removeWhere((_, until) => !until.isAfter(now()));
    final confirmed = <PaidClaim>[];
    for (final claim in batch) {
      if (paid.contains(claim.id)) {
        confirmed.add(claim);
      } else {
        _unpaidUntil[claim] = now().add(_unpaidFor);
      }
    }
    if (confirmed.isEmpty || isClosed) {
      return;
    }
    final all = [...state, ...confirmed];
    emit(all.skip(max(0, all.length - _maxRemembered)).toSet());
    unawaited(
      localDatabaseRepository.setConfirmedPaidNotes([
        for (final claim in state) '${claim.id}:${claim.pubkey}',
      ]),
    );
  }

  static PaidClaim? _claimOf(List<String> parts) =>
      parts.length == 2 && parts.every(_hex.hasMatch)
          ? (id: parts[0], pubkey: parts[1])
          : null;
}
