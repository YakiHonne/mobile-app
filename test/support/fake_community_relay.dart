import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

typedef RelayAnswer = ({bool isAccepted, String message});

class FakeCommunityRelay {
  FakeCommunityRelay._(this._server);

  static final String self = 'a' * 64;

  static Future<FakeCommunityRelay> start() async {
    final relay = FakeCommunityRelay._(
      await HttpServer.bind(InternetAddress.loopbackIPv4, 0),
    );
    relay._server.listen(relay._onRequest);
    return relay;
  }

  final HttpServer _server;
  final List<WebSocket> _sockets = [];
  final Map<WebSocket, Map<String, List<Map<String, dynamic>>>> _requests = {};
  final Set<WebSocket> _signedIn = {};
  final List<Map<String, dynamic>> stored = [];
  final List<Map<String, dynamic>> written = [];
  final List<List<dynamic>> received = [];
  bool _isStopped = false;
  bool isPrivate = false;
  bool isSilent = false;
  List<int> supportedNips = [11, 29, 42, 45];
  RelayAnswer Function(Map<String, dynamic> event) onWrite =
      (_) => (isAccepted: true, message: '');

  String get url => 'ws://127.0.0.1:${_server.port}';

  int get signIns => received.where((m) => m[0] == 'AUTH').length;

  Future<void> _onRequest(HttpRequest request) async {
    if (!WebSocketTransformer.isUpgradeRequest(request)) {
      request.response
        ..headers.contentType = ContentType.json
        ..write(
          jsonEncode({
            'name': 'fake',
            'self': self,
            'supported_nips': supportedNips,
          }),
        );
      await request.response.close();
      return;
    }
    final socket = await WebSocketTransformer.upgrade(request);
    _sockets.add(socket);
    _requests[socket] = {};
    _add(socket, jsonEncode(['AUTH', 'c${_sockets.length}']));
    socket.listen(
      (data) => _onMessage(socket, jsonDecode(data as String) as List),
    );
  }

  void _add(WebSocket socket, String data) {
    if (!_isStopped && socket.readyState == WebSocket.open) {
      socket.add(data);
    }
  }

  void _onMessage(WebSocket socket, List<dynamic> message) {
    received.add(message);
    switch (message[0]) {
      case 'REQ':
        final id = message[1] as String;
        final filters = message.skip(2).cast<Map<String, dynamic>>().toList();
        _requests[socket]![id] = filters;
        for (final filter in filters) {
          final found = stored
              .where((e) => _isVisible(socket, e) && _matches(filter, e))
              .toList()
            ..sort(
              (a, b) =>
                  (b['created_at'] as int).compareTo(a['created_at'] as int),
            );
          for (final event in found.take(filter['limit'] as int? ?? 500)) {
            _add(socket, jsonEncode(['EVENT', id, event]));
          }
        }
        _add(socket, jsonEncode(['EOSE', id]));
      case 'COUNT':
        final filter = message[2] as Map<String, dynamic>;
        final count = stored.where((e) => _matches(filter, e)).length;
        _add(
          socket,
          jsonEncode([
            'COUNT',
            message[1],
            {'count': count},
          ]),
        );
      case 'CLOSE':
        _requests[socket]!.remove(message[1]);
      case 'AUTH':
        _signedIn.add(socket);
        _add(socket, jsonEncode(['OK', (message[1] as Map)['id'], true, '']));
      case 'EVENT':
        final event = message[1] as Map<String, dynamic>;
        written.add(event);
        if (isSilent) {
          return;
        }
        final answer = onWrite(event);
        _add(
          socket,
          jsonEncode(['OK', event['id'], answer.isAccepted, answer.message]),
        );
        if (answer.isAccepted) {
          push(event);
        }
    }
  }

  bool _isVisible(WebSocket socket, Map<String, dynamic> event) =>
      !isPrivate || event['kind'] == 39000 || _signedIn.contains(socket);

  static bool _matches(Map<String, dynamic> filter, Map<String, dynamic> e) {
    for (final entry in filter.entries) {
      final value = entry.value;
      final matches = switch (entry.key) {
        'kinds' => (value as List).contains(e['kind']),
        'ids' => (value as List).contains(e['id']),
        'authors' => (value as List).contains(e['pubkey']),
        'since' => (e['created_at'] as int) >= (value as int),
        'until' => (e['created_at'] as int) <= (value as int),
        final key when key.startsWith('#') => (e['tags'] as List).any(
            (t) =>
                (t as List).length > 1 &&
                t[0] == key.substring(1) &&
                (value as List).contains(t[1]),
          ),
        _ => true,
      };
      if (!matches) {
        return false;
      }
    }
    return true;
  }

  void push(Map<String, dynamic> event) {
    stored.add(event);
    _requests.forEach((socket, requests) {
      requests.forEach((id, filters) {
        if (_isVisible(socket, event) &&
            filters.any((f) => _matches(f, event))) {
          _add(socket, jsonEncode(['EVENT', id, event]));
        }
      });
    });
  }

  Future<void> stop() async {
    _isStopped = true;
    for (final socket in _sockets) {
      await socket.close();
    }
    await _server.close(force: true);
  }

  int _lastId = 0;

  Map<String, dynamic> event(
    int kind, {
    String group = 'g',
    String? pubkey,
    int? createdAt,
    String content = '',
    List<List<String>> tags = const [],
  }) =>
      {
        'id': (++_lastId).toRadixString(16).padLeft(8, '0') + '0' * 56,
        'pubkey': pubkey ?? (kind >= 39000 ? self : 'b' * 64),
        'created_at': createdAt ?? 1700000000 + _lastId,
        'kind': kind,
        'tags': [
          [if (kind >= 39000) 'd' else 'h', group],
          ...tags,
        ],
        'content': content,
        'sig': 'c' * 128,
      };
}

Future<void> eventually(FutureOr<bool> Function() check) async {
  final end = DateTime.now().add(const Duration(seconds: 8));
  while (!await check()) {
    if (DateTime.now().isAfter(end)) {
      fail('condition not met in time');
    }
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}
