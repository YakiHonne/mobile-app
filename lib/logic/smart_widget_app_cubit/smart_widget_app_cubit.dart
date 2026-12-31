// ignore_for_file: use_setters_to_change_properties, use_build_context_synchronously

import 'dart:convert';

import 'package:convert/convert.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../models/app_models/diverse_functions.dart';
import '../../repositories/nostr_functions_repository.dart';
import '../../utils/utils.dart';
import '../../views/wallet_view/send_zaps_view/send_zaps_view.dart';
import 'mini_app_bridge.dart';

part 'smart_widget_app_state.dart';

class SmartWidgetAppCubit extends Cubit<SmartWidgetAppState> {
  SmartWidgetAppCubit({
    required this.onSignEvent,
    this.onCustomDataAdded,
    this.onMovedAway,
    Future<Object?> Function(String script)? evaluate,
    Future<void> Function(String script)? run,
  })  : _evaluate = evaluate,
        _run = run,
        super(const SmartWidgetAppState(isReady: false));
  // ========================
  // PROPERTIES & CONSTRUCTOR
  // ========================

  late WebViewController controller;
  final Function(String)? onCustomDataAdded;
  final Future<bool> Function(MiniAppSignRequest request) onSignEvent;
  final void Function()? onMovedAway;
  final Future<Object?> Function(String script)? _evaluate;
  final Future<void> Function(String script)? _run;
  final MiniAppOriginGuard _guard = MiniAppOriginGuard();
  Future<void> _signQueue = Future.value();
  bool _isMoveReported = false;

  // ========================
  // WEBVIEW CONTROLLER SETUP
  // ========================

  void setController(WebViewController controller) {
    this.controller = controller;
  }

  void onNavigated(String? url) {
    _guard.onNavigated(url);
    _reportMove();
  }

  Future<void> refresh(String url) async {
    if (!_guard.isRevoked) {
      await controller.reload();
      return;
    }

    _guard.reset();
    _isMoveReported = false;
    await controller.loadRequest(Uri.parse(url.trim()));
  }

  void _reportMove() {
    if (_guard.isRevoked && !_isMoveReported) {
      _isMoveReported = true;
      onMovedAway?.call();
    }
  }

  Future<bool> _isFromOpenedSite() async {
    final result = await (_evaluate?.call('window.location.origin') ??
        controller.runJavaScriptReturningResult('window.location.origin'));
    final isAccepted = _guard.accepts(miniAppOriginOf(result?.toString()));
    _reportMove();
    return isAccepted && !isClosed;
  }

  // ========================
  // MESSAGE HANDLING
  // ========================

  /// Main entry point for handling messages from the WebView JavaScript
  Future<void> handleFrameMessage(JavaScriptMessage message) async {
    try {
      final messageData = jsonDecode(message.message);

      if (messageData['scope'] != 'sw-data') {
        return;
      }

      if (!await _isFromOpenedSite()) {
        return;
      }

      final data = messageData['data'];
      final kind = messageData['kind'];

      await _routeMessage(kind, data);
    } catch (e) {
      lg.i('Error handling frame message: $e');
    }
  }

  /// Routes messages to appropriate handlers based on message kind
  Future<void> _routeMessage(String kind, dynamic data) async {
    switch (kind) {
      case 'app-loaded':
        _handleAppLoaded();
      case 'sign-event':
        await _queueSignEvent(data, shouldPublish: false);
      case 'sign-publish':
        await _queueSignEvent(data, shouldPublish: true);
      case 'payment-request':
        await _handlePaymentRequest(data);
      case 'custom-data':
        _handleCustomData(data);
    }
  }

  // ========================
  // APP INITIALIZATION
  // ========================

  void _handleAppLoaded() {
    _emit(state.copyWith(isReady: true));

    final responseData = _buildUserMetadataResponse();
    sendData(jsonEncode(responseData));
  }

  Map<String, dynamic> _buildUserMetadataResponse() {
    if (canSign() || canRoam()) {
      return {
        'scope': 'sw-data',
        'kind': 'user-metadata',
        'data': {
          'user': {
            ...nostrRepository.currentMetadata.toMap(),
            'hasWallet':
                canSign() && walletManagerCubit.state.wallets.isNotEmpty,
          },
          'host_origin': '*',
        },
      };
    } else {
      return {
        'scope': 'sw-data',
        'kind': 'err-msg',
        'data': gc.t.userNotConnected,
      };
    }
  }

  // ========================
  // PAYMENT HANDLING
  // ========================

  Future<void> _handlePaymentRequest(Map<String, dynamic>? data) async {
    if (data == null) {
      return;
    }

    final paymentData = _extractPaymentData(data);
    final context = nostrRepository.mainCubit.context;

    doIfCanSign(
      func: () => _showPaymentBottomSheet(context, paymentData),
      context: context,
    );
  }

  Map<String, dynamic> _extractPaymentData(Map<String, dynamic> data) {
    final address = data['address']?.toString().trim() ?? '';
    final nostrPubkey = miniAppPubkeyOf(data['nostrPubkey']);
    final amount = data['amount']?.toString();
    final encodedEvent = data['nostrEventIDEncode']?.toString() ?? '';

    String? aTag;
    String? eventId;

    try {
      final decodedData = _decodeNostrEvent(encodedEvent);
      eventId = decodedData['eventId'];
      aTag = decodedData['aTag'];
    } catch (_) {
      // Handle decoding errors gracefully
    }

    return {
      'address': address,
      'nostrPubkey': nostrPubkey,
      'amount': amount,
      'eventId': eventId,
      'aTag': aTag,
    };
  }

