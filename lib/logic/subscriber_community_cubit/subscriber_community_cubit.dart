import 'dart:async';
import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nostr_core_enhanced/models/models.dart';

import '../../models/app_models/diverse_functions.dart';
import '../../models/community_models.dart';
import '../../models/creator_plans.dart';
import '../../models/creator_subscription_models.dart';
import '../../repositories/communities_repository.dart';
import '../../repositories/subscriber_communities_api.dart';
import '../../repositories/subscriber_communities_repository.dart';
import '../../utils/utils.dart';
import '../community_room_cubit/community_room_cubit.dart';

part 'subscriber_community_state.dart';

class SubscriberCommunityCubit extends Cubit<SubscriberCommunityState> {
  SubscriberCommunityCubit({
    required CommunityRoomCubit room,
    SubscriberCommunitiesRepository? repository,
    this.paymentCheckDelay = const Duration(seconds: 3),
    this.listDelay = const Duration(seconds: 1),
  })  : _room = room,
        _repository = repository ?? subscriberCommunities,
        super(const SubscriberCommunityState()) {
    _account = _me;
    _rooms = _room.stream.listen(_onRoom);
    _signer = nostrRepository.currentSignerStream.listen((_) => _onAccount());
    _onRoom(_room.state);
  }

  static const int _paymentChecks = 10;
  static const int _listChecks = 3;

  final CommunityRoomCubit _room;
  final SubscriberCommunitiesRepository _repository;
  final Duration paymentCheckDelay;
  final Duration listDelay;

  late final StreamSubscription<CommunityRoomState> _rooms;
  late final StreamSubscription<Object?> _signer;

  String? _account;
  int _generation = 0;
  bool _hasLookedUp = false;
  bool _paymentStarted = false;
  List<String> _admins = const [];
  CommunityMembership _membership = CommunityMembership.unknown;
  List<SubscriberSubscription> _subscriptions = const [];

  GroupId get _groupId => _room.groupId;

  CommunitiesRepository get _communities => _repository.communities;

  SubscriberCommunitiesApi get _api => _repository.api;

  String? get _me => currentSigner?.getPublicKey();

  bool _isStale(int generation) => isClosed || generation != _generation;

  void _onAccount() {
    if (isClosed || _me == _account) {
      return;
    }
    _account = _me;
    _generation++;
    _hasLookedUp = false;
    _paymentStarted = false;
    _admins = const [];
    _membership = CommunityMembership.unknown;
    _subscriptions = const [];
    emit(const SubscriberCommunityState());
  }

  void _onRoom(CommunityRoomState room) {
    final isLoaded = room.status == CommunityRoomStatus.locked ||
        room.status == CommunityRoomStatus.ready;
    final info = room.info;
    if (isClosed || !isLoaded || info == null) {
      return;
    }
    if (!info.isPrivate) {
      if (state.stage != SubscriberStage.notForSubscribers) {
        _generation++;
        _hasLookedUp = false;
        emit(
          const SubscriberCommunityState(
            stage: SubscriberStage.notForSubscribers,
          ),
        );
      }
      return;
    }

    _leaveWaitingList(room);
    final admins = room.admins?.pubkeys ?? const <String>[];
    if (!_hasLookedUp || !_isSameList(admins, _admins)) {
      _hasLookedUp = true;
      _admins = admins;
      _membership = room.membership;
      unawaited(_lookUp());
    } else if (room.membership != _membership) {
      _membership = room.membership;
      _settle();
    }
  }

  static bool _isSameList(List<String> a, List<String> b) =>
      a.length == b.length && a.toSet().containsAll(b);

  void _leaveWaitingList(CommunityRoomState room) {
    if (room.isListed(_me) &&
        _communities.settings.waitingCreatorOf(_groupId) != null) {
      unawaited(
        _communities.updateSettings((s) => s.withoutWaiting(_groupId)),
      );
      if (!_communities.isInList(_groupId)) {
        unawaited(_communities.addToList(_groupId, name: room.name));
      }
    }
  }

