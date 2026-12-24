// ignore_for_file: use_build_context_synchronously

import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/event.dart';
import 'package:nostr_core_enhanced/nostr_core.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../../common/common_regex.dart';
import '../../../repositories/nostr_data_repository.dart';
import '../../../repositories/nostr_functions_repository.dart';
import '../../../utils/bot_toast_util.dart';
import '../../../utils/utils.dart';

part 'update_relays_state.dart';

class UpdateRelaysCubit extends Cubit<UpdateRelaysState> {
  UpdateRelaysCubit({
    required this.nostrRepository,
  }) : super(
          UpdateRelaysState(
            activeRelays:
                nc.currentUserActiveRelays(currentUserRelayList.urls.toList()),
            relays: currentUserRelayList.relays,
            isSameRelays: true,
            onlineRelays: const [],
            pendingRelays: const {},
            toBeDeleted: const {},
            dmRelays: nostrRepository.dmRelays,
            searchRelays: nostrRepository.searchRelays,
            activeSearchRelays: const [],
            savedRelays: currentUserRelayList.relays,
          ),
        ) {
    _initializeState();
    _updateActiveSearchRelays();
  }

  static const Duration _relayStatusUpdateInterval = Duration(seconds: 3);

  final NostrDataRepository nostrRepository;
  Timer? _statusTimer;

  /// Initialize the cubit state and start relay status monitoring
  void _initializeState() {
    _startRelayStatusMonitoring();
  }

  /// Start periodic monitoring of relay status
  void _startRelayStatusMonitoring() {
    _statusTimer?.cancel(); // Ensure no duplicate timers
    _statusTimer = Timer.periodic(
      _relayStatusUpdateInterval,
      _onRelayStatusTimer,
    );
  }

  /// Handle relay status timer tick
  void _onRelayStatusTimer(Timer timer) {
    if (isClosed) {
      timer.cancel();
      return;
    }

    final activeRelays = nc.currentUserActiveRelays({
      ...currentUserRelayList.urls,
      ...nostrRepository.dmRelays,
    }.toList());

    _emitIfNotClosed(
      state.copyWith(
        activeRelays: activeRelays,
      ),
    );
  }

  /// Safely emit state only if cubit is not closed
  void _emitIfNotClosed(UpdateRelaysState newState) {
    if (!isClosed) {
      emit(newState);
    }
  }

  /// Update relays with improved error handling and state management
  Future<void> updateRelays({
    required Function() onSuccess,
  }) async {
    final cancelLoading = BotToastUtils.showLoading();

    try {
      final updatedRelayMap = _buildUpdatedRelayMap();
      final userRelaySet = await _setNip65Relays(updatedRelayMap);

      if (userRelaySet != null) {
        await _handleSuccessfulUpdate(userRelaySet, onSuccess);
      } else {
        _handleUpdateFailure();
      }
    } catch (e) {
      _handleUpdateError(e);
    } finally {
      cancelLoading.call();
    }
  }

  /// Build the updated relay map by merging current and pending relays
  Map<String, ReadWriteMarker> _buildUpdatedRelayMap() {
    final updatedRelays = <String, ReadWriteMarker>{
      ...state.relays,
      ...state.pendingRelays,
    };

    // Remove relays marked for deletion
    updatedRelays.removeWhere((key, value) => state.toBeDeleted.contains(key));

    return updatedRelays;
  }

  /// Call the NIP-65 relay setting with proper error handling
  Future<UserRelayList?> _setNip65Relays(
    Map<String, ReadWriteMarker> relayMap,
  ) async {
    if (currentSigner == null) {
      throw Exception('Current signer is null');
    }

    return NostrFunctionsRepository.publishRelayList(
      relays: relayMap,
      publishTo: [
        ...(state.activeRelays.isEmpty ? [] : currentUserRelayList.writes),
        ...DEFAULT_BOOTSTRAP_RELAYS,
      ],
      addedByUser: state.pendingRelays.keys,
    );
  }

  Future<void> updateDmRelay({
    required String relay,
    required bool isAdding,
    Function()? onSuccess,
  }) async {
    if (state.dmRelays.contains(relay) && isAdding) {
      _showErrorMessage(gc.t.relayInUse);
      return;
    }

    final relays = List<String>.from(state.dmRelays);

    if (isAdding) {
      relays.insert(0, relay);
    } else {
      relays.remove(relay);
    }

    final rTags = relays.map((e) => ['relay', e]).toList();

    final ev = await Event.genEvent(
      kind: EventKind.DM_RELAYS,
      tags: rTags,
      content: '',
      signer: currentSigner,
    );

    if (ev == null) {
      _showErrorMessage(gc.t.errorGeneratingEvent);
      return;
    }

    final isSuccessful = await NostrFunctionsRepository.sendEvent(
      event: ev,
      setProgress: true,
    );

    if (isSuccessful) {
      lg.i(ev.toJson());
      nc.db.saveEvent(ev);

      if (isAdding) {
        await nc.connect(relay);
      } else {
        if (!state.activeRelays.contains(relay)) {
          nc.closeConnect([relay]);
        }
      }

      nostrRepository.dmRelays = relays;
      final activeRelays = nc.currentUserActiveRelays(
        <String>{...currentUserRelayList.urls, ...relays}.toList(),
      );

      _emitIfNotClosed(
        state.copyWith(
          dmRelays: relays,
          activeRelays: activeRelays,
        ),
      );

      onSuccess?.call();
    } else {
      _showErrorMessage(t.errorSendingEvent);
    }
  }

