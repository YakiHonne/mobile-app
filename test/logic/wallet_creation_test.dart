import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakihonne/repositories/http_functions_repository.dart';
import 'package:yakihonne/utils/constants.dart';

void main() {
  group('HttpFunctionsRepository.createLightningWallet', () {
    test('parses Map response and uses 30s wallet timeout', () async {
      RequestOptions? seenOptions;
      final dio = Dio()
        ..httpClientAdapter = _FakeWalletAdapter((options) async {
          seenOptions = options;
          return _jsonBody(200, {
            'connectionSecret': 'nostr+walletconnect://abc?secret=123',
            'lightningAddress': 'maya@wallet.yakihonne.com',
          });
        });

      final res = await HttpFunctionsRepository.createLightningWallet(
        'maya',
        dioOverride: dio,
      );

      expect(seenOptions?.path, '${apiUrl}wallet');
      expect(seenOptions?.receiveTimeout, const Duration(seconds: 30));
      expect(seenOptions?.sendTimeout, const Duration(seconds: 30));
      expect(res.nwc, 'nostr+walletconnect://abc?secret=123');
      expect(res.lightningAddress, 'maya@wallet.yakihonne.com');
      expect(res.reason, isNull);
      expect(res.nameRejected, isFalse);
    });

    test('decodes JSON String body and defaults lightningAddress when omitted',
        () async {
      final dio = Dio()
        ..httpClientAdapter = _FakeWalletAdapter((_) async {
          return _textBody(
            200,
            jsonEncode({'connection_secret': 'nostr+walletconnect://xyz'}),
          );
        });

      final res = await HttpFunctionsRepository.createLightningWallet(
        'maya',
        dioOverride: dio,
      );

      expect(res.nwc, 'nostr+walletconnect://xyz');
      expect(res.lightningAddress, 'maya@wallet.yakihonne.com');
      expect(res.nameRejected, isFalse);
    });

    test('returns unreadable result when 2xx lacks connectionSecret', () async {
      final dio = Dio()
        ..httpClientAdapter = _FakeWalletAdapter(
          (_) async => _jsonBody(200, {'ok': true}),
        );

      final res = await HttpFunctionsRepository.createLightningWallet(
        'maya',
        dioOverride: dio,
      );

      expect(res.nwc, isNull);
      expect(res.reason, isNull);
      expect(res.nameRejected, isFalse);
    });

    test('retries once after auto-login on 401 and succeeds', () async {
      var walletPosts = 0;
      var relogins = 0;
      final dio = Dio()
        ..httpClientAdapter = _FakeWalletAdapter((_) async {
          walletPosts++;
          if (walletPosts == 1) {
            return _jsonBody(401, {'message': 'The user is logged out'});
          }
          return _jsonBody(200, {
            'connectionSecret': 'nostr+walletconnect://retried',
            'lightningAddress': 'maya@wallet.yakihonne.com',
          });
        });

      final res = await HttpFunctionsRepository.createLightningWallet(
        'maya',
        dioOverride: dio,
        reloginOverride: () async {
          relogins++;
          return true;
        },
      );

      expect(walletPosts, 2);
      expect(relogins, 1);
      expect(res.nwc, 'nostr+walletconnect://retried');
      expect(res.nameRejected, isFalse);
    });

    test('surfaces server message on 401 when auto-login fails', () async {
      var walletPosts = 0;
      final dio = Dio()
        ..httpClientAdapter = _FakeWalletAdapter((_) async {
          walletPosts++;
          return _jsonBody(401, {'message': 'The user is logged out'});
        });

      final res = await HttpFunctionsRepository.createLightningWallet(
        'maya',
        dioOverride: dio,
        reloginOverride: () async => false,
      );

      expect(walletPosts, 1);
      expect(res.nwc, isNull);
      expect(res.reason, 'The user is logged out');
      expect(res.nameRejected, isFalse);
    });

    test('marks 409 as nameRejected and preserves server reason', () async {
      final dio = Dio()
        ..httpClientAdapter = _FakeWalletAdapter((_) async {
          return _jsonBody(409, {'reason': 'Wallet limit reached'});
        });

      final res = await HttpFunctionsRepository.createLightningWallet(
        'maya',
        dioOverride: dio,
      );

      expect(res.nwc, isNull);
      expect(res.reason, 'Wallet limit reached');
      expect(res.nameRejected, isTrue);
    });

    test('extracts error field on 500 without marking nameRejected', () async {
      final dio = Dio()
        ..httpClientAdapter = _FakeWalletAdapter((_) async {
          return _jsonBody(500, {'error': 'Upstream wallet outage'});
        });

      final res = await HttpFunctionsRepository.createLightningWallet(
        'maya',
        dioOverride: dio,
      );

      expect(res.nwc, isNull);
      expect(res.reason, 'Upstream wallet outage');
      expect(res.nameRejected, isFalse);
    });
  });
}

ResponseBody _jsonBody(int statusCode, Map<String, dynamic> data) =>
    ResponseBody.fromString(
      jsonEncode(data),
      statusCode,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );

ResponseBody _textBody(int statusCode, String text) =>
    ResponseBody.fromString(
      text,
      statusCode,
      headers: {
        Headers.contentTypeHeader: ['text/plain'],
      },
    );

class _FakeWalletAdapter implements HttpClientAdapter {
  _FakeWalletAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);

  @override
  void close({bool force = false}) {}
}
