// ignore_for_file: non_constant_identifier_names, pattern_never_matches_value_type

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../logic/theme_cubit/theme_cubit.dart';
import '../models/community_settings.dart';
import '../models/dm_history_cursor.dart';
import '../models/filter_status.dart';
import '../models/media_manager_data.dart';
import '../models/relays_list.dart';
import '../models/topic.dart';
import '../models/unpaid_note.dart';
import '../models/wot_configuration.dart';
import '../utils/topics.dart';
import '../utils/utils.dart';

late SharedPreferences prefs;

// ==================================================
// LOCAL DATABASE REPOSITORY
// ==================================================

class LocalDatabaseRepository {
  LocalDatabaseRepository() {
    _initializeSecureStorage();
  }

  late FlutterSecureStorage secureStorage;

  // ==================================================
  // STORAGE KEYS - Organized by Category
  // ==================================================

  // Authentication & Security
  static const String _keysMap = 'private_keys_map';
  static const String _isPrivateMap = 'keys_is_private_map';
  static const String _isExternalSignerMap = 'keys_is_external_map';
  static const String _externalKeysType = 'external_keys_map';
  static const String _pomegranateSetups = 'pomegranate_setups_map';
  static const String _remoteSigners = 'remote_signers_map';
  static const String _appWallets = 'global_app_wallets';
  static const String _selectedWalletId = 'selected_wallet_id';
  static const String _defaultWallet = 'default_wallet';
  static const String _pendingWalletPayments = 'pending_wallet_payments';
  static const String _albyRemovedOwners = 'alby_removed_owners';
  static const String _useDefaultWallet = 'use_default_wallet';
  static const String _allowAutomaticSigning = 'allow_mini_app_auto_signing';
  static const String _activeCurrency = 'active_currency';

  // App Settings & Configuration
  static const String _settings = 'settings';
  static const String _appCustomization = 'keys_is_external_map';
  static const String _appLanguage = 'app_language';
  static const String _contentLanguage = 'content_language';
  static const String _appTheme = 'app_theme';
  static const String _appMainColor = 'app_main_color';
  static const String _textScaleFactor = 'text_scale_factor';
  static const String _fluidMode = 'fluid_mode';
  static const String _fluidCards = 'fluid_cards';
  static const String _glassQuality = 'glass_quality';
  static const String _crashlyticsData = 'collect_data';

  // User Interface & Experience
  static const String _onboarding = 'onBoarding';
  static const String _showDisclosure = 'show_disclosure';
  static const String _notificationPrompter = 'notification_prompter';
  static const String _showNewSettingPopup = 'show_new_setting_popup';
  static const String _showCachePopup = 'show_cache_popup';
  static const String _versionNews = 'version_news';
  static const String _featureTour = 'feature_tour_v3';
  static const String _pointsSystem = 'points_system';

  // Content & Communication
  static const String _topics = 'topics';
  static const String _topicsStatus = 'topics_status';
  static const String _localMute = 'local_mute';
  static const String _relays = 'relays';
  static const String _messagingNip = 'messaging_nip';
  static const String _dmsDrafts = 'dms_drafts';
  static const String _loadLocalRemoteSignerDm = 'load_local_remote_signer_dm';
  static const String _giftWrapNewestDateTime = 'gift_wrap_newest_date_time';
  static const String _dmHistoryOldestUntil = 'dm_history_older_until';
  static const String _dmHistoryProgress = 'dm_history_progress';
  static const String _unsentEvents = 'unsent_events';
  static const String _unsentEventsPubkeys = 'unsent_events_pubkeys';
  static const String _communitySettings = 'community_settings';
  static const String _communityNotifications = 'community_notifications';
  static const String _communityNotificationsUntil =
      'community_notifications_until';
  static const String _communityRelayDocuments = 'community_relay_documents';
  static const String _previousNotes = 'previous_notes';
  static const String _unpaidNotes = 'unpaid_notes';
  static const String _appViewConfig = 'app_view_config';

  // Features & Services
  static const String _translationServices = 'translation_services';
  static const String _mediaManager = 'media_manager';
  static const String _wotConfigurations = 'wot_configurations';
  static const String _filterStatus = 'filter_status';
  static const String _defaultZapAmounts = 'default_zap_amounts';
  static const String _paidNoteAdsSeenCounts = 'paid_note_ads_seen_counts';
  static const String _confirmedPaidNotes = 'confirmed_paid_notes';
  static const String _paidNoteAdsLastFetchedAt =
      'paid_note_ads_last_fetched_at';
  static const String _defaultReaction = 'default_reaction';
  static const String _enableOneTapZap = 'enable_one_tap_zap';
  static const String _enableOneTapReaction = 'enable_one_tap_reaction';
  static const String _automaticCachePurge = 'automatic_cache_purge';
  static const String _autoTranslation = 'auto_translation';
  static const String _upgradeBannerDismissed = 'upgrade_banner_dismissed';
  static const String _nestedReplies = 'nested_replies';
  static const String _mainViewSession = 'main_view_session';
  static const String _mainViewScrollPosition = 'main_view_scroll_position';
  static const String _mainViewScrollPositionView =
      'main_view_scroll_position_view';
  static const String _mainViewFeedSnapshot = 'main_view_feed_snapshot';