  /// Update active search relays
  Future<void> _updateActiveSearchRelays() async {
    final nonCheckedSearchRelays = List<String>.from(state.searchRelays)
      ..removeWhere(
        (element) => state.activeSearchRelays.contains(element),
      );

    if (nonCheckedSearchRelays.isNotEmpty) {
      final res = await Future.wait(
        nonCheckedSearchRelays.map(
          (r) => nc.checkRelayConnectivity(r),
        ),
      );

      final activeSearchRelays = {
        ...state.activeSearchRelays,
        for (int i = 0; i < res.length; i++)
          if (res[i]) nonCheckedSearchRelays[i],
      };

      _emitIfNotClosed(
        state.copyWith(
          activeSearchRelays: activeSearchRelays.toList(),
          checkedSearchRelays: {
            ...state.checkedSearchRelays,
            ...nonCheckedSearchRelays,
          },
        ),
      );
    }
  }

  Future<void> updateSearchRelay({
    required String relay,
    required bool isAdding,
  }) async {
    if (state.searchRelays.contains(relay) && isAdding) {
      _showErrorMessage(gc.t.relayInUse);
      return;
    }

    final relays = List<String>.from(state.searchRelays);

    if (isAdding) {
      relays.insert(0, relay);
    } else {
      relays.remove(relay);
    }

    final rTags = relays.map((e) => ['relay', e]).toList();

    final ev = await Event.genEvent(
      kind: EventKind.SEARCH_RELAYS,
      tags: rTags,
      content: '',
      signer: currentSigner,
    );

    if (ev == null) {
      _showErrorMessage(gc.t.errorGeneratingEvent);
      return;
    }

    final isSuccessful = await NostrFunctionsRepository.sendEvent(
      event: ev,
      setProgress: true,
    );

    if (isSuccessful) {
      _emitIfNotClosed(
        state.copyWith(
          searchRelays: relays,
        ),
      );

      nostrRepository.searchRelays = relays;
      _updateActiveSearchRelays();
    } else {
      _showErrorMessage(t.errorSendingEvent);
    }
  }

  /// Handle successful relay update
  Future<void> _handleSuccessfulUpdate(
    UserRelayList userRelaySet,
    Function() onSuccess,
  ) async {
    currentUserRelayList = userRelaySet;

    // Connect to new relays
    nc.connectNonConnectedRelays(userRelaySet.urls.toSet());

    _emitIfNotClosed(
      state.copyWith(
        relays: userRelaySet.relays,
        savedRelays: userRelaySet.relays,
        isSameRelays: true,
        pendingRelays: {},
        toBeDeleted: {},
      ),
    );

    onSuccess.call();
    _showSuccessMessage();
  }

  /// Handle failed relay update
  void _handleUpdateFailure() {
    _showErrorMessage(t.couldNotUpdateRelaysList.capitalizeFirst());
  }

  /// Handle update error
  void _handleUpdateError(Object error) {
    // Optional: Add error logging here
    _showErrorMessage(t.errorUpdatingRelaysList.capitalizeFirst());
  }

  /// Show success message
  void _showSuccessMessage() {
    BotToastUtils.showSuccess(
      t.relaysListUpdated.capitalizeFirst(),
    );
  }

  /// Show error message
  void _showErrorMessage(message) {
    BotToastUtils.showError(message);
  }

  /// Toggle relay deletion status
  void setToBeDeleted(String relay) {
    if (state.pendingRelays.containsKey(relay)) {
      if (state.savedRelays.isNotEmpty &&
          state.relays.length == state.toBeDeleted.length + 1) {
        BotToastUtils.showError(t.useOneRelay);
        return;
      }

      _removeRelayFromState(relay);
      return;
    }

    final currentToBeDeleted = Set<String>.from(state.toBeDeleted);

    if (currentToBeDeleted.contains(relay)) {
      currentToBeDeleted.remove(relay);
    } else {
      if (state.relays.length == (currentToBeDeleted.length + 1)) {
        BotToastUtils.showError(t.useOneRelay);
        return;
      }

      currentToBeDeleted.add(relay);
    }

    _emitIfNotClosed(
      state.copyWith(
        toBeDeleted: currentToBeDeleted,
        isSameRelays: _isSaved(state.relays, currentToBeDeleted),
      ),
    );
  }

