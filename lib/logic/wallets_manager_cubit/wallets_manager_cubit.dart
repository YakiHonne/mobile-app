// ignore_for_file: avoid_dynamic_calls, constant_identifier_names, use_build_context_synchronously, prefer_foreach

import 'dart:async';
import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nostr_core_enhanced/models/metadata.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/nostr_core.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:url_launcher/url_launcher_string.dart';

import '../../common/common_regex.dart';
import '../../common/nostr_features/checked_invoice.dart';
import '../../common/nostr_features/event_queries.dart';
import '../../common/nostr_features/zap_split_amounts.dart';
import '../../models/app_models/diverse_functions.dart';
import '../../models/article_model.dart';
import '../../models/lightning_invoice_model.dart';
import '../../models/points_system_models.dart';
import '../../models/redeem_result.dart';
import '../../models/wallet_model.dart';
import '../../repositories/http_functions_repository.dart';
import '../../repositories/nostr_functions_repository.dart';
import '../../utils/app_cycle.dart';
import '../../utils/bot_toast_util.dart';
import '../../utils/global_keys.dart';
import '../../utils/utils.dart';
import '../../views/wallet_view/widgets/alby_removed_notice.dart';
import '../../views/wallet_view/widgets/export_wallets.dart';
import '../../views/widgets/modal_with_blur.dart';

import 'nwc_payment.dart';

part 'wallets_manager_state.dart';