  // Notifications & Flash News
  static const String _pendingFlashNews = 'pending_flash_news';
  static const String _newNotifications = 'new_notifications';
  static const String _registeredNotifications = 'registred_notifications';
  static const String _notificationSyncSince = 'notification_sync_since';
  static const String _cashuTokens = 'cashu_tokens';
  static const String _userWalletType = 'user_wallet_type';
  static const String _userActiveMint = 'user_active_mint';
  static const String _openedGifts = 'opened_gifts';

  // ==================================================
  // INITIALIZATION
  // ==================================================

  void _initializeSecureStorage() {
    secureStorage = FlutterSecureStorage(
      aOptions: _getAndroidOptions(),
      iOptions: _getIOSOptions(),
    );
  }

  IOSOptions _getIOSOptions() => const IOSOptions(
        accountName: 'yakihonne',
        accessibility: KeychainAccessibility.first_unlock,
      );

  AndroidOptions _getAndroidOptions() => AndroidOptions.defaultOptions;

  // ==================================================
  // HELPER METHODS
  // ==================================================

  Future<T?> _getSecureData<T>(String key) async {
    try {
      return await secureStorage.read(key: key) as T?;
    } catch (e) {
      lg.i('Error reading secure data for key $key: $e');
      return null;
    }
  }

  Future<void> _setSecureData(String key, String value) async {
    try {
      await secureStorage.write(key: key, value: value);
    } catch (e) {
      lg.i('Error writing secure data for key $key: $e');
    }
  }

  T? _getPrefsData<T>(String key, {T? defaultValue}) {
    try {
      switch (T) {
        case const (String):
          return prefs.getString(key) as T? ?? defaultValue;
        case const (bool):
          return prefs.getBool(key) as T? ?? defaultValue;
        case const (int):
          return prefs.getInt(key) as T? ?? defaultValue;
        case const (double):
          return prefs.getDouble(key) as T? ?? defaultValue;
        case const (List<String>):
          return prefs.getStringList(key) as T? ?? defaultValue;
        default:
          return prefs.get(key) as T? ?? defaultValue;
      }
    } catch (e) {
      lg.i('Error reading prefs data for key $key: $e');
      return defaultValue;
    }
  }

  Future<bool> _setPrefsData<T>(String key, T value) async {
    try {
      switch (value.runtimeType) {
        case const (String):
          return await prefs.setString(key, value as String);
        case const (bool):
          return await prefs.setBool(key, value as bool);
        case const (int):
          return await prefs.setInt(key, value as int);
        case const (double):
          return await prefs.setDouble(key, value as double);
        case const (List<String>):
          return await prefs.setStringList(key, value as List<String>);
        default:
          lg.i('Unsupported type for key $key');
          return false;
      }
    } catch (e) {
      lg.i('Error writing prefs data for key $key: $e');
      return false;
    }
  }

  // ==================================================
  // AUTHENTICATION & SECURITY METHODS
  // ==================================================

  /// Keys Management
  Future<String?> getKeysMap() async {
    return _getSecureData<String>(_keysMap);
  }

  Future<void> setKeysMap(String keyMap) async {
    await _setSecureData(_keysMap, keyMap);
  }

  Future<String?> getKeysPrivacyStatus() async {
    return _getSecureData<String>(_isPrivateMap);
  }

  Future<void> setKeysPrivacyStatus(String keysPrivacyMap) async {
    await _setSecureData(_isPrivateMap, keysPrivacyMap);
  }

  Future<String?> getKeysExternalStatus() async {
    return _getSecureData<String>(_isExternalSignerMap);
  }

  Future<void> setKeysExternalStatus(String keysExternalMap) async {
    await _setSecureData(_isExternalSignerMap, keysExternalMap);
  }

  Future<String?> getExternalKeysType() async {
    return _getSecureData<String>(_externalKeysType);
  }

  Future<void> setExternalKeysType(String keysExternalMap) async {
    await _setSecureData(_externalKeysType, keysExternalMap);
  }

  /// Per-key-index Pomegranate setups, as `{index: setupJson}`. Stored beside
  /// the key rather than as one blob: applying account A's operator set to
  /// account B would send recovery to servers that never held its shards.
  Future<String?> getPomegranateSetups() async {
    return _getSecureData<String>(_pomegranateSetups);
  }

  Future<void> setPomegranateSetups(String setups) async {
    await _setSecureData(_pomegranateSetups, setups);
  }

  Future<String?> getRemoteSigners() async {
    return _getSecureData<String>(_remoteSigners);
  }

  Future<void> setRemoteSigners(String keysExternalMap) async {
    await _setSecureData(_remoteSigners, keysExternalMap);
  }

  /// Wallet Management
  Future<void> setUserWallets(String wallets) async {
    await _setSecureData(_appWallets, wallets);
  }

  Future<String> getWallets() async {
    return await _getSecureData<String>(_appWallets) ?? '';
  }

  List<String> getAlbyRemovedOwners() {
    return _getPrefsData<List<String>>(_albyRemovedOwners) ?? [];
  }

  Future<void> setAlbyRemovedOwners(List<String> owners) async {
    await _setPrefsData(_albyRemovedOwners, owners);
  }

  String getPendingWalletPayments() {
    return _getPrefsData<String>(_pendingWalletPayments) ?? '';
  }

  Future<void> setPendingWalletPayments(String payments) async {
    await _setPrefsData(_pendingWalletPayments, payments);
  }

  Future<void> setSelectedWalletId(String walletId) async {
    await _setPrefsData(_selectedWalletId, walletId);
  }