  Map<String, String?> _decodeNostrEvent(String encodedEvent) {
    String? aTag;
    String? eventId;

    if (encodedEvent.startsWith('note1')) {
      eventId = Nip19.decodeNote(encodedEvent);
    } else if (encodedEvent.startsWith('nevent1') ||
        encodedEvent.startsWith('naddr1')) {
      final nostrDecode = Nip19.decodeShareableEntity(encodedEvent);
      final hexCode = hex.decode(nostrDecode['special']);
      final author = nostrDecode['author'];
      final special = String.fromCharCodes(hexCode);
      final kind = nostrDecode['kind'];

      if (kind == EventKind.TEXT_NOTE) {
        eventId = special;
      } else {
        aTag = '$kind$author$special';
      }
    }

    return {'eventId': eventId, 'aTag': aTag};
  }

  void _showPaymentBottomSheet(
      BuildContext context, Map<String, dynamic> paymentData) {
    showAdaptiveModal(
      context,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      builder: (_) => SendZapsView(
        metadata: Metadata.empty().copyWith(
          pubkey: paymentData['nostrPubkey'],
          lud06: paymentData['address'],
          lud16: paymentData['address'],
        ),
        initialVal: paymentData['amount'] != null
            ? int.tryParse(paymentData['amount'])
            : null,
        onSuccess: (preimage, amount) => _sendPaymentResponse(preimage, true),
        onFailure: (message) => _sendPaymentResponse('', false),
        isZapSplit: false,
        isZap: false,
        zapSplits: const [],
        recipientAddress: paymentData['address'],
        eventId: paymentData['eventId'],
        aTag: paymentData['aTag'],
        lnbc: extractLnbc(
                    paymentData['address']?.toString().toLowerCase() ?? '') !=
                null
            ? paymentData['address']
            : null,
      ),
    );
  }

  void _sendPaymentResponse(String preimage, bool success) {
    final data = {
      'scope': 'sw-data',
      'kind': 'payment-response',
      'data': {
        'preimage': preimage,
        'status': success,
        'host_origin': '*',
      },
    };
    sendData(jsonEncode(data));
  }

  // ========================
  // EVENT SIGNING & PUBLISHING
  // ========================

  Future<void> _queueSignEvent(Object? data, {required bool shouldPublish}) {
    return _signQueue = _signQueue.then(
      (_) => _handleSignEvent(data, shouldPublish: shouldPublish),
    );
  }

  Future<void> _handleSignEvent(Object? data,
      {required bool shouldPublish}) async {
    final origin = _guard.origin;
    if (isClosed || _guard.isRevoked || origin == null) {
      return;
    }

    if (!canSign()) {
      _sendErrorResponse(gc.t.userCannotSignEvent);
      return;
    }

    final request = MiniAppSignRequest.parse(
      data: data,
      origin: origin,
      shouldPublish: shouldPublish,
    );
    if (request == null) {
      _sendErrorResponse(gc.t.invalidEvent);
      return;
    }

    try {
      final signer = currentSigner;
      final isApproved = await _checkSigningPermission(request);
      if (isClosed || _guard.isRevoked) {
        return;
      }
      if (!isApproved || !identical(signer, currentSigner)) {
        _sendErrorResponse(gc.t.eventCannotBeSigned);
        return;
      }

      await _processEventSigning(request, signer);
    } catch (e) {
      lg.i('Error signing event: $e');
      _sendErrorResponse(gc.t.invalidEvent);
    }
  }

  Future<bool> _checkSigningPermission(MiniAppSignRequest request) async {
    if (request.canSignAutomatically &&
        localDatabaseRepository.getAutomaticSigning()) {
      return true;
    }

    return onSignEvent.call(request);
  }

  Future<void> _processEventSigning(
      MiniAppSignRequest request, EventSigner? signer) async {
    final event = await Event.genEvent(
      content: request.content,
      kind: request.kind,
      tags: request.tags,
      signer: signer,
    );

    if (event == null) {
      _sendErrorResponse(gc.t.eventCannotBeSigned);
      return;
    }

    if (request.shouldPublish) {
      await _publishEvent(event);
    } else {
      _sendEventResponse(event);
    }
  }

  Future<void> _publishEvent(Event event) async {
    final isSuccessful = await NostrFunctionsRepository.sendEvent(
      event: event,
      setProgress: true,
      relays: currentUserRelayList.writes,
    );

    final status =
        isSuccessful ? EventStatus.success.name : EventStatus.error.name;

    final data = {
      'scope': 'sw-data',
      'kind': 'nostr-event',
      'data': {
        'event': event.toJson(),
        'status': status,
      },
    };

    sendData(jsonEncode(data));
  }

  void _sendEventResponse(Event event) {
    final data = {
      'scope': 'sw-data',
      'kind': 'nostr-event',
      'data': event.toJson(),
    };
    sendData(jsonEncode(data));
  }

  // ========================
  // CUSTOM DATA HANDLING
  // ========================

  void _handleCustomData(dynamic data) {
    onCustomDataAdded?.call(data?.toString() ?? '');
  }

  // ========================
  // UTILITY METHODS
  // ========================

  void _sendErrorResponse(String errorMessage) {
    final data = {
      'scope': 'sw-data',
      'kind': 'err-msg',
      'data': errorMessage,
    };
    sendData(jsonEncode(data));
  }

  Future<void> sendData(String data) async {
    final origin = _guard.origin;
    if (origin == null || _guard.isRevoked) {
      return;
    }

    try {
      final script = 'window.postMessage($data, ${jsonEncode(origin)});';
      await (_run?.call(script) ?? controller.runJavaScript(script));
    } catch (e) {
      lg.i('Error sending data to WebView: $e');
    }
  }

  void _emit(SmartWidgetAppState state) {
    if (!isClosed) {
      emit(state);
    }
  }
}
