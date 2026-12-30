import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_file_saver/flutter_file_saver.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/app_models/diverse_functions.dart';
import '../models/wallet_model.dart';
import '../utils/utils.dart';
import 'media_handler/desktop_file_save.dart';

class AccountBackup {
  const AccountBackup({
    required this.pubkey,
    required this.signer,
    this.secretKey,
    this.wallets = const [],
  });

  factory AccountBackup.ofIndex(int index) {
    final key = settingsCubit.keyMap['$index']!;
    final isExternal = settingsCubit.isExternalSignerKeyIndex(index);
    final isPrivate =
        !isExternal && (settingsCubit.keyIsPrivateMap['$index'] ?? true);
    final secretKey = isPrivate ? key : null;
    final pubkey = isPrivate ? Keychain.getPublicKey(key) : key;
    final isCurrent = canSign() && currentSigner!.getPublicKey() == pubkey;

    return AccountBackup(
      pubkey: pubkey,
      signer: isExternal
          ? settingsCubit.isExternalAmber(index)
              ? AppSigner.Amber
              : settingsCubit.isExternalGoogle(index)
                  ? AppSigner.Google
                  : AppSigner.Bunker
          : isPrivate
              ? AppSigner.nSec
              : AppSigner.nPub,
      secretKey: secretKey,
      wallets: walletManagerCubit.getUserWallets(isCurrent,
              pubkey: pubkey)[pubkey] ??
          const [],
    );
  }

  factory AccountBackup.ofNewAccount({
    required String secretKey,
    required String lightningAddress,
    required String walletLink,
  }) =>
      AccountBackup(
        pubkey: Keychain.getPublicKey(secretKey),
        signer: AppSigner.nSec,
        secretKey: secretKey,
        wallets: [
          if (walletLink.isNotEmpty)
            NostrWalletConnectModel(
              id: '',
              kind: 0,
              lud16: lightningAddress,
              connectionString: walletLink,
              relays: const [],
              secret: '',
              walletPubkey: '',
              permissions: const [],
            ),
        ],
      );

  static List<AccountBackup> all() => [
        for (final index in settingsCubit.keyMap.keys)
          AccountBackup.ofIndex(int.parse(index)),
      ];

  static const _fileName = 'yakihonne-backup.txt';
  static const _oldFileNames = ['keys.txt', 'wallet.txt'];

  static const _fileNote =
      'Important: Store this information securely. If you lose it, recovery '
      'may not be possible. Keep it private and protected at all times';

  static final _secretKeys = RegExp('nsec1[a-z0-9]+');
  static final _walletLinks = RegExp(r'nostr\+walletconnect://\S+');

  final String pubkey;
  final AppSigner signer;
  final String? secretKey;
  final List<NostrWalletConnectModel> wallets;

  bool get hasKey => secretKey != null;
  bool get hasSecrets => hasKey || wallets.isNotEmpty;
  String? get nsec => hasKey ? Nip19.encodePrivkey(secretKey!) : null;

  static String textOf(List<AccountBackup> accounts) => [
        _fileNote,
        for (final account in accounts.where((a) => a.hasSecrets)) ...[
          '-----',
          if (account.pubkey.isNotEmpty)
            'Public key: ${Nip19.encodePubkey(account.pubkey)}',
          if (account.hasKey) 'Secret key: ${account.nsec}',
          for (final wallet in account.wallets) ...[
            '',
            'Address: ${wallet.lud16}',
            'NWC secret: ${wallet.connectionString}',
          ],
        ],
        '',
      ].join('\n');

  static const _keepAfterCancel = Duration(minutes: 2);
  static Timer? _removal;

  static Future<bool> save(List<AccountBackup> accounts) async {
    final text = textOf(accounts);

    try {
      if (Platform.isWindows || Platform.isLinux) {
        return await saveDesktopFileBytes(
          suggestedName: _fileName,
          bytes: utf8.encode(text),
        );
      }

      if (Platform.isIOS) {
        return await shareFile(text);
      }

      await FlutterFileSaver()
          .writeFileAsString(fileName: _fileName, data: text);
      await _removeTemporaryCopy();
      return true;
    } catch (e) {
      await _removeTemporaryCopy();
      lg.i('Backup file not saved: ${e.runtimeType}');
      return false;
    }
  }

  @visibleForTesting
  static Future<bool> shareFile(String text) async {
    _removal?.cancel();
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/$_fileName');
    await file.writeAsString(text, flush: true);
    final result = await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path)]),
    );

    if (result.status == ShareResultStatus.success) {
      await _removeTemporaryCopy();
      return true;
    }

    _removal = Timer(
      _keepAfterCancel,
      () => unawaited(_removeTemporaryCopy()),
    );
    return false;
  }

  static Future<void> _removeTemporaryCopy() async {
    try {
      final directories = [
        await getTemporaryDirectory(),
        if (Platform.isIOS) Directory.systemTemp,
      ];
      for (final directory in directories) {
        for (final name in [_fileName, ..._oldFileNames]) {
          final file = File('${directory.path}/$name');
          if (file.existsSync()) {
            await file.delete();
          }
        }
      }
    } catch (e) {
      lg.w('Temporary backup copy not removed: ${e.runtimeType}');
    }
  }

  static Future<void> cleanUp() async {
    if (!Platform.isIOS) {
      return;
    }
    await _removeTemporaryCopy();
    try {
      await removeOldCopies(
        directory: await getApplicationDocumentsDirectory(),
        accounts: all(),
      );
    } catch (e) {
      lg.w('Old backup copies not checked: ${e.runtimeType}');
    }
  }

  static Future<void> removeOldCopies({
    required Directory directory,
    required List<AccountBackup> accounts,
  }) async {
    final known = {
      for (final account in accounts) ...[
        if (account.hasKey) account.nsec,
        for (final wallet in account.wallets) wallet.connectionString,
      ],
    };

    for (final name in _oldFileNames) {
      final file = File('${directory.path}/$name');
      if (!file.existsSync()) {
        continue;
      }
      final text = await file.readAsString();
      final secrets = {
        for (final pattern in [_secretKeys, _walletLinks])
          for (final match in pattern.allMatches(text)) match.group(0),
      };
      if (secrets.isNotEmpty && known.containsAll(secrets)) {
        await file.delete();
      }
    }
  }
}