  String getSelectedWalletId() {
    return _getPrefsData<String>(_selectedWalletId, defaultValue: '') ?? '';
  }

  Future<void> setUseDefaultWallet(bool useDefaultWallet) async {
    await _setPrefsData(_useDefaultWallet, useDefaultWallet);
  }

  Future<bool> getUseDefaultWallet() async {
    final useWallet = _getPrefsData<bool>(_useDefaultWallet);
    if (useWallet == null) {
      await setUseDefaultWallet(false);
      return false;
    }
    return useWallet;
  }

  Future<void> setDefaultWallet(String wallet) async {
    await _setPrefsData(_defaultWallet, wallet);
  }

  Future<String> getDefaultWallet() async {
    final wallet = _getPrefsData<String>(_defaultWallet);
    if (wallet == null || wallet.isEmpty) {
      await setDefaultWallet(defaultExternalWallet);
      return defaultExternalWallet;
    }
    return wallet;
  }

  Future<void> setActiveCurrency(String currency) async {
    await _setPrefsData(_activeCurrency, currency);
  }

  String getActiveCurrency() {
    return _getPrefsData<String>(_activeCurrency, defaultValue: 'usd') ?? 'usd';
  }

  /// Signing Configuration
  Future<void> setAutomaticSigning(bool enable) async {
    await _setPrefsData(_allowAutomaticSigning, enable);
  }

  bool getAutomaticSigning() {
    return _getPrefsData<bool>(_allowAutomaticSigning) ?? false;
  }

  // ==================================================
  // APP SETTINGS & CONFIGURATION
  // ==================================================

  /// General Settings
  String? getSettings() {
    return _getPrefsData<String>(_settings);
  }

  Future<void> setSettings(String settings) async {
    await _setPrefsData(_settings, settings);
  }

  /// App Customization
  Map<String, String> getAppCustomization() {
    final data = _getPrefsData<String>(_appCustomization);
    if (data == null) {
      setAppCustomization({});
      return <String, String>{};
    }
    try {
      return Map<String, String>.from(jsonDecode(data));
    } catch (e) {
      lg.i('Error parsing app customization: $e');
      return <String, String>{};
    }
  }

  Future<void> setAppCustomization(Map<String, String> appCustomization) async {
    await _setPrefsData(_appCustomization, jsonEncode(appCustomization));
  }

  /// Language Configuration
  Future<void> setLanguage({required String language}) async {
    await _setPrefsData(_appLanguage, language);
  }

  Future<void> deleteLanguage() async {
    await prefs.remove(_appLanguage);
  }

  Future<String?> getLanguage() async {
    return _getPrefsData<String>(_appLanguage);
  }

  /// Content translation target language ('' = follow the app language)
  Future<void> setContentLanguage({required String language}) async {
    await _setPrefsData(_contentLanguage, language);
  }

  String getContentLanguage() {
    return _getPrefsData<String>(_contentLanguage) ?? '';
  }

  /// Text Scale Factor
  AppThemeMode getAppThemeMode() {
    final theme = _getPrefsData<String>(_appTheme);

    return AppThemeMode.values.firstWhere(
      (e) => e.name == theme,
      orElse: () => AppThemeMode.graphite,
    );
  }

  void setAppThemeMode(AppThemeMode mode) {
    _setPrefsData(_appTheme, mode.name);
  }

  /// Text Scale Factor
  Color? getAppMainColor() {
    final theme = _getPrefsData<String>(_appMainColor);

    return theme != null ? Color(int.parse(theme, radix: 16)) : null;
  }

  void setAppMainColor(Color color) {
    _setPrefsData(_appMainColor, color.toARGB32().toRadixString(16));
  }

  /// Text Scale Factor
  double getTextScaleFactor() {
    final textScaleFactor = _getPrefsData<double>(_textScaleFactor);
    if (textScaleFactor != null) {
      return textScaleFactor;
    }
    setTextScaleFactor(1.0);
    return 1.0;
  }

  void setTextScaleFactor(double textScaleFactor) {
    _setPrefsData(_textScaleFactor, textScaleFactor);
  }

  /// Text Scale Factor
  bool getFluidMode() {
    final isFluidMode = _getPrefsData<bool>(_fluidMode);
    if (isFluidMode != null) {
      return isFluidMode;
    }

    setFluidMode(true);
    return true;
  }

  void setFluidMode(bool isFluidMode) {
    _setPrefsData(_fluidMode, isFluidMode);
  }

  GlassQuality getGlassQuality() {
    final name = _getPrefsData<String>(_glassQuality);

    return GlassQuality.values.firstWhere(
      (q) => q.name == name,
      orElse: () => GlassQuality.minimal,
    );
  }

  void setGlassQuality(GlassQuality quality) {
    _setPrefsData(_glassQuality, quality.name);
  }

  bool getFluidCards() => _getPrefsData<bool>(_fluidCards) ?? true;

  void setFluidCards(bool useFluidCards) {
    _setPrefsData(_fluidCards, useFluidCards);
  }

  /// Analytics and Cache Configuration
  Future<void> setAutomaticCachePurge(bool enable) async {
    await _setPrefsData(_automaticCachePurge, enable);
  }

  bool getAutomaticCachePurge() {
    return _getPrefsData<bool>(_automaticCachePurge, defaultValue: false) ??
        false;
  }