  Future<void> _lookUp() async {
    final generation = _generation;
    final admins = _admins;
    if (!state.isForSubscribers && !state.isJoining) {
      emit(state.copyWith(stage: SubscriberStage.checking));
    }
    final plans = await _repository.plansOf(_groupId, admins: admins);
    if (_isStale(generation) || !_isSameList(admins, _admins)) {
      return;
    }
    if (plans == null) {
      if (!state.isJoining) {
        emit(
          const SubscriberCommunityState(
            stage: SubscriberStage.notForSubscribers,
          ),
        );
      }
      return;
    }
    emit(state.copyWith(plans: plans));
    if (state.connection == SubscriberConnection.unknown) {
      await _loadSubscriptions(generation);
    }
    if (!_isStale(generation)) {
      _settle();
    }
  }

  Future<void> _loadSubscriptions(
    int generation, {
    bool canLogIn = false,
  }) async {
    if (!canSign()) {
      _subscriptions = const [];
      emit(state.copyWith(connection: SubscriberConnection.loggedOut));
      return;
    }
    final answer = await _api.subscriptions(canLogIn: canLogIn);
    if (_isStale(generation)) {
      return;
    }
    switch (answer.status) {
      case SubscriptionsStatus.loaded:
        _subscriptions = answer.subscriptions;
        emit(state.copyWith(connection: SubscriberConnection.connected));
      case SubscriptionsStatus.notConnected:
        _subscriptions = const [];
        emit(state.copyWith(connection: SubscriberConnection.notConnected));
      case SubscriptionsStatus.unavailable:
        if (state.connection != SubscriberConnection.connected) {
          emit(state.copyWith(connection: SubscriberConnection.unavailable));
        }
    }
  }

  Iterable<SubscriberSubscription> get _mine =>
      _subscriptions.where((s) => s.creatorPubkey == state.creator);

  bool get _isActive => _mine.any((s) => s.isActive);

  bool get _isInactive =>
      state.connection == SubscriberConnection.connected && !_isActive;

  void _settle() {
    final plans = state.plans;
    final room = _room.state;
    if (plans == null || (state.isJoining && !room.isMember)) {
      return;
    }

    if (room.isMember) {
      final isEnded = _isInactive && !room.isModerator(_me);
      emit(
        state
            .copyWith(
              stage: isEnded ? SubscriberStage.ended : SubscriberStage.member,
            )
            .withEndedAt(isEnded ? _endedAt() : null),
      );
      return;
    }

    final isWaiting =
        _communities.settings.waitingCreatorOf(_groupId) == plans.creator;
    if (isWaiting && _isInactive) {
      unawaited(
        _communities.updateSettings((s) => s.withoutWaiting(_groupId)),
      );
    }
    final SubscriberStage stage;
    if (isWaiting && !_isInactive) {
      stage = SubscriberStage.waiting;
    } else if (_isActive) {
      stage = SubscriberStage.subscribed;
    } else {
      stage = plans.methods.isEmpty
          ? SubscriberStage.noPrices
          : SubscriberStage.notSubscribed;
    }
    emit(state.copyWith(stage: stage).withEndedAt(null));
  }

  DateTime? _endedAt() {
    final seconds = _mine.fold(0, (last, s) => math.max(last, s.endsAt));
    if (seconds == 0) {
      return null;
    }
    final date = DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
    return date.isAfter(DateTime.now()) ? null : date;
  }

  Future<void> refresh({bool canLogIn = false}) async {
    if (!state.isForSubscribers || state.isJoining) {
      return;
    }
    final generation = _generation;
    await _loadSubscriptions(generation, canLogIn: canLogIn);
    if (!_isStale(generation)) {
      _settle();
    }
  }

  void onPaymentStarted() => _paymentStarted = true;

  Future<void> onResumed() async {
    if (_paymentStarted) {
      await checkPayment();
    }
  }

  Future<void> checkPayment() async {
    if (state.isCheckingPayment || !state.isForSubscribers) {
      return;
    }
    _paymentStarted = false;
    final generation = _generation;
    emit(state.copyWith(isCheckingPayment: true));
    for (var check = 0; check < _paymentChecks; check++) {
      if (check > 0) {
        await Future<void>.delayed(paymentCheckDelay);
        if (_isStale(generation)) {
          return;
        }
      }
      await _loadSubscriptions(generation, canLogIn: check == 0);
      if (_isStale(generation)) {
        return;
      }
      if (_isActive ||
          state.connection == SubscriberConnection.notConnected ||
          state.connection == SubscriberConnection.loggedOut) {
        break;
      }
    }
    emit(state.copyWith(isCheckingPayment: false));
    _settle();
  }

