import 'package:flutter/services.dart';

import '../utils/utils.dart';

class NostrPasswordManager {
  static const MethodChannel _channel = MethodChannel('nostr.credentials');

  static Future<String?> requestSavedNsec() async {
    try {
      final result = await _channel.invokeMethod<Map>('requestCredential', {
        'domain': baseUrl3,
      });

      if (result == null) {
        return null;
      }

      return result['password'];
    } catch (e) {
      return null;
    }
  }
}
