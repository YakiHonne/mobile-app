import 'dart:async';
import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';

import '../../repositories/communities_repository.dart';
import '../../utils/utils.dart';

part 'create_community_state.dart';

class CreateCommunityCubit extends Cubit<CreateCommunityState> {
  CreateCommunityCubit({
    CommunitiesRepository? repository,
    bool Function()? hasPlan,
    List<String> defaultRelays = const [defaultRelay, _pyramidRelay],
  })  : _repository = repository ?? communitiesRepository,
        _hasPlan = hasPlan ?? (() => subscriptionCubit.isPaid),
        super(const CreateCommunityState()) {
    unawaited(_checkRelays(defaultRelays));
  }

  static const String defaultRelay = 'wss://premium.yakihonne.com';
  static const String _pyramidRelay = 'wss://pyramid.fiatjaf.com';
  static const int _relayMembersKind = 13534;
  static const int _idLength = 16;
  static const String _idCharacters =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';

  final CommunitiesRepository _repository;
  final bool Function() _hasPlan;

  static String newId([math.Random? random]) {
    final source = random ?? math.Random.secure();
    return List.generate(
      _idLength,
      (_) => _idCharacters[source.nextInt(_idCharacters.length)],
    ).join();
  }

  Future<void> _checkRelays(List<String> defaults) async {
    final list = _repository.groupsList;
    final relays = {
      ...defaults,
      ...?list?.groupRelays,
      ...?list?.relays,
    }.map(GroupId.normalizeRelay).toSet();
    emit(
      state.copyWith(
        relays: [
          for (final relay in relays)
            CreateRelayOption(
              relay: relay,
              isFromCommunity: _repository.isOwnRelay(relay),
            ),
        ],
      ),
    );
    await Future.wait(relays.map(checkRelay));
  }

  Future<void> checkRelay(String relay) async {
    final option = await _check(relay);
    if (isClosed) {
      return;
    }
    final options = [
      for (final r in state.relays) r.relay == relay ? option : r,
    ];
    emit(
      state.copyWith(
        relays: options,
        selectedRelay:
            state.hasStarted ? state.selectedRelay : _selectedOf(options),
      ),
    );
  }

  String? _selectedOf(List<CreateRelayOption> options) {
    final available = [
      for (final option in options)
        if (option.canSelect) option.relay,
    ];
    return available.contains(_pickedRelay)
        ? _pickedRelay
        : available.firstOrNull;
  }

  Future<CreateRelayOption> _check(String relay) async {
    final document = await _repository.relays.documentOf(relay);
    if (document == null) {
      return CreateRelayOption(
        relay: relay,
        access: CreateRelayAccess.unreachable,
        isFromCommunity: _repository.isOwnRelay(relay),
      );
    }

    CreateRelayOption option(CreateRelayAccess access) => CreateRelayOption(
          relay: relay,
          access: access,
          supportsPrivate: document.supportsAuth,
          isFromCommunity: _repository.isOwnRelay(relay),
        );

    if (!document.supportsGroups) {
      return option(CreateRelayAccess.noGroups);
    }

    final needsPlan = relay == defaultRelay;
    if (needsPlan && _hasPlan()) {
      return option(CreateRelayAccess.allowed);
    }

    final me = currentSigner?.getPublicKey();
    final result = await _repository.relays.queryRelay(relay, [
      Filter(kinds: [_relayMembersKind], limit: 1),
    ]);
    final members = result.events
        .where((e) => e.kind == _relayMembersKind && e.pubkey == document.self)
        .firstOrNull;
    final isListed = members?.tags.any(
          (t) =>
              t.length > 1 && (t[0] == 'member' || t[0] == 'p') && t[1] == me,
        ) ??
        false;
    if (isListed) {
      return option(CreateRelayAccess.allowed);
    }
    if (needsPlan) {
      return option(CreateRelayAccess.needsPlan);
    }
    return option(
      members == null
          ? CreateRelayAccess.asksOnCreate
          : CreateRelayAccess.needsInvite,
    );
  }