  bool getCrashlyticsDataCollection() {
    final isAvailable = _getPrefsData<bool>(_crashlyticsData);
    if (isAvailable != null) {
      return isAvailable;
    }
    setAnalyticsDataCollection(true);
    return true;
  }

  void setAnalyticsDataCollection(bool analytics) {
    _setPrefsData(_crashlyticsData, analytics);
  }

  // ==================================================
  // USER INTERFACE & EXPERIENCE
  // ==================================================

  /// Onboarding Status
  Future<bool> getOnboardingStatus() async {
    final isAvailable = _getPrefsData(_onboarding);
    if (isAvailable != null) {
      return false;
    }
    await _setPrefsData(_onboarding, true);
    return true;
  }

  /// Points System Status
  bool getPointsSystemStatus() {
    final isAvailable = _getPrefsData(_pointsSystem);
    if (isAvailable != null) {
      return false;
    }
    _setPrefsData(_pointsSystem, true);
    return true;
  }

  /// Disclosure Status
  Future<bool> getDisclosureStatus() async {
    final isAvailable = _getPrefsData(_showDisclosure);
    if (isAvailable != null) {
      return false;
    }
    await _setPrefsData(_showDisclosure, true);
    return true;
  }

  /// Notification Prompter
  bool? getNotificationPrompter() {
    final isAvailable = _getPrefsData<bool>(_notificationPrompter);
    if (isAvailable != null) {
      return isAvailable;
    }
    _setPrefsData(_notificationPrompter, true);
    return null;
  }

  Future<void> removeNotificationPrompter() async {
    await prefs.remove(_notificationPrompter);
  }

  /// Popup Controls
  bool getNewSettingPopup() {
    final data = _getPrefsData<bool>(_showNewSettingPopup);
    if (data == null) {
      setNewSettingPopup(false);
      return true;
    }
    return data;
  }

  Future<void> setNewSettingPopup(bool enable) async {
    await _setPrefsData(_showNewSettingPopup, enable);
  }

  bool getCachePopup() {
    return _getPrefsData<bool>(_showCachePopup, defaultValue: true) ?? true;
  }

  Future<void> setCachePopup(bool enable) async {
    await _setPrefsData(_showCachePopup, enable);
  }

  /// Version News
  bool canDisplayVersionNews(String version) {
    final currentVersion = _getPrefsData<String>(_versionNews);
    _setPrefsData(_versionNews, version);
    return version != currentVersion;
  }

  /// Feature tour — new features intro + spotlight tour, shown once.
  bool canDisplayFeatureTour() =>
      !(_getPrefsData<bool>(_featureTour, defaultValue: false) ?? false);

  Future<void> setFeatureTourSeen() => _setPrefsData(_featureTour, true);

  // ==================================================
  // CONTENT & COMMUNICATION
  // ==================================================

  /// App view config
  String? getAppViewConfig(String pubkey) {
    return _getPrefsData<String>('$pubkey-$_appViewConfig');
  }

  Future<void> setAppViewConfig(String pubkey, String config) async {
    await _setPrefsData('$pubkey-$_appViewConfig', config);
  }

  Future<void> deleteAppViewConfig(String pubkey) async {
    await prefs.remove('$pubkey-$_appViewConfig');
  }

  String? getLastMainView(String pubkey) {
    return _getPrefsData<String>(_mainViewSessionKey(pubkey, 'view'));
  }

  Future<void> setLastMainView(String pubkey, String view) async {
    await _setPrefsData(_mainViewSessionKey(pubkey, 'view'), view);
  }

  double getMainViewScrollPosition(String pubkey, String view) {
    if (getLastMainView(pubkey) != view ||
        _getPrefsData<String>(
              _mainViewSessionKey(pubkey, _mainViewScrollPositionView),
            ) !=
            view) {
      return 0;
    }

    return _getPrefsData<double>(
          _mainViewSessionKey(pubkey, _mainViewScrollPosition),
          defaultValue: 0,
        ) ??
        0;
  }

  Future<void> setMainViewScrollPosition(
    String pubkey,
    String view,
    double offset,
  ) async {
    await _setPrefsData(
      _mainViewSessionKey(pubkey, _mainViewScrollPosition),
      offset,
    );
    await _setPrefsData(
      _mainViewSessionKey(pubkey, _mainViewScrollPositionView),
      view,
    );
  }

  List<String> getMainViewFeedSnapshot(String pubkey, String feed) {
    return _getPrefsData<List<String>>(
          _mainViewSessionKey(pubkey, '$_mainViewFeedSnapshot-$feed'),
        ) ??
        <String>[];
  }

  Future<void> setMainViewFeedSnapshot(
    String pubkey,
    String feed,
    List<String> eventIds,
  ) async {
    await _setPrefsData(
      _mainViewSessionKey(pubkey, '$_mainViewFeedSnapshot-$feed'),
      eventIds.take(500).toList(),
    );
  }

  int getMainViewSubTab(String pubkey, String view, {int defaultValue = 0}) {
    return _getPrefsData<int>(
          _mainViewSessionKey(pubkey, '$_mainViewSubTab-$view'),
          defaultValue: defaultValue,
        ) ??
        defaultValue;
  }

  Future<void> setMainViewSubTab(String pubkey, String view, int index) async {
    await _setPrefsData(
      _mainViewSessionKey(pubkey, '$_mainViewSubTab-$view'),
      index,
    );
  }

