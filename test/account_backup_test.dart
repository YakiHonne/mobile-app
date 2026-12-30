import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_file_saver/flutter_file_saver.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:yakihonne/common/account_backup.dart';
import 'package:yakihonne/logic/settings_cubit/settings_cubit.dart';
import 'package:yakihonne/logic/wallets_manager_cubit/wallets_manager_cubit.dart';
import 'package:yakihonne/models/wallet_model.dart';
import 'package:yakihonne/utils/utils.dart';

const _link = 'nostr+walletconnect://abc?relay=wss%3A%2F%2Fr.test&secret=s1';

NostrWalletConnectModel wallet(String link) => NostrWalletConnectModel(
      id: link,
      kind: 1,
      lud16: 'sara@wallet.test',
      connectionString: link,
      relays: const [],
      secret: '',
      walletPubkey: '',
      permissions: const [],
    );

class _Files extends FileManagerPlatform {
  _Files(this.temp);

  final Directory temp;
  final saved = <String, String>{};
  bool isCancelled = false;

  @override
  Future<String> writeFile({
    required String fileName,
    required Uint8List bytes,
  }) =>
      writeFileAsString(fileName: fileName, data: String.fromCharCodes(bytes));

  @override
  Future<String> writeFileAsString({
    required String fileName,
    required String data,
  }) async {
    File('${temp.path}/$fileName').writeAsStringSync(data);
    if (isCancelled) {
      throw PlatformException(code: 'CANCELLED');
    }
    saved[fileName] = data;
    return '/picked/$fileName';
  }
}

class _Wallets extends Fake implements WalletsManagerCubit {
  @override
  Map<String, List<NostrWalletConnectModel>> getUserWallets(
    bool currentUser, {
    String? pubkey,
  }) =>
      {
        pubkey!: [if (currentUser) wallet(_link)],
      };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final keys = Keychain.generate();
  final nsec = Nip19.encodePrivkey(keys.private);
  final sara = AccountBackup(
    pubkey: keys.public,
    signer: AppSigner.nSec,
    secretKey: keys.private,
    wallets: [wallet(_link)],
  );
  late Directory temp;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('yaki backup ');
    addTearDown(() => temp.delete(recursive: true));
  });

  group('the file', () {
    test('has the keys and wallets of each account', () {
      final other = Keychain.generate();
      final text = AccountBackup.textOf([
        sara,
        AccountBackup(
          pubkey: other.public,
          signer: AppSigner.nSec,
          secretKey: other.private,
        ),
      ]);
      expect(text, contains(Nip19.encodePubkey(keys.public)));
      expect(text, contains(nsec));
      expect(text, contains(_link));
      expect(text, contains('sara@wallet.test'));
      expect(text, contains(Nip19.encodePrivkey(other.private)));
    });

    test('leaves out accounts with nothing to save', () {
      final viewOnly = Keychain.generate();
      final text = AccountBackup.textOf([
        sara,
        AccountBackup(pubkey: viewOnly.public, signer: AppSigner.nPub),
      ]);
      expect(text, isNot(contains(Nip19.encodePubkey(viewOnly.public))));
    });
  });

  group('the accounts in the app', () {
    final other = Keychain.generate();

    setUp(() {
      walletManagerCubit = _Wallets();
      currentSigner = Bip340EventSigner(keys.private, keys.public);
      settingsCubit = SettingsCubit();
      settingsCubit.keyMap.addAll({
        '0': keys.private,
        '1': other.public,
        '2': other.public,
        '3': other.private,
      });
      settingsCubit.keyIsPrivateMap.addAll({'0': true, '1': false, '2': false});
      settingsCubit.keyIsExternalSignerMap['1'] = true;
      settingsCubit.externalKeysType['1'] = ExternalKeyType.Amber;
      addTearDown(settingsCubit.close);
      addTearDown(() => currentSigner = null);
    });

    test('have a key only when it is on this phone', () {
      final all = AccountBackup.all();
      expect(all.map((a) => a.signer), [
        AppSigner.nSec,
        AppSigner.Amber,
        AppSigner.nPub,
        AppSigner.nSec,
      ]);
      expect(all.map((a) => a.secretKey),
          [keys.private, null, null, other.private]);
      expect(all.map((a) => a.pubkey),
          [keys.public, other.public, other.public, other.public]);
    });

    test('have their own wallets', () {
      expect(AccountBackup.all().map((a) => a.wallets.length), [1, 0, 0, 0]);
    });
  });

  group('saving', () {
    late _Files files;

    setUp(() {
      files = _Files(temp);
      FlutterFileSaver().setFileSaverInstance(files);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (_) async => temp.path,
      );
    });

    test('keeps no copy behind', () async {
      expect(await AccountBackup.save([sara]), isTrue);
      expect(files.saved.values.single, contains(nsec));
      expect(temp.listSync(), isEmpty);
    });

    test('a cancelled save says so and keeps no copy behind', () async {
      files.isCancelled = true;
      expect(await AccountBackup.save([sara]), isFalse);
      expect(temp.listSync(), isEmpty);
    });
  });

  group('the iPhone share sheet', () {
    late String answer;
    late String shared;

    setUp(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        ..setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => temp.path,
        )
        ..setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/share'),
          (call) async {
            final paths = (call.arguments as Map)['paths'] as List;
            shared = File(paths.single as String).readAsStringSync();
            return answer;
          },
        );
    });

    test('gets the file, and no copy is kept after saving', () async {
      answer = 'com.apple.save';
      expect(await AccountBackup.shareFile('my keys'), isTrue);
      expect(shared, 'my keys');
      expect(temp.listSync(), isEmpty);
    });

    test('can still save after going back, then keeps no copy', () async {
      answer = '';
      expect(await AccountBackup.shareFile('my keys'), isFalse);
      expect(temp.listSync(), hasLength(1));

      answer = 'com.apple.save';
      expect(await AccountBackup.shareFile('new keys'), isTrue);
      expect(shared, 'new keys');
      expect(temp.listSync(), isEmpty);
    });
  });

  group('old copies in the Files app', () {
    File old(String name, String text) =>
        File('${temp.path}/$name')..writeAsStringSync(text);

    Future<void> clean({List<AccountBackup>? accounts}) =>
        AccountBackup.removeOldCopies(
          directory: temp,
          accounts: accounts ?? [sara],
        );

    test('are removed when everything in them is still in the app', () async {
      final a = old('keys.txt', 'Secret key: $nsec');
      final b = old('wallet.txt', 'Secret key: $nsec\nNWC secret: $_link\n--');
      await clean();
      expect(a.existsSync(), isFalse);
      expect(b.existsSync(), isFalse);
    });

    test('stay when a key is no longer in the app', () async {
      final lost = Nip19.encodePrivkey(Keychain.generate().private);
      final file = old('keys.txt', 'Secret key: $nsec\nSecret key: $lost');
      await clean();
      expect(file.existsSync(), isTrue);
    });

    test('stay when a wallet is no longer in the app', () async {
      final file =
          old('wallet.txt', 'Secret key: $nsec\nNWC secret: ${_link}2');
      await clean();
      expect(file.existsSync(), isTrue);
    });

    test('stay when signed out, or when nothing in them is known', () async {
      final file = old('keys.txt', 'Secret key: $nsec');
      final note = old('wallet.txt', 'my own note');
      await clean(accounts: []);
      expect(file.existsSync(), isTrue);
      await clean();
      expect(note.existsSync(), isTrue);
    });

    test('other files are never touched', () async {
      final file = old('mine.txt', 'Secret key: $nsec');
      await clean();
      expect(file.existsSync(), isTrue);
    });
  });
}
