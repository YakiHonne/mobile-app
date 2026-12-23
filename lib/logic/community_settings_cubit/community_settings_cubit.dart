import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../models/community_settings.dart';
import '../../repositories/communities_repository.dart';
import '../../utils/utils.dart';

part 'community_settings_state.dart';

class CommunitySettingsCubit extends Cubit<CommunitySettingsState> {
  CommunitySettingsCubit({
    CommunitiesRepository? repository,
    String? Function(GroupId groupId)? nameOf,
  })  : _repository = repository ?? communitiesRepository,
        _nameOf = nameOf ?? ((id) => communitiesCubit.entryOf(id)?.name),
        super(const CommunitySettingsState()) {
    _list = _repository.listChanges.listen(_onList, onError: (_) {});
    _settings = _repository.settingsChanges.listen(
      (settings) => emit(state.copyWith(settings: settings)),
    );
    emit(state.copyWith(settings: _repository.settings));
    _onList(_repository.groupsList);
    if (_repository.groupsList == null) {
      unawaited(_repository.loadGroupsList());
    }
  }

  final CommunitiesRepository _repository;
  final String? Function(GroupId groupId) _nameOf;
  final Map<String, CommunityRelayCheck> _checks = {};
  final Set<String> _checking = {};
  final Set<String> _removing = {};

  late final StreamSubscription<GroupsList?> _list;
  late final StreamSubscription<CommunitySettings> _settings;

  void _onList(GroupsList? list) {
    final own = <String, List<String>>{};
    for (final group in list?.groups ?? const <GroupsListEntry>[]) {
      final name = _nameOf(group.groupId) ?? group.name.trim();
      own
          .putIfAbsent(group.groupId.relay, () => [])
          .add(name.isEmpty ? group.groupId.id : name);
    }
    final added = [
      for (final relay in list?.relays ?? const <String>[])
        if (!own.containsKey(relay)) relay,
    ];
    for (final relay in added) {
      if (!_checks.containsKey(relay) && _checking.add(relay)) {
        unawaited(_loadNames(relay));
      }
    }
    emit(
      state.copyWith(
        own: [
          for (final entry in own.entries)
            CommunityRelayRow(relay: entry.key, names: entry.value),
        ],
        added: added.map(_rowOf).toList(),
      ),
    );
  }

  CommunityRelayRow _rowOf(String relay) {
    final check = _checks[relay];
    return CommunityRelayRow(
      relay: relay,
      names: check?.names ?? const [],
      isLoading: _checking.contains(relay),
      isReachable: check?.status != CommunityRelayStatus.unreachable,
      isRemoving: _removing.contains(relay),
    );
  }

  void _emitRows() {
    if (!isClosed) {
      emit(
        state.copyWith(
          added: [for (final row in state.added) _rowOf(row.relay)],
        ),
      );
    }
  }

  Future<void> _loadNames(String relay) async {
    _checks[relay] = await _repository.checkRelay(relay);
    _checking.remove(relay);
    _emitRows();
  }

  Future<AddRelayResult> addRelay(String address) async {
    if (state.isAdding) {
      return AddRelayResult.notSaved;
    }
    final relay = CommunitiesRepository.relayFromAddress(address);
    if (relay == null) {
      return AddRelayResult.badAddress;
    }
    if (state.isOwn(relay) || state.added.any((r) => r.relay == relay)) {
      return AddRelayResult.alreadyAdded;
    }

    emit(state.copyWith(isAdding: true));
    final result = await _add(relay);
    if (!isClosed) {
      emit(state.copyWith(isAdding: false));
    }
    return result;
  }

  Future<AddRelayResult> _add(String relay) async {
    final check = await _repository.checkRelay(relay);
    switch (check.status) {
      case CommunityRelayStatus.badAddress:
        return AddRelayResult.badAddress;
      case CommunityRelayStatus.unreachable:
        return AddRelayResult.unreachable;
      case CommunityRelayStatus.noGroups:
        return AddRelayResult.noGroups;
      case CommunityRelayStatus.found:
        _checks[relay] = check;
        return await _repository.addRelay(relay)
            ? AddRelayResult.added
            : AddRelayResult.notSaved;
    }
  }

  Future<bool> removeRelay(String relay) async {
    if (!_removing.add(relay)) {
      return true;
    }
    _emitRows();
    final isRemoved = await _repository.removeRelay(relay);
    _removing.remove(relay);
    _emitRows();
    return isRemoved;
  }

  Future<void> setNotifications(CommunityNotificationsMode mode) =>
      _repository.updateSettings((s) => s.withNotifications(mode));

  Future<void> setCreateRelay(String relay) =>
      _repository.updateSettings((s) => s.withCreateRelay(relay));

  Future<void> setAutoSignIn(String relay, {required bool enabled}) async {
    await _repository.setAutoSignIn(relay, enabled: enabled);
    if (enabled) {
      unawaited(
        _repository.relays.queryRelay(relay, [
          Filter(kinds: [EventKind.GROUP_METADATA], limit: 1),
        ]),
      );
    }
  }

  @override
  Future<void> close() {
    unawaited(_list.cancel());
    unawaited(_settings.cancel());
    return super.close();
  }
}