  static const String _mainViewSubTab = 'main_view_sub_tab';

  String _mainViewSessionKey(String pubkey, String key) =>
      '${pubkey.isEmpty ? 'guest' : pubkey}-$_mainViewSession-$key';

  /// Topics Management
  Future<String> getTopics() async {
    final topics = _getPrefsData<String>(_topics);
    if (topics != null) {
      return topics;
    }

    final topicsList = topicsToJson(topicsFromMaps(topicsDefaultList));
    await _setPrefsData(_topics, topicsList);
    return topicsList;
  }

  Future<void> setTopics(List<Topic> topics) async {
    await _setPrefsData(_topics, topicsToJson(topics));
  }

  Future<bool> getTopicsStatus() async {
    final isAvailable = _getPrefsData(_topicsStatus);
    if (isAvailable != null) {
      return false;
    }
    await _setPrefsData(_topicsStatus, true);
    return true;
  }

  Future<void> removeTopicsStatus() async {
    await prefs.remove(_topicsStatus);
  }

  /// Local Mutes
  void setLocalMutes(List<String> localMutes) {
    _setPrefsData(_localMute, localMutes);
  }

  List<String> getLocalMutes() {
    return _getPrefsData<List<String>>(_localMute, defaultValue: <String>[]) ??
        <String>[];
  }

  /// Relays Management
  void registerRelays(Relays relays) {
    _setPrefsData('$_relays-${relays.pubKey}', relays.relays);
  }

  Future<List<String>?> getRelays(String pubkey) async {
    return _getPrefsData<List<String>>('$_relays-$pubkey');
  }

  /// Unsent events
  Future<void> setUnsentEvents(List<String> unsentEvents) async {
    await _setPrefsData(_unsentEvents, unsentEvents);
  }

  Future<void> removeUnsentEvents() async {
    await prefs.remove(_unsentEvents);
  }

  Future<List<String>> getUnsentEvents() async {
    return _getPrefsData<List<String>>(_unsentEvents) ?? <String>[];
  }

  /// Unsent events pubkeys
  Future<void> setUnsentEventsPubkeys(
    Map<String, String> unsentEventsPubkeys,
  ) async {
    await _setPrefsData(_unsentEventsPubkeys, jsonEncode(unsentEventsPubkeys));
  }

  /// Resolved ancestor chains (root-first event ids) for thread views. Lets
  /// repeat opens reconstruct the thread from the event cache without another
  /// network walk.
  Future<void> setPreviousNoteChain(String noteId, List<String> chain) async {
    await _setPrefsData('$_previousNotes-$noteId', chain);
  }

  List<String>? getPreviousNoteChain(String noteId) {
    final chain = _getPrefsData<List<String>>('$_previousNotes-$noteId');
    if (chain == null || chain.isEmpty) {
      return null;
    }
    return chain;
  }

  Future<void> removePreviousNoteChain(String noteId) async {
    await prefs.remove('$_previousNotes-$noteId');
  }

  Future<void> removeUnsentEventsPubkeys() async {
    await prefs.remove(_unsentEventsPubkeys);
  }

  Future<Map<String, String>> getUnsentEventsPubkeys() async {
    try {
      final data = _getPrefsData<String>(_unsentEventsPubkeys) ?? '';

      if (data.isNotEmpty) {
        return Map<String, String>.from(jsonDecode(data));
      }
      return <String, String>{};
    } catch (e) {
      return {};
    }
  }

  CommunitySettings getCommunitySettings(String pubkey) {
    try {
      final data = _getPrefsData<String>('${_communitySettings}_$pubkey') ?? '';

      return data.isEmpty
          ? const CommunitySettings()
          : CommunitySettings.fromJson(
              jsonDecode(data) as Map<String, dynamic>,
            );
    } catch (e) {
      return const CommunitySettings();
    }
  }

  Future<void> setCommunitySettings(
    String pubkey,
    CommunitySettings settings,
  ) async {
    await _setPrefsData(
      '${_communitySettings}_$pubkey',
      jsonEncode(settings.toJson()),
    );
  }

  List<Map<String, dynamic>> getCommunityNotifications(String pubkey) {
    try {
      final data =
          _getPrefsData<String>('${_communityNotifications}_$pubkey') ?? '';

      return data.isEmpty
          ? []
          : (jsonDecode(data) as List).cast<Map<String, dynamic>>();
    } catch (e) {
      return [];
    }
  }

  Future<void> setCommunityNotifications(
    String pubkey,
    List<Map<String, dynamic>> notifications,
  ) async {
    await _setPrefsData(
      '${_communityNotifications}_$pubkey',
      jsonEncode(notifications),
    );
  }

  Map<String, int> getCommunityNotificationsUntil(String pubkey) {
    try {
      final data =
          _getPrefsData<String>('${_communityNotificationsUntil}_$pubkey') ??
              '';
      return data.isEmpty
          ? {}
          : (jsonDecode(data) as Map<String, dynamic>).cast<String, int>();
    } catch (e) {
      return {};
    }
  }

  Future<void> setCommunityNotificationsUntil(
    String pubkey,
    Map<String, int> until,
  ) =>
      _setPrefsData(
        '${_communityNotificationsUntil}_$pubkey',
        jsonEncode(until),
      );