  /// Add or remove relay with improved validation and state management
  void setRelay(
    String addedRelay, {
    bool? textfield,
    Function()? onSuccess,
  }) {
    final processedRelay = _processRelayUrl(addedRelay, textfield);
    if (processedRelay == null) {
      return;
    }

    if (_isRelayAlreadyActive(processedRelay)) {
      BotToastUtils.showError(t.relayInUse.capitalizeFirst());
      return;
    }

    if (!_isValidRelayUrl(processedRelay)) {
      BotToastUtils.showError(t.invalidRelayUrl.capitalizeFirst());
      return;
    }

    _addRelayToState(processedRelay, onSuccess);
  }

  Future<void> addTypedRelay(
    String relay, {
    required Function() onSuccess,
  }) async {
    var isAdded = false;
    setRelay(relay, textfield: true, onSuccess: () => isAdded = true);

    if (isAdded) {
      await updateRelays(onSuccess: onSuccess);
    }
  }

  /// Process and clean relay URL
  String? _processRelayUrl(String addedRelay, bool? isFromTextField) {
    if (isFromTextField != null && isFromTextField) {
      return addedRelay.removeLastBackSlashes();
    }
    return addedRelay;
  }

  /// Check if relay is already active
  bool _isRelayAlreadyActive(String relay) {
    return state.relays.keys.contains(relay);
  }

  /// Validate relay URL format
  bool _isValidRelayUrl(String relay) {
    return relay.contains(relayRegExp);
  }

  /// Remove relay from state
  void _removeRelayFromState(String relay) {
    final updatedRelays = Map<String, ReadWriteMarker>.from(state.relays)
      ..remove(relay);
    final updatedPending =
        Map<String, ReadWriteMarker>.from(state.pendingRelays)..remove(relay);

    _emitIfNotClosed(
      state.copyWith(
        relays: updatedRelays,
        pendingRelays: updatedPending,
        isSameRelays: _isSaved(updatedRelays, state.toBeDeleted),
      ),
    );
  }

  /// Add relay to state
  void _addRelayToState(String relay, Function()? onSuccess) {
    final updatedRelays = {
      relay: ReadWriteMarker.readWrite,
      ...Map<String, ReadWriteMarker>.from(state.relays)
    };

    final updatedPending = {
      relay: ReadWriteMarker.readWrite,
      ...Map<String, ReadWriteMarker>.from(state.pendingRelays),
    };

    _emitIfNotClosed(
      state.copyWith(
        relays: updatedRelays,
        pendingRelays: updatedPending,
        isSameRelays: _isSaved(updatedRelays, state.toBeDeleted),
      ),
    );

    onSuccess?.call();
  }

  bool _isSaved(
    Map<String, ReadWriteMarker> relays,
    Set<String> toBeDeleted,
  ) =>
      toBeDeleted.isEmpty && mapEquals(relays, state.savedRelays);

  /// Update relay read/write marker
  void updateRelayMarker({
    required String relay,
    required ReadWriteMarker rwMarker,
  }) {
    final updatedRelays = Map<String, ReadWriteMarker>.from(state.relays);
    final updatedPending =
        Map<String, ReadWriteMarker>.from(state.pendingRelays);

    if (updatedRelays.containsKey(relay)) {
      updatedRelays[relay] = rwMarker;
    }

    if (updatedPending.containsKey(relay)) {
      updatedPending[relay] = rwMarker;
    }

    _emitIfNotClosed(
      state.copyWith(
        relays: updatedRelays,
        pendingRelays: updatedPending,
        isSameRelays: _isSaved(updatedRelays, state.toBeDeleted),
      ),
    );
  }

  /// Fetch and set online relays with improved error handling
  Future<void> setOnlineRelays({bool isSearch = false}) async {
    _emitIfNotClosed(
      state.copyWith(onlineRelays: [], isLoadingOnlineRelays: true),
    );

    try {
      List<String> onlineRelays = [];

      if (isSearch) {
        onlineRelays = await nostrRepository.fetchRelays(
          nip: isSearch ? 50 : null,
        );
      } else {
        onlineRelays = await relayInfoCubit.getActiveGlobalRelays();
      }

      _emitIfNotClosed(
        state.copyWith(
          onlineRelays: onlineRelays,
          isLoadingOnlineRelays: false,
        ),
      );
    } catch (e) {
      // Log error if needed and set empty list as fallback
      _emitIfNotClosed(
        state.copyWith(onlineRelays: [], isLoadingOnlineRelays: false),
      );
    }
  }

  @override
  Future<void> close() {
    _statusTimer?.cancel();
    return super.close();
  }
}
