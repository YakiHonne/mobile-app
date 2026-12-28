import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:yakihonne/repositories/http_functions_repository.dart';
import 'package:yakihonne/utils/constants.dart';

void main() {
  test('login payload can only be read with the configured checker key',
      () async {
    final checker = Keychain.generate();
    final other = Keychain.generate();
    final user = Keychain.generate();
    dotenv.testLoad(
      fileInput: 'YAKIHONNE_CHECKER_PUBKEY=${checker.public}',
    );

    Map<String, dynamic>? loginBody;
    final dio = Dio()
      ..httpClientAdapter = _FakeAdapter((options) {
        if (options.path == '${apiUrl}login') {
          loginBody = options.data as Map<String, dynamic>;
          return {'is_new': true};
        }
        return {'connectionSecret': 'nostr+walletconnect://abc'};
      });

    final res = await HttpFunctionsRepository.createLightningWallet(
      'maya',
      signupSigner: Bip340EventSigner(user.private, user.public),
      dioOverride: dio,
    );

    expect(res.nwc, 'nostr+walletconnect://abc');
    expect(loginBody?['pubkey'], user.public);

    final password = loginBody!['password'] as String;
    final opened = await Bip340EventSigner(checker.private, checker.public)
        .decrypt44(password, user.public);
    final content = jsonDecode(opened!) as Map<String, dynamic>;
    expect(content['pubkey'], user.public);
    expect(content['sent_at'], isA<int>());

    String? openedByOther;
    try {
      openedByOther = await Bip340EventSigner(other.private, other.public)
          .decrypt44(password, user.public);
    } catch (_) {}
    expect(openedByOther, anyOf(isNull, isEmpty));
  });
}

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.respond);

  final Map<String, dynamic> Function(RequestOptions options) respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString(
      jsonEncode(respond(options)),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