  Map<String, GroupRelayDocument> getCommunityRelayDocuments() {
    try {
      final data = _getPrefsData<String>(_communityRelayDocuments) ?? '';

      if (data.isEmpty) {
        return {};
      }

      return (jsonDecode(data) as Map<String, dynamic>).map(
        (relay, document) => MapEntry(
          relay,
          GroupRelayDocument.fromJson(relay, document as Map<String, dynamic>),
        ),
      );
    } catch (e) {
      return {};
    }
  }

  Future<void> setCommunityRelayDocuments(
    Map<String, GroupRelayDocument> documents,
  ) async {
    await _setPrefsData(
      _communityRelayDocuments,
      jsonEncode(documents.map((relay, d) => MapEntry(relay, d.toJson()))),
    );
  }

  /// DM Drafts
  Future<void> setDmsDrafts({
    required Map<String, Map<String, String>> drafts,
  }) async {
    final encode = jsonEncode(drafts);
    await _setPrefsData(_dmsDrafts, encode);
  }

  Future<void> deleteDmsDrafts() async {
    await prefs.remove(_dmsDrafts);
  }

  Future<void> deleteDefaultReaction() async {
    await prefs.remove(_defaultReaction);
  }

  // ==================================================
  // UNPAID NOTES
  // ==================================================

  List<UnpaidNote> getUnpaidNotes(String pubkey) {
    final list = _getPrefsData<List<String>>('${_unpaidNotes}_$pubkey') ?? [];
    return list.map((e) => UnpaidNote.fromJson(jsonDecode(e))).toList();
  }

  Future<void> saveUnpaidNote(String pubkey, UnpaidNote note) async {
    final currentNotes = getUnpaidNotes(pubkey);

    final index = currentNotes.indexWhere((n) => n.event.id == note.event.id);
    if (index != -1) {
      currentNotes[index] = note;
    } else {
      currentNotes.add(note);
    }

    final encoded = currentNotes.map((n) => jsonEncode(n.toJson())).toList();
    await _setPrefsData('${_unpaidNotes}_$pubkey', encoded);
  }

  Future<void> removeUnpaidNote(String pubkey, String eventId) async {
    final currentNotes = getUnpaidNotes(pubkey);
    currentNotes.removeWhere((n) => n.event.id == eventId);

    final encoded = currentNotes.map((n) => jsonEncode(n.toJson())).toList();
    await _setPrefsData('${_unpaidNotes}_$pubkey', encoded);
  }

  Future<Map<String, Map<String, String>>> getDmsDrafts() async {
    try {
      final drafts = _getPrefsData<String>(_dmsDrafts);
      if (drafts == null) {
        return {};
      }

      final decoded = jsonDecode(drafts) as Map<String, dynamic>;
      return decoded.map(
        (key, value) => MapEntry(
          key,
          Map<String, String>.from(value as Map),
        ),
      );
    } catch (e) {
      lg.i('Error parsing DM drafts: $e');
      return {};
    }
  }

  /// Gift Wrap Management
  DmHistoryCursor? getDmsHistoryProgress(String pubkey) {
    final progressJson = _getPrefsData<String>('$pubkey-$_dmHistoryProgress');
    if (progressJson != null) {
      try {
        final progress = jsonDecode(progressJson) as Map<String, dynamic>;
        return DmHistoryCursor(
          until: progress['until'] as int,
          intervalIndex: progress['intervalIndex'] as int,
          liveSince: progress['liveSince'] as int? ?? progress['until'] as int,
        );
      } catch (e) {
        lg.i('Error parsing DM history progress: $e');
      }
    }

    final legacyUntil = _getPrefsData<int>('$pubkey-$_dmHistoryOldestUntil');
    if (legacyUntil == null) {
      return null;
    }

    return DmHistoryCursor(
      until: legacyUntil,
      intervalIndex: 0,
      liveSince: legacyUntil,
    );
  }

  Future<bool> setDmsHistoryProgress(
    String pubkey,
    DmHistoryCursor cursor,
  ) async {
    return _setPrefsData(
      '$pubkey-$_dmHistoryProgress',
      jsonEncode({
        'until': cursor.until,
        'intervalIndex': cursor.intervalIndex,
        'liveSince': cursor.liveSince,
      }),
    );
  }

  int? getDmsHistoryOlderUntil(String pubkey) {
    return getDmsHistoryProgress(pubkey)?.until;
  }

  Future<void> setDmsHistoryOlderUntil(String pubkey, int dateTime) async {
    await _setPrefsData('$pubkey-$_dmHistoryOldestUntil', dateTime);
  }

  Future<void> deleteDmsHistoryOlderUntil(String pubkey) async {
    await prefs.remove('$pubkey-$_dmHistoryProgress');
    await prefs.remove('$pubkey-$_dmHistoryOldestUntil');
  }

  /// Load local remote signer DMs
  bool? getLoadLocalRemoteSignerDmStatus(String pubkey) {
    return _getPrefsData<bool>('$pubkey-$_loadLocalRemoteSignerDm');
  }

  Future<void> setLoadLocaleRemoteSignerDmStatus(
      String pubkey, bool status) async {
    await _setPrefsData('$pubkey-$_loadLocalRemoteSignerDm', status);
  }

  Future<void> deleteLoadLocaleRemoteSignerDmStatus(String pubkey) async {
    await prefs.remove('$pubkey-$_loadLocalRemoteSignerDm');
  }