  Future<SubscriberJoinResult> join() async {
    if (state.isJoining || !state.isForSubscribers || !canSign()) {
      return SubscriberJoinResult.stopped;
    }
    final generation = _generation;
    emit(
      state.copyWith(
        stage: SubscriberStage.joining,
        joinStep: SubscriberJoinStep.subscription,
      ),
    );

    SubscriberJoinResult result;
    try {
      result = await _join(generation);
    } catch (e) {
      lg.i('joining subscriber community failed: $e');
      result = SubscriberJoinResult.tryAgain;
    }
    if (_isStale(generation)) {
      return SubscriberJoinResult.stopped;
    }
    if (state.isJoining) {
      emit(state.copyWith(stage: SubscriberStage.subscribed));
      _settle();
    }
    return result;
  }

  Future<SubscriberJoinResult> _join(int generation) async {
    await _loadSubscriptions(generation, canLogIn: true);
    if (_isStale(generation)) {
      return SubscriberJoinResult.stopped;
    }
    if (state.connection == SubscriberConnection.notConnected) {
      return SubscriberJoinResult.notConnected;
    }
    if (_isInactive) {
      return SubscriberJoinResult.notSubscribed;
    }

    emit(state.copyWith(joinStep: SubscriberJoinStep.invite));
    final answer = await _api.askForCode(_groupId);
    if (_isStale(generation)) {
      return SubscriberJoinResult.stopped;
    }
    switch (answer.status) {
      case CommunityCodeStatus.code:
        break;
      case CommunityCodeStatus.waiting:
        return _putOnWaitingList();
      case CommunityCodeStatus.notSubscribed:
        await _loadSubscriptions(generation);
        return SubscriberJoinResult.notSubscribed;
      case CommunityCodeStatus.notSubscriberCommunity:
        emit(
          const SubscriberCommunityState(
            stage: SubscriberStage.notForSubscribers,
          ),
        );
        return SubscriberJoinResult.stopped;
      case CommunityCodeStatus.notConnected:
        emit(state.copyWith(connection: SubscriberConnection.notConnected));
        return SubscriberJoinResult.notConnected;
      case CommunityCodeStatus.unavailable:
        return SubscriberJoinResult.tryAgain;
    }

    emit(state.copyWith(joinStep: SubscriberJoinStep.community));
    final used = await _repository.useCode(
      _groupId,
      code: answer.code,
      name: _room.state.name,
    );
    if (_isStale(generation)) {
      return SubscriberJoinResult.stopped;
    }
    switch (used.status) {
      case UseCodeStatus.joined:
        return await _isListed(generation)
            ? SubscriberJoinResult.joined
            : SubscriberJoinResult.tryAgain;
      case UseCodeStatus.codeRefused:
        final isReported = await _api.reportRefusedCode(
          _groupId,
          code: answer.code,
          reason: used.reason,
        );
        if (_isStale(generation)) {
          return SubscriberJoinResult.stopped;
        }
        return isReported
            ? await _putOnWaitingList()
            : SubscriberJoinResult.tryAgain;
      case UseCodeStatus.signInNeeded:
        return SubscriberJoinResult.signInNeeded;
      case UseCodeStatus.tryAgain:
        return SubscriberJoinResult.tryAgain;
    }
  }

  Future<SubscriberJoinResult> _putOnWaitingList() async {
    final creator = state.creator;
    await _communities.updateSettings(
      (s) => s.withWaiting(_groupId, creator),
    );
    return SubscriberJoinResult.waiting;
  }

  Future<bool> _isListed(int generation) async {
    for (var check = 0; check < _listChecks; check++) {
      if (check > 0) {
        await Future<void>.delayed(listDelay);
      }
      if (_isStale(generation) || _room.isClosed) {
        return false;
      }
      await _room.open();
      if (_room.isClosed || _room.state.isMember) {
        return true;
      }
    }
    return false;
  }

  @override
  Future<void> close() {
    _generation++;
    unawaited(_rooms.cancel());
    unawaited(_signer.cancel());
    return super.close();
  }
}
