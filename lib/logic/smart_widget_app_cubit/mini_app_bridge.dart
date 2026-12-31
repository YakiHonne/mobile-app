import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

String? miniAppOriginOf(String? url) {
  final uri = Uri.tryParse(url?.trim().replaceAll('"', '') ?? '');
  if (uri == null || uri.host.isEmpty) {
    return null;
  }
  if (uri.scheme != 'https' && uri.scheme != 'http') {
    return null;
  }
  return uri.origin;
}

String miniAppPubkeyOf(Object? value) {
  final text = value?.toString().trim() ?? '';
  final pubkey = text.startsWith('npub1') ? Nip19.decodePubkey(text) : text;
  return RegExp(r'^[0-9a-f]{64}$').hasMatch(pubkey) ? pubkey : '';
}

class MiniAppOriginGuard {
  String? _origin;
  bool _isRevoked = false;

  String? get origin => _origin;
  bool get isRevoked => _isRevoked;

  void onNavigated(String? url) {
    if (_origin == null || url == null || url.isEmpty) {
      return;
    }
    if (miniAppOriginOf(url) != _origin) {
      _isRevoked = true;
    }
  }

  bool accepts(String? pageOrigin) {
    if (_isRevoked || pageOrigin == null) {
      return false;
    }
    _origin ??= pageOrigin;
    if (_origin != pageOrigin) {
      _isRevoked = true;
      return false;
    }
    return true;
  }

  void reset() {
    _origin = null;
    _isRevoked = false;
  }
}

class MiniAppSignRequest {
  const MiniAppSignRequest({
    required this.origin,
    required this.kind,
    required this.content,
    required this.tags,
    required this.shouldPublish,
  });

  static MiniAppSignRequest? parse({
    required Object? data,
    required String origin,
    required bool shouldPublish,
  }) {
    if (data is! Map) {
      return null;
    }

    final kind = data['kind'];
    final content = data['content'];
    final tags = data['tags'] ?? const [];

    if (kind is! int || content is! String || tags is! List) {
      return null;
    }
    if (tags.any((tag) => tag is! List)) {
      return null;
    }

    return MiniAppSignRequest(
      origin: origin,
      kind: kind,
      content: content,
      tags: [
        for (final tag in tags)
          [for (final item in tag as List) item.toString()],
      ],
      shouldPublish: shouldPublish,
    );
  }

  static const _automaticKinds = {
    EventKind.TEXT_NOTE,
    EventKind.COMMENT,
    EventKind.REACTION,
    EventKind.REPOST,
    EventKind.GENERIC_REPOST,
    EventKind.POLL,
    EventKind.ZAP_REQUEST,
  };

  final String origin;
  final int kind;
  final String content;
  final List<List<String>> tags;
  final bool shouldPublish;

  bool get canSignAutomatically => _automaticKinds.contains(kind);

  String get site => origin.replaceFirst('https://', '');

  Map<String, dynamic> get preview => {
        'kind': kind,
        'content': content,
        'tags': tags,
      };
}