  /// Gift Wrap Management
  int? getNewestGiftWrap(String pubkey) {
    return _getPrefsData<int>('$pubkey-$_giftWrapNewestDateTime');
  }

  Future<void> setNewestGiftWrap(String pubkey, int dateTime) async {
    await _setPrefsData('$pubkey-$_giftWrapNewestDateTime', dateTime);
  }

  Future<void> deleteNewestGiftWrap(String pubkey) async {
    await prefs.remove('$pubkey-$_giftWrapNewestDateTime');
  }

  /// Images Links
  Future<List<String>> getImagesLinks(String pubkey) async {
    return _getPrefsData<List<String>>(pubkey, defaultValue: <String>[]) ??
        <String>[];
  }

  Future<void> setImagesLinks(String pubKey, List<String> imagesLinks) async {
    await _setPrefsData(pubKey, imagesLinks);
  }

  // ==================================================
  // FEATURES & SERVICES
  // ==================================================

  /// Translation Services
  Future<void> setTranslateServices({required String ts}) async {
    await _setPrefsData(_translationServices, ts);
  }

  Future<String?> getTranslateServices() async {
    return _getPrefsData<String>(_translationServices);
  }

  /// Auto Translation
  Future<void> setAutoTranslation(String pubkey, bool enable) async {
    await _setPrefsData('$_autoTranslation-$pubkey', enable);
  }

  bool getAutoTranslation(String pubkey) {
    return _getPrefsData<bool>('$_autoTranslation-$pubkey') ?? false;
  }

  /// Upgrade banner (leading view dismissal, per user)
  Future<void> setUpgradeBannerDismissed(String pubkey) async {
    await _setPrefsData('$_upgradeBannerDismissed-$pubkey', true);
  }

  bool getUpgradeBannerDismissed(String pubkey) {
    return _getPrefsData<bool>('$_upgradeBannerDismissed-$pubkey') ?? false;
  }

  /// Nested Replies
  Future<void> setNestedRepliesStatus(String pubkey, bool enable) async {
    await _setPrefsData('$_nestedReplies-$pubkey', enable);
  }

  bool getNestedRepliesStatus(String pubkey) {
    return _getPrefsData<bool>('$_nestedReplies-$pubkey') ?? false;
  }

  /// Filter Status
  Future<void> setFilterStatus({required FilterStatus fs}) async {
    await _setPrefsData(_filterStatus, fs.toJson());
  }

  FilterStatus? getFilterStatus() {
    final val = _getPrefsData<String>(_filterStatus);
    return val != null ? FilterStatus.fromJson(val) : null;
  }

  /// Reaction Configuration
  Future<void> setDefaultReactions({required Map<String, String> rs}) async {
    await _setPrefsData(_defaultReaction, jsonEncode(rs));
  }

  Future<Map<String, String>> getDefaultReactions() async {
    final data = _getPrefsData<String>(_defaultReaction);
    if (data == null) {
      return {};
    }
    try {
      return Map<String, String>.from(jsonDecode(data));
    } catch (e) {
      lg.i('Error parsing default zap amounts: $e');
      return {};
    }
  }

  Future<void> setOneTapReaction(bool enable) async {
    await _setPrefsData(_enableOneTapReaction, enable);
  }

  Future<bool> getOneTapReaction() async {
    return _getPrefsData<bool>(_enableOneTapReaction, defaultValue: false) ??
        false;
  }

  /// Zap Configuration
  Future<void> setDefaultZapAmount({required Map<String, int> ts}) async {
    await _setPrefsData(_defaultZapAmounts, jsonEncode(ts));
  }

  Future<Map<String, int>> getDefaultZapAmount() async {
    final data = _getPrefsData<String>(_defaultZapAmounts);
    if (data == null) {
      return {};
    }
    try {
      return Map<String, int>.from(jsonDecode(data));
    } catch (e) {
      lg.i('Error parsing default zap amounts: $e');
      return {};
    }
  }

  Future<void> setOneTapZap(bool enable) async {
    await _setPrefsData(_enableOneTapZap, enable);
  }

  Future<bool> getOneTapZap() async {
    return _getPrefsData<bool>(_enableOneTapZap, defaultValue: false) ?? false;
  }

  /// Paid Note Ads Configuration
  Future<void> setPaidNoteAdsSeenCounts(
      {required Map<String, int> counts}) async {
    await _setPrefsData(_paidNoteAdsSeenCounts, jsonEncode(counts));
  }

  Future<Map<String, int>> getPaidNoteAdsSeenCounts() async {
    final data = _getPrefsData<String>(_paidNoteAdsSeenCounts);
    if (data == null) {
      return {};
    }
    try {
      return Map<String, int>.from(jsonDecode(data));
    } catch (e) {
      lg.i('Error parsing paid note ads seen counts: $e');
      return {};
    }
  }

  List<String> getConfirmedPaidNotes() =>
      _getPrefsData<List<String>>(_confirmedPaidNotes) ?? [];

  Future<void> setConfirmedPaidNotes(List<String> notes) async {
    await _setPrefsData(_confirmedPaidNotes, notes);
  }

  Future<void> setPaidNoteAdsLastFetchedAt(int timestampMs) async {
    await _setPrefsData(_paidNoteAdsLastFetchedAt, timestampMs);
  }

  Future<int> getPaidNoteAdsLastFetchedAt() async {
    return _getPrefsData<int>(_paidNoteAdsLastFetchedAt, defaultValue: 0) ?? 0;
  }