  void setName(String value) => emit(state.copyWith(name: value));

  void setAbout(String value) => emit(state.copyWith(about: value));

  void setPicture(String value) => emit(state.copyWith(picture: value));

  void setBanner(String value) => emit(state.copyWith(banner: value));

  void setInviteOnly({required bool isInviteOnly}) =>
      emit(state.copyWith(isInviteOnly: isInviteOnly));

  String? _pickedRelay;

  void selectRelay(String relay) {
    if (!state.hasStarted) {
      _pickedRelay = relay;
      emit(state.copyWith(selectedRelay: relay));
    }
  }

  void next() {
    if (state.canGoOn && state.step != CreateCommunityStep.review) {
      emit(
        state.copyWith(step: CreateCommunityStep.values[state.step.index + 1]),
      );
    }
  }

  bool back() {
    if (state.isCreating || state.step == CreateCommunityStep.basics) {
      return false;
    }
    emit(
      state.copyWith(step: CreateCommunityStep.values[state.step.index - 1]),
    );
    return true;
  }

  bool _isMade = false;

  Future<CreateCommunityResult> create() async {
    final relay = state.selectedRelay;
    if (state.isCreating || !state.canGoOn || relay == null) {
      return CreateCommunityResult.stopped;
    }

    final isRetry = state.hasStarted;
    final groupId = state.groupId ?? GroupId(newId(), relay);
    emit(state.copyWith(isCreating: true, groupId: groupId));

    final result = await _create(groupId, isRetry: isRetry);
    if (!isClosed) {
      emit(
        result != CreateCommunityResult.stopped && !_isMade
            ? _withoutGroup()
            : state.copyWith(isCreating: false),
      );
    }
    return result;
  }

  CreateCommunityState _withoutGroup() => CreateCommunityState(
        step: state.step,
        name: state.name,
        about: state.about,
        picture: state.picture,
        banner: state.banner,
        isInviteOnly: state.isInviteOnly,
        relays: state.relays,
        selectedRelay: state.selectedRelay,
      );

  Future<CreateCommunityResult> _create(
    GroupId groupId, {
    required bool isRetry,
  }) async {
    if (!_isMade) {
      final made = await _repository.sendWhileOpen(
        groupId,
        () => Nip29Builder.createGroup(groupId),
      );
      final existed = isRetry && _alreadyExists(made);
      if (!made.isAccepted && !existed) {
        return _failure(made);
      }
      _isMade = true;
    }

    if (!state.isEdited) {
      final edited = await _repository.sendWhileOpen(
        groupId,
        () => Nip29Builder.editMetadata(
          groupId,
          name: state.name.trim(),
          about: state.about.trim(),
          picture: state.picture,
          banner: state.banner,
          isClosed: state.isInviteOnly,
          isRestricted: state.isInviteOnly,
          supportedKinds: Nip29.defaultContentKinds,
        ),
      );
      if (!edited.isAccepted) {
        return _failure(edited);
      }
      if (isClosed) {
        return CreateCommunityResult.stopped;
      }
      emit(state.copyWith(isEdited: true));
    }

    await _repository.addToList(groupId, name: state.name.trim());
    return CreateCommunityResult.created;
  }

  static bool _alreadyExists(GroupSendResult result) {
    final message = result.message.toLowerCase();
    return result.refusal?.code == GroupRefusalCode.duplicate ||
        message.contains('exist');
  }

  static CreateCommunityResult _failure(GroupSendResult result) =>
      switch (result.status) {
        GroupSendStatus.signFailed => CreateCommunityResult.notSigned,
        GroupSendStatus.refused =>
          result.refusal?.code == GroupRefusalCode.authRequired
              ? CreateCommunityResult.signInNeeded
              : CreateCommunityResult.refused,
        _ => CreateCommunityResult.stopped,
      };
}