class WalletsManagerCubit extends Cubit<WalletsManagerState>
    with WidgetsBindingObserver {
  WalletsManagerCubit() : super(WalletsManagerState.initial()) {
    _initializeSubscriptions();
  }

  // =============================================================================
  // CONSTANTS
  // =============================================================================

  static const String NWC_GET_BALANCE = 'get_balance';
  static const String NWC_PAY_INVOICE = 'pay_invoice';
  static const String NWC_LOOKUP_INVOICE = 'lookup_invoice';
  static const String NWC_MULTI_PAY_INVOICE = 'multi_pay_invoice';
  static const String NWC_TRANSACTIONS_LIST = 'list_transactions';
  static const String NWC_MAKE_INVOICE = 'make_invoice';
  static const String YAKIHONNE_NWC_LINK =
      'https://my.albyhub.com/apps/new?c=Yakihonne';

  // =============================================================================
  // PROPERTIES
  // =============================================================================

  late BuildContext mainContext;
  late StreamSubscription _sub;
  late StreamSubscription _userStatusStream;
  StreamSubscription? _appLifeCycle;

  Map<String, List<WalletModel>> globalWallets = <String, List<WalletModel>>{};
  List<ZapsToPoints> zapsToPoints = <ZapsToPoints>[];
  List<LightningInvoice> unprocessedInvoices = <LightningInvoice>[];
  Set<String> requests = <String>{};

  NostrCore wnc = NostrCore(db: nc.db, loadRemoteCache: false);
  Map<String, int> btcInFiat = {};
  DateTime? _btcRatesFetchedAt;
  Future<void>? _btcRatesRequest;
  int index = -1;
  final Map<String, int> _openRelays = {};
  final Map<String, Future<void>> _connecting = {};
  final Set<String> _checkedPayments = {};
  Timer? _pendingPaymentsTimer;
  bool _albyNoticeOpen = false;
  bool _albyNoticeReady = false;
  Timer? _albyNoticeTimer;

  static const Duration _btcRatesFreshness = Duration(minutes: 30);
  static const Duration _nwcWait = Duration(seconds: 20);
  static const Duration _nwcPaymentWait = Duration(seconds: 60);
  static const List<int> _pendingChecks = [5, 15, 30, 60, 120, 300];

  final AppLifecycleNotifier _appLifecycleNotifier = AppLifecycleNotifier();

  // =============================================================================
  // INITIALIZATION
  // =============================================================================

  void _initializeSubscriptions() {
    _userStatusStream = nostrRepository.currentSignerStream.listen((_) {
      if (!isClosed) {
        _emitRefresh();
      }
    });
  }

  Future<void> init() async {
    try {
      final results = await _loadStoredData();
      final stored = dropAlbyWallets(results.wallets);
      if (stored.owners.isNotEmpty) {
        await localDatabaseRepository.setAlbyRemovedOwners({
          ...localDatabaseRepository.getAlbyRemovedOwners(),
          ...stored.owners,
        }.toList());
        await localDatabaseRepository.setUserWallets(stored.wallets);
      }

      final wallets = await _parseWallets(stored.wallets);

      final selectedWalletId =
          _determineSelectedWallet(results.selectedWalletId, wallets);

      _updateStateAfterInit(
        wallets,
        selectedWalletId,
        results.defaultWallet,
        results.useDefaultWallet,
      );

      _requestBalanceForSelectedWallet(wallets[selectedWalletId]);
      watchPendingPayments();
    } catch (e) {
      _logError('Failed to initialize wallet cubit', e);
    }
  }

  Future<_LoadedData> _loadStoredData() async {
    final results = await Future.wait([
      localDatabaseRepository.getWallets(),
      localDatabaseRepository.getDefaultWallet(),
      localDatabaseRepository.getUseDefaultWallet(),
    ]);

    return _LoadedData(
      wallets: results[0] as String,
      defaultWallet: results[1] as String,
      useDefaultWallet: results[2] as bool,
      selectedWalletId: localDatabaseRepository.getSelectedWalletId(),
    );
  }

  Future<Map<String, WalletModel>> _parseWallets(
    String stringifiedWallets,
  ) async {
    final wallets = <String, WalletModel>{};

    if (stringifiedWallets.isEmpty) {
      return wallets;
    }

    try {
      final globalWalletsData = jsonDecode(stringifiedWallets) as Map;
      _updateGlobalWallets(globalWalletsData);

      final selectedWallets = globalWallets[currentSigner?.getPublicKey()];
      if (selectedWallets != null) {
        for (final wallet in selectedWallets) {
          wallets[wallet.id] = wallet;
        }
      }
    } catch (e) {
      _logError('Failed to parse wallets', e.runtimeType);
    }

    return wallets;
  }

  void _updateGlobalWallets(Map globalWalletsData) {
    for (final item in globalWalletsData.entries) {
      final entries = item.value;
      globalWallets[item.key] = [
        if (entries is List) ...entries.map(_parseStoredWallet).nonNulls,
      ];
    }
  }

  NostrWalletConnectModel? _parseStoredWallet(dynamic entry) {
    try {
      return NostrWalletConnectModel.fromMap(entry);
    } catch (_) {
      lg.i('Skipped a saved wallet that could not be read');
      return null;
    }
  }

  String _determineSelectedWallet(
      String selectedWalletId, Map<String, WalletModel> wallets) {
    if (wallets.containsKey(selectedWalletId)) {
      return selectedWalletId;
    }
    if (wallets.isEmpty) {
      return '';
    }

    final firstWalletId = wallets.keys.first;
    localDatabaseRepository.setSelectedWalletId(firstWalletId);
    return firstWalletId;
  }

  void _updateStateAfterInit(
    Map<String, WalletModel> wallets,
    String selectedWalletId,
    String defaultWallet,
    bool useDefaultWallet,
  ) {
    if (!isClosed) {
      emit(state.copyWith(
        selectedWalletId: selectedWalletId,
        wallets: wallets,
        defaultExternalWallet: defaultWallet,
        useDefaultWallet: useDefaultWallet,
      ));
    }
  }

  Future<void> _requestBalanceForSelectedWallet(
      WalletModel? selectedWallet) async {
    if (selectedWallet == null) {
      return;
    }

    if (selectedWallet is NostrWalletConnectModel) {
      await requestNwcBalance(selectedWallet);
    }
  }

  // =============================================================================
  // WALLET MANAGEMENT
  // =============================================================================

  Future<void> createWallet({
    required String name,
    required BuildContext context,
    required Function(String? reason) onNameFailure,
  }) async {
    final cancel = BotToastUtils.showLoading();

    try {
      final result = await HttpFunctionsRepository.createLightningWallet(name);
      final wallet = result.nwc;
      if (wallet != null) {
        await addNwc(wallet);
        if (!context.mounted) {
          return;
        }
        _showWalletCreatedSuccess(context);
        await _showExportWalletModal(context, wallet);
      } else if (!context.mounted) {
        return;
      } else if (result.nameRejected) {
        onNameFailure(result.reason);
      } else {
        BotToastUtils.showError(
          result.reason ?? context.t.errorCreatingWallet.capitalizeFirst(),
        );
      }
    } finally {
      cancel();
    }
  }

  void _showWalletCreatedSuccess(BuildContext context) {
    BotToastUtils.showSuccess(context.t.walletCreated.capitalizeFirst());
  }

  Future<void> _showExportWalletModal(
      BuildContext context, String wallet) async {
    await Future.delayed(const Duration(seconds: 1));
    if (!context.mounted) {
      return;
    }
    final walletDetails = Uri.parse(wallet);

    showBlurredModal(
      context: GlobalKeys.navigatorKey.currentState!.overlay!.context,
      isDismissable: false,
      view: ExportWalletOnCreation(
        wallet: NostrWalletConnectModel(
          id: '',
          kind: 0,
          lud16: walletDetails.queryParameters['lud16'] ?? '',
          connectionString: wallet,
          relays: walletDetails.queryParametersAll['relay'] ?? const [],
          secret: '',
          walletPubkey: '',
          permissions: const [],
        ),
      ),
    );
  }

  void verifyUri(String uri) {
    if (uri.isEmpty || !uri.contains('nostr+walletconnect')) {
      BotToastUtils.showError(
          mainContext.t.invalidPairingSecret.capitalizeFirst());
      return;
    }
    addNwc(uri);
  }

  Future<void> addNwc(String uri) async {
    try {
      final walletModel = _parseNwcUri(uri);
      if (walletModel != null) {
        BotToastUtils.showSuccess(
            mainContext.t.nwcInitialized.capitalizeFirst());
        addWalletAndSave(walletModel);
      }
    } catch (e) {
      _logError('Failed to add NWC wallet', e);
    }
  }

  NostrWalletConnectModel? _parseNwcUri(String uri) {
    try {
      final details = Uri.parse(uri);
      final walletPubKey = details.host;
      final relays = details.queryParametersAll['relay'] ?? <String>[];
      final secret = details.queryParameters['secret'] ?? '';
      String lud16 = details.queryParameters['lud16'] ?? '';

      if (relays.isEmpty || secret.isEmpty) {
        BotToastUtils.showError(
            mainContext.t.invalidPairingSecret.capitalizeFirst());
        return null;
      }

      if (lud16.isEmpty) {
        lud16 = _generateLud16FromWalletPubkey(walletPubKey, relays.first);
        if (lud16.isEmpty) {
          return null;
        }
      }

      return NostrWalletConnectModel(
        id: uuid.v4(),
        kind: NostrWalletConnectKind,
        connectionString: uri,
        relays: relays,
        secret: secret,
        walletPubkey: walletPubKey,
        lud16: lud16,
        permissions: const <String>[],
      );
    } catch (e) {
      _logError('Failed to parse NWC URI', e);
      return null;
    }
  }

  String _generateLud16FromWalletPubkey(String walletPubKey, String relay) {
    final p = walletPubKey.substring(
        walletPubKey.length - 10, walletPubKey.length - 1);
    final parts = relay.split('.');

    if (parts.length < 2) {
      BotToastUtils.showError(
          mainContext.t.invalidPairingSecret.capitalizeFirst());
      return '';
    }

    final mainDomain = '${parts[parts.length - 2]}.${parts.last}';
    return '$p-$mainDomain';
  }

  String getCurrencySymbol() {
    return currenciesSymbols[state.activeCurrency] ?? '';
  }

  void addWalletAndSave(WalletModel wallet) {
    final updatedWallets = Map<String, WalletModel>.from(state.wallets);
    updatedWallets[wallet.id] = wallet;

    _updateStateWithNewWallet(updatedWallets, wallet.id);
    _updateGlobalWalletsAndSave(updatedWallets);
    _requestBalanceForWallet(wallet);
  }

  void _updateStateWithNewWallet(
      Map<String, WalletModel> updatedWallets, String walletId) {
    if (!isClosed) {
      emit(state.copyWith(
        wallets: updatedWallets,
        selectedWalletId: walletId,
        shouldPopView: !state.shouldPopView,
      ));
    }
  }

  void _updateGlobalWalletsAndSave(Map<String, WalletModel> updatedWallets) {
    globalWallets[currentSigner!.getPublicKey()] =
        updatedWallets.values.toList();
    saveWalletsToSecureStorage();
  }

  void _requestBalanceForWallet(WalletModel wallet) {
    if (wallet is NostrWalletConnectModel) {
      requestNwcBalance(wallet);
    }
  }

  Future<void> setSelectedWallet(String walletId, Function() onSuccess) async {
    final wallet = state.wallets[walletId];
    if (wallet == null) {
      return;
    }

    _updateSelectedWalletState(walletId);
    requestBalance();
    saveWalletsToSecureStorage();
    onSuccess.call();
  }

  void _updateSelectedWalletState(String walletId) {
    if (!isClosed) {
      emit(state.copyWith(
        selectedWalletId: walletId,
        balance: -1,
        maxAmount: -1,
      ));
    }
  }

  Future<void> removeWallet(String walletId, Function() onSuccess) async {
    try {
      final updatedWallets = Map<String, WalletModel>.from(state.wallets);
      updatedWallets.remove(walletId);

      if (walletId == state.selectedWalletId) {
        await _handleSelectedWalletRemoval(updatedWallets);
      } else {
        _updateWalletsState(updatedWallets);
      }

      _updateGlobalWalletsAndSave(updatedWallets);
      onSuccess.call();
    } catch (e) {
      _logError('Failed to remove wallet', e);
    }
  }

  Future<void> _handleSelectedWalletRemoval(
      Map<String, WalletModel> updatedWallets) async {
    if (updatedWallets.isEmpty) {
      _resetWalletState();
    } else {
      final newSelectedWallet = updatedWallets.entries.first;
      _updateWalletsState(updatedWallets, newSelectedWallet.key);
      await _requestBalanceForSelectedWallet(newSelectedWallet.value);
    }
  }

  void clearWallets() {
    deleteWalletConfiguration();
    globalWallets.clear();
    saveWalletsToSecureStorage();
  }

  void deleteWalletConfiguration() {
    if (!isClosed) {
      emit(
        WalletsManagerState.initial().copyWith(
          refresh: !state.refresh,
        ),
      );
    }
  }

  void switchWallets() {
    final selectedWallets = globalWallets[currentSigner!.getPublicKey()];

    if (selectedWallets != null && selectedWallets.isNotEmpty) {
      final wallets = _convertWalletsToMap(selectedWallets);
      _updateWalletsState(wallets);
      setSelectedWallet(wallets.entries.first.key, () {});
    } else {
      _resetWalletStateAndSave();
    }

    _scheduleAlbyRemovedNotice();
  }

  void _scheduleAlbyRemovedNotice() {
    _albyNoticeTimer?.cancel();
    if (_albyNoticeReady) {
      _albyNoticeTimer = Timer(
        const Duration(seconds: 1),
        showAlbyRemovedNotice,
      );
    }
  }

  void showAlbyRemovedNotice() {
    _albyNoticeReady = true;
    final owner = currentSigner?.getPublicKey();
    final navigator = GlobalKeys.navigatorKey.currentState;
    final context = navigator?.overlay?.context;

    if (isClosed ||
        _albyNoticeOpen ||
        owner == null ||
        navigator == null ||
        context == null ||
        !localDatabaseRepository.getAlbyRemovedOwners().contains(owner)) {
      return;
    }

    if (navigator.canPop()) {
      _scheduleAlbyRemovedNotice();
      return;
    }

    final wallet = state.selectedWallet;

    _albyNoticeOpen = true;
    showBlurredModal(
      context: context,
      isDismissable: false,
      view: AlbyRemovedNotice(
        activeWallet: wallet == null
            ? ''
            : (wallet.lud16.isNotEmpty ? wallet.lud16 : 'NWC Wallet'),
        onSeen: () => localDatabaseRepository.setAlbyRemovedOwners(
          localDatabaseRepository.getAlbyRemovedOwners()..remove(owner),
        ),
        onClosed: () => _albyNoticeOpen = false,
      ),
    );
  }

  Map<String, WalletModel> _convertWalletsToMap(List<WalletModel> walletsList) {
    final wallets = <String, WalletModel>{};
    for (final wallet in walletsList) {
      wallets[wallet.id] = wallet;
    }
    return wallets;
  }

  void _resetWalletStateAndSave() {
    if (!isClosed) {
      emit(state.copyWith(
        wallets: <String, WalletModel>{},
        selectedWalletId: '',
        balance: 0,
        balanceInFiat: 0,
      ));
    }
    saveWalletsToSecureStorage();
  }

  // =============================================================================
  // WALLET UTILITIES
  // =============================================================================

  Map<String, List<NostrWalletConnectModel>> getUserWallets(
    bool currentUser, {
    String? pubkey,
  }) {
    if (canSign() && currentUser) {
      return {
        currentSigner!.getPublicKey(): List<NostrWalletConnectModel>.from(
          state.wallets.values.whereType<NostrWalletConnectModel>(),
        )
      };
    } else {
      final wallets = <String, List<NostrWalletConnectModel>>{};

      if (pubkey != null) {
        final w = globalWallets[pubkey];

        if (w != null) {
          wallets[pubkey] = List<NostrWalletConnectModel>.from(
            w.whereType<NostrWalletConnectModel>(),
          );
        }
      } else {
        for (final list in globalWallets.entries) {
          wallets[list.key] = List<NostrWalletConnectModel>.from(
            list.value.whereType<NostrWalletConnectModel>(),
          );
        }
      }

      return wallets;
    }
  }

  String? getCurrentWalletLightningAddress() {
    final wallet = state.wallets[state.selectedWalletId];
    return wallet?.lud16;
  }

  Future<void> linkWallet(WalletModel wallet) async {
    final lud16 = wallet.lud16;
    if (!emailRegExp.hasMatch(lud16)) {
      BotToastUtils.showError(mainContext.t.walletNotLinked.capitalizeFirst());
      return;
    }

    final lud06 = Zap.getLnurlFromLud16(lud16);
    if (lud06 == null) {
      BotToastUtils.showError(mainContext.t.walletNotLinked.capitalizeFirst());
      return;
    }

    final metadata = nostrRepository.currentMetadata.copyWith(
      lud16: lud16,
      lud06: lud06,
    );

    final kind0Event = await signMetadataUpdate(
      content: metadata.toJson(),
      signer: currentSigner,
    );

    if (kind0Event == null) {
      BotToastUtils.showError(
          mainContext.t.errorGeneratingEvent.capitalizeFirst());
      return;
    }

    final isSuccessful = await NostrFunctionsRepository.sendEvent(
      event: kind0Event,
      relays: currentUserRelayList.urls.toList(),
      setProgress: true,
    );

    if (isSuccessful) {
      BotToastUtils.showSuccess(mainContext.t.walletLinked.capitalizeFirst());
      nostrRepository.currentMetadata = metadata;
      nostrRepository.setCurrentSignerState(currentSigner);
      if (!isClosed) {
        _emitRefresh();
      }
      metadataCubit.saveMetadata(Metadata.fromEvent(kind0Event)!);
    } else {
      BotToastUtils.showError(
          mainContext.t.errorSendingEvent.capitalizeFirst());
    }
  }

  void setDefaultWallet(String defaultWallet) {
    if (!isClosed) {
      emit(state.copyWith(defaultExternalWallet: defaultWallet));
    }

    localDatabaseRepository.setDefaultWallet(defaultWallet);
  }

  void setUseDefaultWallet(bool useDefaultWallet) {
    if (!isClosed) {
      emit(state.copyWith(useDefaultWallet: useDefaultWallet));
    }

    localDatabaseRepository.setUseDefaultWallet(useDefaultWallet);
  }

  Future<void> launchUrl() async {
    try {
      launchUrlString(
        YAKIHONNE_NWC_LINK,
        mode: LaunchMode.externalApplication,
      );
    } catch (e) {
      _logError('Failed to launch URL', e);
    }
  }

  // =============================================================================
  // BALANCE & PRICING
  // =============================================================================

  void requestBalance() {
    final selectedWallet = state.wallets[state.selectedWalletId];
    if (selectedWallet != null) {
      _requestBalanceForWallet(selectedWallet);
    }
  }

  Future<void> requestNwcBalance(NostrWalletConnectModel wallet) async {
    try {
      final data = await performNwcAction(
        jsonEncode({'method': NWC_GET_BALANCE}),
        wallet,
      );

      if (_isValidBalanceResponse(data)) {
        _updateBalanceFromNwcResponse(data);
        getWalletBalanceInFiat();
      }
    } catch (e) {
      _logError('Failed to request NWC balance', e);
    }
  }

  bool _isValidBalanceResponse(Map<String, dynamic> data) {
    return data['result'] != null && data['result_type'] == NWC_GET_BALANCE;
  }

  void _updateBalanceFromNwcResponse(Map<String, dynamic> data) {
    if (!isClosed) {
      emit(state.copyWith(
        balance: (data['result']['balance'] / 1000 as num).toInt(),
        maxAmount: data['result']['max_amount'] != null
            ? (((data['result']['max_amount']) / 1000) as num).toInt()
            : 0,
        refresh: !state.refresh,
      ));
    }
  }

  void setActiveFiat(String fiat) {
    if (!isClosed) {
      emit(state.copyWith(activeCurrency: fiat));
    }

    localDatabaseRepository.setActiveCurrency(fiat);
    getSatsToFiat();
  }

  void getWalletBalanceInFiat() {
    if (state.balance == -1) {
      _updateFiatBalance(-1);
    } else if (state.balance == 0) {
      _updateFiatBalance(0);
    } else {
      getSatsToFiat();
    }
  }

  void _updateFiatBalance(double fiatBalance) {
    if (!isClosed) {
      emit(state.copyWith(balanceInFiat: fiatBalance));
    }
  }

  Future<void> ensureBtcInFiat() async {
    final fetchedAt = _btcRatesFetchedAt;
    if (btcInFiat.isNotEmpty &&
        fetchedAt != null &&
        DateTime.now().difference(fetchedAt) < _btcRatesFreshness) {
      return;
    }

    await _fetchBtcInFiat();
  }

  Future<void> getBtcInFiat() async {
    await _fetchBtcInFiat(forceRefresh: true);
  }

  Future<void> _fetchBtcInFiat({bool forceRefresh = false}) async {
    if (!forceRefresh) {
      final fetchedAt = _btcRatesFetchedAt;
      if (btcInFiat.isNotEmpty &&
          fetchedAt != null &&
          DateTime.now().difference(fetchedAt) < _btcRatesFreshness) {
        return;
      }
    }

    final inFlightRequest = _btcRatesRequest;
    if (inFlightRequest != null) {
      await inFlightRequest;
      return;
    }

    final request = _loadBtcInFiat();
    _btcRatesRequest = request;
    try {
      await request;
    } finally {
      if (identical(_btcRatesRequest, request)) {
        _btcRatesRequest = null;
      }
    }
  }

  Future<void> _loadBtcInFiat() async {
    try {
      final res = await HttpFunctionsRepository.get(
        'https://api.coingecko.com/api/v3/simple/price?ids=bitcoin&vs_currencies=${currencies.keys.join(',')}',
      );

      if (res != null) {
        final data = res['bitcoin'];
        final updatedRates = Map<String, int>.from(btcInFiat);
        for (final f in currencies.keys) {
          final rate = data[f];
          if (rate != null) {
            updatedRates[f] = num.parse(rate.toString()).toInt();
          } else {
            updatedRates.putIfAbsent(f, () => -1);
          }
        }

        btcInFiat = updatedRates;
        _btcRatesFetchedAt = DateTime.now();
        if (!isClosed) {
          _emitRefresh();
        }
        await getSatsToFiat();
      }
    } catch (e) {
      _logError('Failed to get BTC price', e);
    }
  }

  double getBtcInFiatFromAmount(int amount) {
    final current = btcInFiat[state.activeCurrency];
    if (current == null || current <= 0) {
      return -1;
    } else {
      final availableBTC = amount / 100000000;
      return availableBTC * current;
    }
  }

  double getFiatInBtcFromAmount(int amount) {
    final current = btcInFiat[state.activeCurrency];
    if (current == null || current <= 0) {
      return -1;
    } else {
      final availableBTC = amount * 100000000;
      return availableBTC / current;
    }
  }

  Future<void> getSatsToFiat() async {
    final current = btcInFiat[state.activeCurrency];
    if (state.balance < 0 || current == null || current <= 0) {
      _updateFiatBalance(-1);
    } else {
      final availableBTC = state.balance / 100000000;
      _updateFiatBalance(availableBTC * current);
    }
  }

  // =============================================================================
  // TRANSACTIONS
  // =============================================================================

  Future<void> getTransactions({bool isAdding = false}) async {
    if (state.selectedWalletId.isEmpty) {
      return;
    }

    _setTransactionLoadingState(isAdding);

    final selectedWallet = state.wallets[state.selectedWalletId];

    if (selectedWallet is NostrWalletConnectModel) {
      await _getNwcTransactions(selectedWallet, isAdding);
    } else {
      _handleTransactionError();
    }
  }

  void _setTransactionLoadingState(bool isAdding) {
    if (!isClosed) {
      emit(
        state.copyWith(
          transactionsState:
              isAdding ? UpdatingState.progress : UpdatingState.success,
          isLoadingTransactions: !isAdding,
          transactions: isAdding ? null : <WalletTransactionModel>[],
        ),
      );
    }
  }

  Future<void> _getNwcTransactions(
      NostrWalletConnectModel wallet, bool isAdding) async {
    int? last;

    if (isAdding) {
      last = state.transactions.isNotEmpty
          ? state.transactions.last.createdAt.toSecondsSinceEpoch() - 1
          : null;
    }

    final data = await performNwcAction(
      jsonEncode({
        'method': NWC_TRANSACTIONS_LIST,
        'params': {
          'limit': 10,
          if (last != null) 'until': last,
        }
      }),
      wallet,
    );

    if (data['result'] != null &&
        ((data['result']['transactions'] as List?)?.isNotEmpty ?? false) &&
        data['result_type'] == NWC_TRANSACTIONS_LIST) {
      final transactions = getNwcWalletTransactions(
        data['result']['transactions'],
      );

      _updateTransactionsState(transactions, isAdding);
    } else {
      _updateTransactionsState([], isAdding);
    }
  }

  void _updateTransactionsState(
    List<WalletTransactionModel> transactions,
    bool isAdding,
  ) {
    List<WalletTransactionModel> tList = [];

    if (isAdding) {
      final previousTransactions = List<WalletTransactionModel>.from(
        state.transactions,
      );

      tList = [...previousTransactions, ...transactions];
    } else {
      tList = transactions;
    }

    if (!isClosed) {
      emit(state.copyWith(
        transactions: tList,
        isLoadingTransactions: false,
        transactionsState:
            transactions.isEmpty ? UpdatingState.idle : UpdatingState.success,
      ));
    }
  }

  void _handleTransactionError() {
    BotToastUtils.showError(mainContext.t.errorUsingWallet.capitalizeFirst());
    if (!isClosed) {
      emit(
        state.copyWith(
          transactionsState: UpdatingState.idle,
          isLoadingTransactions: false,
          transactions: [],
        ),
      );
    }
  }

  List<WalletTransactionModel> getNwcWalletTransactions(List transactionsData) {
    // Implementation depends on your WalletTransactionModel structure
    // This is a placeholder that should be implemented based on your model
    return transactionsData
        .map((data) => WalletTransactionModel.fromNwcMap(data))
        .toList();
  }

  // =============================================================================
  // PAYMENTS & ZAPS
  // =============================================================================

  Future<void> sendUsingLightningAddress({
    required String lightningAddress,
    required int sats,
    required String message,
    required Function() onSuccess,
    Function(String)? onFailure,
    Function(String)? onPending,
    String? eventId,
    String? aTag,
    Metadata? user,
    bool? removeSuccess,
  }) async {
    if (sats == 0 ||
        (!lightningAddress.contains('@') &&
            !lightningAddress.startsWith('lnurl'))) {
      BotToastUtils.showError(mainContext.t.submitValidData.capitalizeFirst());
      return;
    }

    final destination = await wnc.db.loadUserRelayList(user?.pubkey ?? '');
    final relays = <String>[
      ...(destination?.reads ?? <String>[]),
      ...currentUserRelayList.reads
    ];

    if (!isClosed) {
      emit(state.copyWith(isLoading: true));
    }

    final invoice = await genCheckedInvoice(
      sats,
      user != null
          ? user.copyWith(
              lud16: lightningAddress,
              lud06: lightningAddress,
            )
          : Metadata.empty().copyWith(
              lud16: lightningAddress,
              lud06: lightningAddress,
            ),
      currentSigner!,
      relays,
      comment: message.isEmpty ? null : message,
      removeNostrEvent: user == null,
      aTag: aTag,
      eventId: eventId,
    );

    if (invoice == null) {
      BotToastUtils.showError(
        mainContext.t.errorGeneratingInvoice.capitalizeFirst(),
      );

      if (!isClosed) {
        emit(state.copyWith(isLoading: false));
      }
    } else {
      sendUsingInvoice(
        invoice: invoice,
        onSuccess: onSuccess,
        removeSuccess: removeSuccess,
        user: user,
        onFailure: onFailure,
        onPending: onPending,
      );
    }
  }

  Future<void> sendUsingInvoice({
    required MapEntry<String, Event?> invoice,
    required Function() onSuccess,
    Metadata? user,
    bool? removeSuccess,
    Function(String)? onFailure,
    Function(String)? onPending,
    Map<String, dynamic>? followUp,
    Function(bool)? onFinished,
    bool useDefaultWallet = false,
    String? walletId,
  }) async {
    if (invoiceMillisats(invoice.key) == null) {
      final message = mainContext.t.submitValidInvoice.capitalizeFirst();
      _handlePaymentFailure(onFailure, message);
      return;
    }

    _setPaymentLoadingState();

    if (useDefaultWallet) {
      final isSuccess = await ZapAction.forwardInvoice(
        invoice: invoice.key,
        specifiedWallet: wallets[state.defaultExternalWallet]!['deeplink']!,
      );

      if (!isSuccess) {
        onFailure?.call(
          mainContext.t.unreachableExternalWallet.capitalizeFirst(),
        );
      } else {
        onFinished?.call(isSuccess);
      }
    } else {
      final wallet = state.wallets[walletId ?? state.selectedWalletId];

      if (wallet is NostrWalletConnectModel) {
        await _processNwcPayment(
          wallet,
          invoice,
          onSuccess,
          onFailure,
          onPending,
          followUp,
          removeSuccess,
        );
      } else {
        final message = mainContext.t.errorUsingWallet.capitalizeFirst();
        _handlePaymentFailure(onFailure, message);
      }
    }

    _setPaymentLoadingState(false);
  }

  void _setPaymentLoadingState([bool loading = true]) {
    if (!isClosed) {
      emit(state.copyWith(isLoading: loading));
    }
  }

  Future<void> _processNwcPayment(
    NostrWalletConnectModel wallet,
    MapEntry<String, Event?> invoice,
    Function() onSuccess,
    Function(String)? onFailure,
    Function(String)? onPending,
    Map<String, dynamic>? followUp,
    bool? removeSuccess,
  ) async {
    final ev = invoice.value;
    final payment = await payNwcInvoice(
      invoice.key,
      wallet,
      metadata: ev == null
          ? null
          : {
              'comment': ev.content,
              'zap_request': ev.toJson(),
            },
      followUp: followUp,
    );

    if (payment.status == NwcPaymentStatus.pending) {
      _handlePaymentPending(onPending);
    } else if (payment.status == NwcPaymentStatus.paid) {
      if (removeSuccess == null) {
        BotToastUtils.showSuccess(
            mainContext.t.paymentSucceeded.capitalizeFirst());
      }
      onSuccess.call();
      requestBalance();
    } else {
      final message = mainContext.t.paymentFailedInvoice.capitalizeFirst();
      _handlePaymentFailure(onFailure, message);
    }
  }

  void _handlePaymentFailure(Function(String)? onFailure, String message) {
    if (onFailure != null) {
      onFailure.call(message);
    } else {
      BotToastUtils.showError(message);
    }
  }

  void _handlePaymentPending(Function(String)? onPending) {
    final message = mainContext.t.paymentPendingDesc;
    if (onPending != null) {
      onPending.call(message);
    } else {
      BotToastUtils.showWarning(message);
    }
  }

  Future<void> payInvoiceAndGetPreimage({
    required String invoice,
    required Function(String) onSuccess,
    Function(String)? onFailure,
    Function(String)? onPending,
    Map<String, dynamic>? followUp,
    bool useDefaultWallet = false,
  }) async {
    if (invoiceMillisats(invoice) == null) {
      final message = mainContext.t.submitValidInvoice.capitalizeFirst();
      _handlePaymentFailure(onFailure, message);
      return;
    }

    if (state.selectedWalletId.isEmpty) {
      final message = mainContext.t.errorUsingWallet.capitalizeFirst();
      _handlePaymentFailure(onFailure, message);
      return;
    }

    _setPaymentLoadingState();

    if (useDefaultWallet) {
      final isSuccess = await ZapAction.forwardInvoice(
        invoice: invoice,
        specifiedWallet: wallets[state.defaultExternalWallet]!['deeplink']!,
      );

      if (!isSuccess) {
        onFailure?.call(
          mainContext.t.unreachableExternalWallet.capitalizeFirst(),
        );
      } else {
        onSuccess.call('');
      }
    } else {
      final selectedWallet = state.wallets[state.selectedWalletId];

      if (selectedWallet is NostrWalletConnectModel) {
        final payment = await payNwcInvoice(
          invoice,
          selectedWallet,
          followUp: followUp,
        );

        if (payment.status == NwcPaymentStatus.pending) {
          _handlePaymentPending(onPending);
        } else if (payment.status == NwcPaymentStatus.paid) {
          onSuccess.call(payment.preimage);
          requestBalance();
        } else {
          final message = mainContext.t.paymentFailedInvoice.capitalizeFirst();
          _handlePaymentFailure(onFailure, message);
        }
      } else {
        final message = mainContext.t.errorUsingWallet.capitalizeFirst();
        _handlePaymentFailure(onFailure, message);
      }
    }

    _setPaymentLoadingState(false);
  }

  // =============================================================================
  // ZAP SPLITS & INVOICE GENERATION
  // =============================================================================

  void resetInvoice() {
    _appLifeCycle?.cancel();
    _appLifeCycle = null;
    index = -1;
    zapsToPoints.clear();

    if (!isClosed) {
      emit(
        state.copyWith(
          lnurl: '',
          isLnurlAvailable: false,
          areInvoicesAvailable: false,
          selectedIndex: -1,
          confirmPayment: false,
          invoices: <String, String?>{},
          isLoading: false,
        ),
      );
    }
  }

  Future<void> getInvoices({
    required num currentZapValue,
    required List<ZapSplit> zapSplits,
    required String comment,
    String? eventId,
    String? aTag,
    Function(String)? onFailure,
  }) async {
    try {
      _setInvoiceLoadingState();
      zapsToPoints.clear();

      final amounts = zapSplitAmounts(currentZapValue, zapSplits);
      final paid = [
        for (int i = 0; i < zapSplits.length; i++)
          if (amounts[i] > 0) (pubkey: zapSplits[i].pubkey, sats: amounts[i]),
      ];

      final futures = paid.map((e) async {
        final satsAmount = e.sats;
        final metadata = await metadataCubit.getCachedMetadata(e.pubkey) ??
            Metadata.empty().copyWith(pubkey: e.pubkey);

        zapsToPoints.add(ZapsToPoints(
          pubkey: metadata.pubkey,
          actionTimeStamp: currentUnixTimestampSeconds(),
          sats: satsAmount,
          eventId: eventId,
        ));

        final destination = await wnc.db.loadUserRelayList(metadata.pubkey);
        final List<String> relays = <String>[
          ...(destination?.reads ?? <String>[]),
          ...currentUserRelayList.reads
        ];

        return genCheckedInvoice(
          satsAmount,
          metadata,
          currentSigner!,
          relays,
          eventId: eventId,
          aTag: aTag,
          comment: comment.isEmpty ? null : comment,
        );
      }).toList();

      final res = await Future.wait(futures);

      final Map<String, String?> invoices = <String, String?>{};

      for (int i = 0; i < paid.length; i++) {
        invoices[paid[i].pubkey] = res[i]?.key;
      }

      _updateInvoicesState(invoices, currentZapValue, onFailure);
    } catch (e) {
      onFailure?.call(
        mainContext.t.errorGeneratingInvoice.capitalizeFirst(),
      );
    }
  }

  void _setInvoiceLoadingState() {
    if (!isClosed) {
      emit(state.copyWith(isLoading: true));
    }
  }

  void _updateInvoicesState(
    Map<String, String?> invoices,
    num currentZapValue,
    Function(String)? onFailure,
  ) {
    final areInvoicesAvailable = invoices.values.any(
      (invoice) => invoice != null,
    );

    if (!isClosed) {
      emit(
        state.copyWith(
          isLoading: false,
          areInvoicesAvailable: areInvoicesAvailable,
          invoices: areInvoicesAvailable ? invoices : const {},
          toBeZappedValue: currentZapValue,
        ),
      );
    }

    if (!areInvoicesAvailable) {
      onFailure?.call(
        mainContext.t.errorGeneratingInvoice.capitalizeFirst(),
      );
    }
  }

  void handleWalletZapSplit({
    required Function() onFinished,
    Function(String)? onSuccess,
    Function(String)? onFailure,
    Function(String)? onPending,
    bool useDefaultWallet = false,
  }) {
    if (state.selectedWalletId.isNotEmpty && !useDefaultWallet) {
      final selectedWallet = state.wallets[state.selectedWalletId];

      if (selectedWallet != null) {
        if (!_validateZapAmount()) {
          return;
        }

        handleInternalWalletZapSplit(
          onFailure: onFailure,
          onPending: onPending,
          onSuccess: onSuccess,
          walletModel: selectedWallet,
        );
      } else {
        onFailure?.call(
          mainContext.t.errorUsingWallet.capitalizeFirst(),
        );
      }
    } else {
      index = 0;
      handleExternalWalletZapSplit(
        onFinished: onFinished,
        onFailure: onFailure,
      );
    }
  }

  bool _validateZapAmount() {
    if (state.balance > 0 && state.toBeZappedValue > (state.balance)) {
      BotToastUtils.showError(mainContext.t.notEnoughBalance.capitalizeFirst());
      return false;
    }

    if (state.maxAmount > 0 && state.toBeZappedValue > state.maxAmount) {
      BotToastUtils.showError(
          mainContext.t.paymentSurpassMax.capitalizeFirst());
      return false;
    }

    return true;
  }

  Future<void> handleInternalWalletZapSplit({
    Function(String)? onSuccess,
    Function(String)? onFailure,
    Function(String)? onPending,
    required WalletModel walletModel,
  }) async {
    _setZapSplitLoadingState();

    final invoices = state.invoices.values.toList();
    final payments = <NwcPayment>[];

    if (walletModel is NostrWalletConnectModel) {
      await _processNwcZapSplit(invoices, walletModel, payments);
    }

    _handleZapSplitResults(
      payments,
      invoices,
      onSuccess: onSuccess,
      onFailure: onFailure,
      onPending: onPending,
    );

    _setZapSplitLoadingState(false);
  }

  void _setZapSplitLoadingState([bool loading = true]) {
    if (!isClosed) {
      emit(state.copyWith(isLoading: loading));
    }
  }

  Future<void> _processNwcZapSplit(
    List<String?> invoices,
    NostrWalletConnectModel walletModel,
    List<NwcPayment> payments,
  ) async {
    for (int i = 0; i < invoices.length; i++) {
      final String? invoice = invoices[i];

      if (!StringUtil.isBlank(invoice)) {
        payments.add(await payNwcInvoice(invoice!, walletModel));
      }
    }
  }

  void _handleZapSplitResults(
    List<NwcPayment> payments,
    List<String?> invoices, {
    Function(String)? onSuccess,
    Function(String)? onFailure,
    Function(String)? onPending,
  }) {
    if (payments.isNotEmpty) {
      final paidInvoices =
          payments.where((e) => e.status == NwcPaymentStatus.paid).length;

      if (payments.any((e) => e.status == NwcPaymentStatus.pending)) {
        if (paidInvoices > 0) {
          pointsManagementCubit.checkZapsToPoints(zapsToPoints: zapsToPoints);
        }
        _handlePaymentPending(onPending);
        return;
      }

      _showZapSplitResult(
        paidInvoices,
        invoices.length,
        paidInvoices > 0,
        onSuccess: onSuccess,
        onFailure: onFailure,
      );
    } else {
      onFailure?.call(
        mainContext.t.errorZappingUsers.capitalizeFirst(),
      );
    }
  }

  void _showZapSplitResult(
    int paidInvoices,
    int totalInvoices,
    bool partiallyBeenZapped, {
    Function(String)? onSuccess,
    Function(String)? onFailure,
  }) {
    if (paidInvoices == totalInvoices) {
      onSuccess?.call(mainContext.t.allUsersZapped.capitalizeFirst());
      pointsManagementCubit.checkZapsToPoints(zapsToPoints: zapsToPoints);
    } else if (partiallyBeenZapped) {
      onSuccess?.call(mainContext.t.partialUsersZapped.capitalizeFirst());
      pointsManagementCubit.checkZapsToPoints(zapsToPoints: zapsToPoints);
    } else {
      onFailure?.call(mainContext.t.noUserZapped.capitalizeFirst());
    }
  }

  void handleExternalWalletZapSplit({
    required Function() onFinished,
    Function(String)? onFailure,
  }) {
    _setZapSplitLoadingState();

    final List<String?> invoices = state.invoices.values.toList();
    for (int i = 0; i < invoices.length; i++) {
      if (!StringUtil.isBlank(invoices[i])) {
        index = i;
        break;
      }
    }

    if (index == -1) {
      onFailure?.call(
        mainContext.t.noInvoiceAvailable.capitalizeFirst(),
      );

      _setZapSplitLoadingState(false);
      return;
    }

    pointsManagementCubit.checkZapsToPoints(zapsToPoints: zapsToPoints);

    ZapAction.handleExternalZap(
      invoices[index],
      specifiedWallet: wallets[state.defaultExternalWallet]!['deeplink'],
    );

    _setupExternalZapSplitLifecycleListener(invoices, onFinished);
  }

  void _setupExternalZapSplitLifecycleListener(
    List<String?> invoices,
    Function() onFinished,
  ) {
    _appLifeCycle = _appLifecycleNotifier.lifecycleStream.listen(
      (AppLifecycleState appState) {
        if (appState == AppLifecycleState.resumed) {
          if (index == (invoices.length - 1)) {
            _cleanupExternalZap();
            BotToastUtils.showSuccess(
              mainContext.t.processCompleted.capitalizeFirst(),
            );
            onFinished.call();
            return;
          } else {
            _processNextExternalZap(invoices);
          }
        }
      },
    );
  }

  void _cleanupExternalZap() {
    index = -1;
    _appLifeCycle?.cancel();
    _appLifeCycle = null;
    _setZapSplitLoadingState(false);
  }

  void _processNextExternalZap(List<String?> invoices) {
    for (int i = index + 1; i < invoices.length; i++) {
      index = i;
      if (!StringUtil.isBlank(invoices[i])) {
        ZapAction.handleExternalZap(
          invoices[index],
          specifiedWallet: wallets[state.defaultExternalWallet]!['deeplink'],
        );
        return;
      }
    }
  }

  // =============================================================================
  // INDIVIDUAL ZAP HANDLING
  // =============================================================================

  Future<void> handleWalletZapWithExternalInvoice({
    required String invoice,
    Function()? onSuccess,
  }) async {
    if (state.selectedWalletId.isNotEmpty) {
      final WalletModel? selectedWallet = state.wallets[state.selectedWalletId];

      if (selectedWallet != null) {
        await _processExternalInvoicePayment(
          selectedWallet,
          invoice,
          onSuccess,
        );
      } else {
        BotToastUtils.showError(
          mainContext.t.errorUsingWallet.capitalizeFirst(),
        );
      }
    } else {
      await _handleExternalWalletInvoicePayment(invoice);
    }
  }

  Future<void> _processExternalInvoicePayment(
    WalletModel selectedWallet,
    String invoice,
    Function()? onSuccess,
  ) async {
    final cancel = BotToastUtils.showLoading();

    try {
      if (selectedWallet is NostrWalletConnectModel) {
        await _processNwcExternalInvoice(selectedWallet, invoice, onSuccess);
      } else {
        BotToastUtils.showError(
          mainContext.t.errorUsingWallet.capitalizeFirst(),
        );
      }
    } finally {
      cancel.call();
    }
  }

  Future<void> _processNwcExternalInvoice(
    NostrWalletConnectModel wallet,
    String invoice,
    Function()? onSuccess,
  ) async {
    final payment = await payNwcInvoice(invoice, wallet);

    if (payment.status == NwcPaymentStatus.pending) {
      _handlePaymentPending(null);
    } else if (payment.status == NwcPaymentStatus.paid) {
      onSuccess?.call();
      BotToastUtils.showSuccess(mainContext.t.invoicePaid.capitalizeFirst());
    } else {
      BotToastUtils.showError(
          mainContext.t.errorPayingInvoice.capitalizeFirst());
    }
  }

  Future<void> _handleExternalWalletInvoicePayment(String invoice) async {
    try {
      await ZapAction.handleExternalZap(
        invoice,
        specifiedWallet: wallets[state.defaultExternalWallet]!['deeplink'],
      );
    } catch (_) {
      BotToastUtils.showError(
          mainContext.t.errorUsingExternalWallet.capitalizeFirst());
    }
  }

  void handleWalletZap({
    required num sats,
    required Metadata user,
    required String comment,
    required Function(String) onFailure,
    required Function(String) onSuccess,
    required Function(bool) onFinished,
    Function(String)? onPending,
    String? eventId,
    String? aTag,
    String? pollOption,
    String? invoice,
    bool useExternalWallet = false,
    List<List<String>>? extraTags,
    bool? removeNostrEvent,
    List<String> receiptRelays = const [],
  }) {
    if (state.selectedWalletId.isNotEmpty && !useExternalWallet) {
      final selectedWallet = state.wallets[state.selectedWalletId];
      if (selectedWallet != null) {
        if (!_validateSingleZapAmount(sats, onFailure)) {
          return;
        }

        handleInternalWalletZap(
          sats: sats,
          user: user,
          comment: comment,
          eventId: eventId,
          aTag: aTag,
          onFailure: onFailure,
          onSuccess: onSuccess,
          onPending: onPending ??
              (message) {
                BotToastUtils.showWarning(message);
                onFinished(false);
              },
          walletModel: selectedWallet,
          pollOption: pollOption,
          extraTags: extraTags,
          receiptRelays: receiptRelays,
          removeNostrEvent: removeNostrEvent,
        );
      } else {
        onFailure.call(mainContext.t.errorUsingWallet.capitalizeFirst());
      }
    } else {
      handleExternalWalletZap(
        sats: sats,
        user: user,
        comment: comment,
        eventId: eventId,
        aTag: aTag,
        onFailure: onFailure,
        onFinished: onFinished,
        pollOption: pollOption,
        extraTags: extraTags,
        receiptRelays: receiptRelays,
        removeNostrEvent: removeNostrEvent,
      );
    }
  }

  bool _validateSingleZapAmount(num sats, Function(String) onFailure) {
    if (sats > (state.balance)) {
      onFailure.call(mainContext.t.notEnoughBalance.capitalizeFirst());
      return false;
    }

    if (state.maxAmount != 0 && sats > state.maxAmount) {
      onFailure.call(mainContext.t.paymentSurpassMax.capitalizeFirst());
      return false;
    }

    return true;
  }

  Future<void> handleInternalWalletZap({
    required num sats,
    required Metadata user,
    required String comment,
    required WalletModel walletModel,
    required Function(String) onFailure,
    required Function(String) onSuccess,
    Function(String)? onPending,
    String? eventId,
    String? aTag,
    String? pollOption,
    String? externalInvoice,
    List<List<String>>? extraTags,
    bool? removeNostrEvent,
    List<String> receiptRelays = const [],
  }) async {
    _setZapLoadingState();

    final destination = await wnc.db.loadUserRelayList(user.pubkey);
    final relays = <String>{
      ...(destination?.reads ?? <String>[]),
      ...currentUserRelayList.urls,
      ...mandatoryRelays,
      ...receiptRelays,
    }.toList();
    lg.i(relays);
    final invoice =
        (externalInvoice != null ? MapEntry(externalInvoice, null) : null) ??
            await genCheckedInvoice(
              sats,
              user,
              currentSigner!,
              relays,
              comment: comment.isEmpty ? null : comment,
              eventId: eventId,
              aTag: aTag,
              removeNostrEvent: removeNostrEvent,
              pollOption: pollOption,
              extraTags: extraTags,
            );

    if (invoice != null) {
      if (walletModel is NostrWalletConnectModel) {
        await _processNwcZap(
          walletModel,
          invoice,
          sats,
          onSuccess,
          onFailure,
          onPending,
        );
      } else {
        onFailure.call(mainContext.t.errorUsingWallet.capitalizeFirst());
      }
    } else {
      onFailure.call(mainContext.t.errorGeneratingInvoice.capitalizeFirst());
    }

    _setZapLoadingState(false);
  }

  void _setZapLoadingState([bool loading = true]) {
    if (!isClosed) {
      emit(state.copyWith(isLoading: loading));
    }
  }

  Future<void> _processNwcZap(
    NostrWalletConnectModel walletModel,
    MapEntry<String, Event?> invoice,
    num sats,
    Function(String) onSuccess,
    Function(String) onFailure,
    Function(String)? onPending,
  ) async {
    final payment = await payNwcInvoice(invoice.key, walletModel);

    if (payment.status == NwcPaymentStatus.pending) {
      _handlePaymentPending(onPending);
    } else if (payment.status == NwcPaymentStatus.paid) {
      pointsManagementCubit.sendZapsPoints(sats);
      requestBalance();
      onSuccess.call(invoice.key.toLowerCase());
    } else {
      onFailure.call(
        payment.message ?? mainContext.t.errorSendingSats.capitalizeFirst(),
      );
    }
  }

  Future<void> handleExternalWalletZap({
    required num sats,
    required Metadata user,
    required String comment,
    required Function(String) onFailure,
    required Function(bool) onFinished,
    String? eventId,
    String? aTag,
    String? pollOption,
    String? externalInvoice,
    List<List<String>>? extraTags,
    bool? removeNostrEvent,
    List<String> receiptRelays = const [],
  }) async {
    if (state.defaultExternalWallet.isEmpty) {
      onFailure.call(mainContext.t.selectDefaultWallet.capitalizeFirst());
      return;
    }

    _setZapLoadingState();

    final wallet = wallets[state.defaultExternalWallet]!['deeplink']!;
    final invoice = (await genCheckedInvoice(
      sats,
      user,
      currentSigner!,
      {...currentUserRelayList.reads, ...mandatoryRelays, ...receiptRelays}
          .toList(),
      comment: comment.isEmpty ? null : comment,
      eventId: eventId,
      aTag: aTag,
      pollOption: pollOption,
      extraTags: extraTags,
      removeNostrEvent: removeNostrEvent,
    ))
        ?.key;

    if (invoice == null) {
      _setZapLoadingState(false);
      onFailure.call(mainContext.t.errorGeneratingInvoice.capitalizeFirst());
      return;
    }

    bool isSuccessful = false;
    try {
      isSuccessful = await ZapAction.forwardInvoice(
        invoice: invoice,
        specifiedWallet: wallet,
      );
    } catch (e) {
      lg.i('Error opening the external wallet: $e');
    }

    _setZapLoadingState(false);

    if (!isSuccessful) {
      onFailure.call(
        mainContext.t.unreachableExternalWallet.capitalizeFirst(),
      );
      return;
    }

    if (!isClosed) {
      emit(state.copyWith(confirmPayment: true));
    }

    unprocessedInvoices.add(
      LightningInvoice(
        id: uuid.v4(),
        invoice: invoice,
        paymentHash: invoice.hashCode.toString(),
        amountSats: sats.toInt(),
        recipientPubkey: user.pubkey,
        eventId: eventId,
        aTag: aTag,
        comment: comment.isEmpty ? null : comment,
        createdAt: DateTime.now(),
        currentPubkey: currentSigner?.getPublicKey() ?? '',
      ),
    );
    onFinished.call(true);
  }

  Future<void> processUnprocessedInvoices() async {
    await Future.delayed(const Duration(seconds: 2));
    if (unprocessedInvoices.isNotEmpty) {
      final invoicesToProcess = List<LightningInvoice>.from(
        unprocessedInvoices,
      );

      for (final invoice in invoicesToProcess) {
        _processUnprocessedInvoice(invoice);
      }
    }
  }

  Future<void> _processUnprocessedInvoice(LightningInvoice invoice) async {
    final id = invoice.eventId ?? invoice.aTag ?? '';

    final ev = await fetchZapReceiptInBackground(
      eventId: id,
      receiverPubkey: invoice.recipientPubkey,
      isIdentifier: invoice.aTag != null,
    );

    if (ev != null) {
      final zap = invoice.toSubmitZap();

      if (zap != null) {
        notesEventsCubit.addEventRelatedData(
          event: ev,
          replyNoteId: zap.key,
        );
      }

      pointsManagementCubit.checkZapsToPoints(
        zapsToPoints: <ZapsToPoints>[
          ZapsToPoints(
            pubkey: invoice.currentPubkey,
            actionTimeStamp: currentUnixTimestampSeconds(),
            sats: invoice.amountSats,
            eventId: invoice.eventId ?? invoice.aTag,
          ),
        ],
      );
    }

    unprocessedInvoices.remove(invoice);
  }

  Future<Event?> fetchZapReceiptInBackground({
    required String eventId,
    required String receiverPubkey,
    required bool isIdentifier,
  }) async {
    const maxAttempts = 2;
    const delays = [2000, 10000];

    for (int attempt = 0; attempt < maxAttempts; attempt++) {
      await Future.delayed(Duration(milliseconds: delays[attempt]));

      final event = await NostrFunctionsRepository.getZapEvent(
        eventId: eventId,
        pTag: receiverPubkey,
        isIdentifier: isIdentifier,
      );

      if (event != null) {
        return event;
      }
    }

    return null;
  }

  Future<void> generateZapInvoice({
    required int sats,
    required Metadata user,
    required String comment,
    required Function(String) onFailure,
    Function(String)? onSuccess,
    String? eventId,
    String? aTag,
    bool? removeNostrEvent,
    List<List<String>>? extraTags,
    List<String> receiptRelays = const [],
  }) async {
    lg.i(comment);
    if (sats == 0) {
      BotToastUtils.showError(
        mainContext.t.setSatsMoreThanZero.capitalizeFirst(),
      );

      return;
    }

    _setInvoiceGenerationLoadingState();

    final destination = await wnc.db.loadUserRelayList(user.pubkey);
    final List<String> relays = <String>{
      ...(destination?.reads ?? <String>[]),
      ...currentUserRelayList.reads,
      ...mandatoryRelays,
      ...receiptRelays,
    }.toList();

    final code = await genCheckedInvoice(
      sats,
      user,
      currentSigner!,
      eventId: eventId,
      aTag: aTag,
      comment: comment.isEmpty ? null : comment,
      relays,
      removeNostrEvent: removeNostrEvent,
      extraTags: extraTags,
    );

    lg.i(code);

    _setInvoiceGenerationLoadingState(false);

    if (code == null) {
      onFailure.call(mainContext.t.errorGeneratingInvoice.capitalizeFirst());
      return;
    }

    _updateInvoiceGenerationState(code.key);

    pointsManagementCubit.checkZapsToPoints(
      zapsToPoints: <ZapsToPoints>[
        ZapsToPoints(
          pubkey: user.pubkey,
          actionTimeStamp: currentUnixTimestampSeconds(),
          sats: sats,
          eventId: eventId,
        ),
      ],
    );

    onSuccess?.call(code.key);
  }

  void _setInvoiceGenerationLoadingState([bool loading = true]) {
    if (!isClosed) {
      emit(state.copyWith(isLoading: loading));
    }
  }

  void _updateInvoiceGenerationState(String lnurl) {
    if (!isClosed) {
      emit(state.copyWith(
        lnurl: lnurl,
        isLnurlAvailable: true,
        confirmPayment: true,
      ));
    }
  }

  void selectZapContainer(int index) {
    final newIndex = state.selectedIndex == index ? -1 : index;
    if (!isClosed) {
      emit(state.copyWith(selectedIndex: newIndex));
    }
  }

  // =============================================================================
  // NWC OPERATIONS
  // =============================================================================

  Future<NwcPayment> payNwcInvoice(
    String invoice,
    NostrWalletConnectModel wallet, {
    Map<String, dynamic>? metadata,
    Map<String, dynamic>? followUp,
  }) async {
    final waiting = _pendingPayments();
    if (waiting.any((e) => e.invoice == invoice)) {
      return const NwcPayment(NwcPaymentStatus.pending);
    }

    final pending = PendingNwcPayment(
      invoice: invoice,
      walletId: wallet.id,
      pubkey: currentSigner?.getPublicKey() ?? '',
      createdAt: currentUnixTimestampSeconds(),
      followUp: followUp,
    );
    await _savePendingPayments([...waiting, pending]);
    _checkedPayments.add(invoice);

    try {
      var payment = await _requestNwcPayment(invoice, wallet, metadata);
      if (pending.isGift &&
          payment.status == NwcPaymentStatus.paid &&
          payment.preimage.isEmpty) {
        payment = const NwcPayment(NwcPaymentStatus.pending);
      }

      if (payment.status == NwcPaymentStatus.pending) {
        watchPendingPayments();
      } else {
        await _removePendingPayment(invoice);
      }
      return payment;
    } finally {
      _checkedPayments.remove(invoice);
    }
  }

  Future<NwcPayment> _requestNwcPayment(
    String invoice,
    NostrWalletConnectModel wallet,
    Map<String, dynamic>? metadata,
  ) async {
    NwcPayment payment;
    try {
      payment = NwcPayment.fromAnswer(
        await performNwcAction(
          jsonEncode({
            'method': NWC_PAY_INVOICE,
            'params': {
              'invoice': invoice,
              if (metadata != null) 'metadata': metadata,
            },
          }),
          wallet,
        ),
      );
    } catch (e) {
      _logError('Failed to read the answer to a payment', e.runtimeType);
      payment = const NwcPayment(NwcPaymentStatus.pending, isCertain: false);
    }

    if (payment.isCertain) {
      return payment;
    }
    final found = await lookupNwcPayment(invoice, wallet);
    if (found == null ||
        !found.isCertain && payment.status == NwcPaymentStatus.pending) {
      return const NwcPayment(NwcPaymentStatus.pending);
    }
    return found.status == NwcPaymentStatus.failed &&
            payment.status == NwcPaymentStatus.failed
        ? payment
        : found;
  }

  Future<NwcPayment?> lookupNwcPayment(
    String invoice,
    NostrWalletConnectModel wallet,
  ) async {
    try {
      return NwcPayment.fromLookup(
        await performNwcAction(
          jsonEncode({
            'method': NWC_LOOKUP_INVOICE,
            'params': {'invoice': invoice},
          }),
          wallet,
        ),
      );
    } catch (e) {
      _logError('Failed to look up a payment', e.runtimeType);
      return null;
    }
  }

  Future<bool> _finishPaid(PendingNwcPayment waiting, String preimage) async {
    final followUp = waiting.followUp;
    if (followUp == null) {
      return true;
    }

    try {
      if (waiting.isGift) {
        if (preimage.isEmpty) {
          return false;
        }
        await dmsCubit.sendPaidGift(followUp, preimage, () {});
        return true;
      }
      return await cashuWalletManagerCubit.completePaidDeposit(followUp);
    } catch (e) {
      _logError('Failed to finish a paid request', e.runtimeType);
      return false;
    }
  }

  List<PendingNwcPayment> _pendingPayments() => PendingNwcPayment.decode(
        localDatabaseRepository.getPendingWalletPayments(),
      );

  Future<void> _savePendingPayments(List<PendingNwcPayment> payments) =>
      localDatabaseRepository.setPendingWalletPayments(
        PendingNwcPayment.encode(payments),
      );

  Future<void> _removePendingPayment(String invoice) => _savePendingPayments(
        _pendingPayments().where((e) => e.invoice != invoice).toList(),
      );

  void stopWatchingPendingPayments() {
    _pendingPaymentsTimer?.cancel();
    _pendingPaymentsTimer = null;
  }

  void watchPendingPayments([int attempt = 0]) {
    stopWatchingPendingPayments();
    if (isClosed || _pendingPayments().isEmpty) {
      return;
    }

    final index = attempt.clamp(0, _pendingChecks.length - 1);
    _pendingPaymentsTimer = Timer(
      Duration(seconds: _pendingChecks[index]),
      () async {
        await checkPendingPayments();
        watchPendingPayments(attempt + 1);
      },
    );
  }

  Future<void> checkPendingPayments() async {
    final now = currentUnixTimestampSeconds();
    for (final waiting in _pendingPayments()) {
      if (waiting.isTooOld(now)) {
        await _removePendingPayment(waiting.invoice);
        continue;
      }

      final wallet = state.wallets[waiting.walletId];
      if (wallet is! NostrWalletConnectModel ||
          waiting.pubkey != currentSigner?.getPublicKey() ||
          !_checkedPayments.add(waiting.invoice)) {
        continue;
      }

      try {
        final payment = await lookupNwcPayment(waiting.invoice, wallet);
        if (payment == null ||
            payment.status == NwcPaymentStatus.pending ||
            !payment.isCertain ||
            waiting.pubkey != currentSigner?.getPublicKey()) {
          continue;
        }

        if (payment.status == NwcPaymentStatus.paid &&
            !await _finishPaid(waiting, payment.preimage)) {
          continue;
        }

        await _removePendingPayment(waiting.invoice);

        if (payment.status == NwcPaymentStatus.paid) {
          BotToastUtils.showSuccess(
            mainContext.t.paymentSucceeded.capitalizeFirst(),
          );
        } else {
          BotToastUtils.showError(
            mainContext.t.paymentFailed.capitalizeFirst(),
          );
        }
        requestBalance();
      } finally {
        _checkedPayments.remove(waiting.invoice);
      }
    }
  }

  Future<Map<String, dynamic>> performNwcAction(
    String request,
    NostrWalletConnectModel nostrWalletConnectModel,
  ) async {
    if (StringUtil.isNotBlank(nostrWalletConnectModel.walletPubkey) &&
        nostrWalletConnectModel.relays.isNotEmpty &&
        StringUtil.isNotBlank(nostrWalletConnectModel.secret)) {
      final relays = nostrWalletConnectModel.relays;
      final unused = relays.where((e) => (_openRelays[e] ?? 0) == 0).toList();
      for (final relay in relays) {
        _openRelays[relay] = (_openRelays[relay] ?? 0) + 1;
      }
      if (unused.isNotEmpty) {
        await wnc.closeConnect(unused);
      }
      for (final relay in relays) {
        await (_connecting[relay] ??= wnc.connect(relay).whenComplete(() {
          _connecting.remove(relay);
        }));
      }

      final event = await _nwcRequest(request, nostrWalletConnectModel);
      if (event == null) {
        closeConnections(relays: relays);
        return <String, dynamic>{};
      }

      return getNWCData(
        event,
        nostrWalletConnectModel,
        wait: (jsonDecode(request) as Map)['method'] == NWC_PAY_INVOICE
            ? _nwcPaymentWait
            : _nwcWait,
      );
    } else {
      return <String, dynamic>{};
    }
  }

  Future<Event?> _nwcRequest(
    String request,
    NostrWalletConnectModel nostrWalletConnectModel,
  ) async {
    try {
      final signer = Bip340EventSigner(
        nostrWalletConnectModel.secret,
        Keychain.getPublicKey(nostrWalletConnectModel.secret),
      );

      final encrypted = (await signer.encrypt04(
        request,
        nostrWalletConnectModel.walletPubkey,
      ))!;

      final tags = <List<String>>[
        <String>['p', nostrWalletConnectModel.walletPubkey],
      ];

      final event = await Event.genEvent(
        kind: EventKind.NWC_REQUEST,
        tags: tags,
        content: encrypted,
        signer: signer,
      );

      return event;
    } catch (e) {
      _logError('Failed to prepare a wallet request', e.runtimeType);
      return null;
    }
  }

  Future<Map<String, dynamic>> getNWCData(
    Event toBeSentEvent,
    NostrWalletConnectModel nostrWalletConnectModel, {
    Duration wait = _nwcWait,
  }) async {
    final isConnected = nostrWalletConnectModel.relays.any(
      (relay) => wnc.connectStatus[relay] == 1,
    );
    final completer = Completer<Map<String, dynamic>>();

    final filter = Filter(
      kinds: <int>[EventKind.NWC_RESPONSE],
      authors: <String>[nostrWalletConnectModel.walletPubkey],
      p: <String>[Keychain.getPublicKey(nostrWalletConnectModel.secret)],
      e: <String>[toBeSentEvent.id],
    );

    Map<String, dynamic> data = <String, dynamic>{
      'error': {
        'message': mainContext.t.errorSendingSats.capitalizeFirst(),
        if (isConnected) 'code': nwcNoAnswer,
      }
    };

    if (!isConnected) {
      closeConnections(relays: nostrWalletConnectModel.relays);
      return data;
    }

    final requestId = wnc.addSubscription(
      <Filter>[filter],
      nostrWalletConnectModel.relays,
      eventCallBack: (Event event, String relay) async {
        final isAnswer = event.kind == EventKind.NWC_RESPONSE &&
            event.pubkey == nostrWalletConnectModel.walletPubkey &&
            event.tags.any(
              (tag) =>
                  tag.length > 1 && tag[0] == 'e' && tag[1] == toBeSentEvent.id,
            );
        if (isAnswer) {
          final signer = Bip340EventSigner(
            nostrWalletConnectModel.secret,
            Keychain.getPublicKey(nostrWalletConnectModel.secret),
          );

          final encryptedData = (await signer.decrypt04(
            event.content,
            event.pubkey,
          ))!;

          data = jsonDecode(encryptedData);

          if (!completer.isCompleted) {
            completer.complete(data);
          }
        }
      },
    );

    wnc.sendEvent(
      toBeSentEvent,
      nostrWalletConnectModel.relays,
      sendCallBack: (
        OKEvent ok,
        String relay,
        List<String> unCompletedRelays,
      ) {},
    );

    Timer.periodic(const Duration(milliseconds: 200), (Timer timer) {
      if (timer.tick * 200 >= wait.inMilliseconds || completer.isCompleted) {
        timer.cancel();

        closeConnections(
          requestId: requestId,
          relays: nostrWalletConnectModel.relays,
        );

        if (!completer.isCompleted) {
          completer.complete(data);
        }
      }
    });

    return completer.future;
  }

  void closeConnections({String? requestId, required List<String> relays}) {
    if (requestId != null) {
      wnc.closeRequests(<String>[requestId]);
    }

    final unused = <String>[];
    for (final relay in relays) {
      final open = (_openRelays[relay] ?? 1) - 1;
      _openRelays[relay] = open;
      if (open == 0) {
        unused.add(relay);
      }
    }
    if (unused.isNotEmpty) {
      wnc.closeConnect(unused);
    }
  }

  // =============================================================================
  // UI STATE MANAGEMENT
  // =============================================================================

  Future<RedeemResult> redeemCode(String code) async {
    final result = await HttpFunctionsRepository.redeemCode(
      code: code,
      lightningAddress: getCurrentWalletLightningAddress() ?? '',
    );

    if (!isClosed && result.mayBePaid) {
      requestBalance();
    }

    return result;
  }
  // =============================================================================
  // UI STATE MANAGEMENT
  // =============================================================================

  void toggleWallet() {
    if (!isClosed) {
      emit(state.copyWith(isWalletHidden: !state.isWalletHidden));
    }
  }

  void _resetWalletState() {
    if (!isClosed) {
      emit(state.copyWith(
        wallets: <String, WalletModel>{},
        selectedWalletId: '',
        balance: -1,
        balanceInFiat: -1,
        transactions: <WalletTransactionModel>[],
        transactionsState: UpdatingState.success,
      ));
    }
  }

  void _updateWalletsState(Map<String, WalletModel> wallets,
      [String? selectedWalletId]) {
    if (!isClosed) {
      emit(state.copyWith(
        wallets: wallets,
        selectedWalletId: selectedWalletId ?? state.selectedWalletId,
      ));
    }
  }

  // =============================================================================
  // STORAGE & PERSISTENCE
  // =============================================================================

  void saveWalletsToSecureStorage() {
    try {
      final updateGlobal = _convertGlobalWalletsToMap();
      localDatabaseRepository.setUserWallets(jsonEncode(updateGlobal));
      localDatabaseRepository.setSelectedWalletId(state.selectedWalletId);
    } catch (e) {
      _logError('Failed to save wallets', e);
    }
  }

  Map<String, List<dynamic>> _convertGlobalWalletsToMap() {
    final updateGlobal = <String, List<dynamic>>{};

    for (final item in globalWallets.entries) {
      updateGlobal[item.key] = item.value
          .map((wallet) {
            if (wallet is NostrWalletConnectModel) {
              return wallet.toMap();
            }
            return null;
          })
          .where((item) => item != null)
          .toList();
    }

    return updateGlobal;
  }

  // =============================================================================
  // UTILITY METHODS
  // =============================================================================

  void _emitRefresh() {
    emit(state.copyWith(refresh: !state.refresh));
  }

  void _logError(String message, dynamic error) {
    lg.i('$message: $error');
  }

  // =============================================================================
  // CLEANUP
  // =============================================================================

  @override
  Future<void> close() {
    _sub.cancel();
    _userStatusStream.cancel();
    _appLifeCycle?.cancel();
    _albyNoticeTimer?.cancel();
    stopWatchingPendingPayments();
    // wnc.dispose();
    return super.close();
  }
}

// =============================================================================
// HELPER CLASSES
// =============================================================================

class _LoadedData {
  _LoadedData({
    required this.wallets,
    required this.defaultWallet,
    required this.selectedWalletId,
    required this.useDefaultWallet,
  });

  final String wallets;
  final String defaultWallet;
  final String selectedWalletId;
  final bool useDefaultWallet;
}