  /// Messaging Configuration
  bool isUsingNip44() {
    final isAvailable = _getPrefsData<bool>(_messagingNip);
    if (isAvailable != null) {
      return isAvailable;
    }
    _setPrefsData(_messagingNip, true);
    return true;
  }

  Future<void> setUsedNip(bool isUsingNip44) async {
    await _setPrefsData(_messagingNip, isUsingNip44);
  }

  List<String> getOpenedGifts() {
    return _getPrefsData<List<String>>(_openedGifts) ?? [];
  }

  Future<void> addOpenedGift(String preimage) async {
    final current = getOpenedGifts();
    if (!current.contains(preimage)) {
      current.add(preimage);
      await _setPrefsData(_openedGifts, current);
    }
  }

  /// Media Manager
  List<MediaManagerItem> getMediaManager() {
    final mediaManager = _getPrefsData<String>(_mediaManager);
    if (mediaManager != null) {
      try {
        return mediaManagerFromJson(mediaManager);
      } catch (e) {
        lg.i('Error parsing media manager: $e');
      }
    }
    _setPrefsData(_mediaManager, json.encode([]));
    return [];
  }

  Future<void> setMediaManager(List<MediaManagerItem> status) async {
    await _setPrefsData(_mediaManager, mediaManagerToJson(status));
  }

  /// WoT Configurations
  List<WotConfiguration> getWotConfigurations() {
    final wotConfigs = _getPrefsData<String>(_wotConfigurations);

    if (wotConfigs != null) {
      try {
        return wotConfigurationsFromJson(wotConfigs);
      } catch (e) {
        lg.i('Error parsing WoT configurations: $e');
      }
    }

    _setPrefsData(_wotConfigurations, json.encode([]));
    return [];
  }

  Future<void> setWotConfigurations(List<WotConfiguration> status) async {
    await _setPrefsData(_wotConfigurations, wotConfigurationsToJson(status));
  }

  // ==================================================
  // NOTIFICATIONS & FLASH NEWS
  // ==================================================

  /// Notifications Management
  Map<String, List<String>> getNotifications(bool isRegistered) {
    final notificationsData = _getPrefsData<String>(
      isRegistered ? _registeredNotifications : _newNotifications,
    );

    if (notificationsData != null) {
      try {
        final map =
            Map<String, List<dynamic>>.from(jsonDecode(notificationsData));
        final Map<String, List<String>> newMap = {};

        map.forEach((key, value) {
          newMap[key] = value.cast<String>();
        });

        return newMap;
      } catch (e) {
        lg.i('Error parsing notifications: $e');
      }
    }

    _setPrefsData(
      isRegistered ? _registeredNotifications : _newNotifications,
      json.encode({}),
    );
    return {};
  }

  Future<void> setNotifications(
    Map<String, List<String>> notifications,
    bool isRegistered,
  ) async {
    await _setPrefsData<String>(
      isRegistered ? _registeredNotifications : _newNotifications,
      jsonEncode(notifications),
    );
  }

  Future<void> clearNotifications() async {
    await prefs.remove(_registeredNotifications);
  }

  int? getNotificationSyncSince(String pubkey) {
    return _getPrefsData<int>('$pubkey-$_notificationSyncSince');
  }

  Future<void> setNotificationSyncSince(String pubkey, int timestamp) async {
    await _setPrefsData('$pubkey-$_notificationSyncSince', timestamp);
  }

  /// Flash News Management
  Future<void> clearPendingFlashNews() async {
    await prefs.remove(_pendingFlashNews);
  }

  // ==================================================
  // UTILITY METHODS
  // ==================================================

  /// Clear all data (for testing or reset purposes)
  Future<void> clearAllData() async {
    try {
      await prefs.clear();
      await secureStorage.deleteAll();
    } catch (e) {
      lg.i('Error clearing all data: $e');
    }
  }

  /// Get storage info (for debugging)
  Future<Map<String, dynamic>> getStorageInfo() async {
    try {
      final prefsKeys = prefs.getKeys();
      final secureKeys = await secureStorage.readAll();

      return {
        'prefsKeys': prefsKeys.length,
        'secureKeys': secureKeys.keys.length,
        'totalKeys': prefsKeys.length + secureKeys.keys.length,
      };
    } catch (e) {
      lg.i('Error getting storage info: $e');
      return {};
    }
  }
  // ==================================================
  // CASHU TOKENS
  // ==================================================

  List<String> getCashuTokens(String pubkey) {
    return _getPrefsData<List<String>>('$_cashuTokens$pubkey') ?? [];
  }

  Future<void> setCashuTokens(String pubkey, List<String> tokens) async {
    await _setPrefsData('$_cashuTokens$pubkey', tokens);
  }

  bool getUserWalletType(String pubkey) {
    return _getPrefsData<bool>('$pubkey-$_userWalletType',
            defaultValue: false) ??
        false;
  }

  Future<void> setUserWalletType(String pubkey, bool isCashu) async {
    await _setPrefsData('$pubkey-$_userWalletType', isCashu);
  }

  String getUserActiveMint(String pubkey) {
    return _getPrefsData<String>('$pubkey-$_userActiveMint',
            defaultValue: '') ??
        '';
  }

  Future<void> setUserActiveMint(String pubkey, String mintUrl) async {
    await _setPrefsData('$pubkey-$_userActiveMint', mintUrl);
  }
}
