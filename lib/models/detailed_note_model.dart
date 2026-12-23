// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../utils/utils.dart';
import 'app_models/diverse_functions.dart';
import 'flash_news_model.dart';

final Expando<Map<String, String>> _emojiCache = Expando();

class DetailedNoteModel extends Equatable implements BaseEventModel {
  @override
  final String id;
  @override
  final String pubkey;
  final String content;
  @override
  final DateTime createdAt;
  final bool isRoot;
  final bool isQuote;
  final String replyTo;
  final String stringifiedEvent;
  final List<String> pTags;
  final bool isPaid;
  final bool isPremium;
  final String? originId;
  final bool? isOriginEtag;
  final int kind;
  final int? rootKind;
  final String? rootPubkey;
  final String? rootId;
  final String? rootAddress;

  const DetailedNoteModel({
    required this.id,
    required this.pubkey,
    required this.content,
    required this.createdAt,
    required this.isRoot,
    required this.isQuote,
    required this.replyTo,
    required this.stringifiedEvent,
    required this.pTags,
    required this.isPaid,
    this.isPremium = false,
    this.originId,
    this.isOriginEtag,
    required this.kind,
    this.rootKind,
    this.rootPubkey,
    this.rootId,
    this.rootAddress,
  });

  String getYakiHonneUrl() {
    return '${baseUrl}notes/${Nip19.encodeNote(id)}';
  }

  Map<String, String> get emojis {
    final cached = _emojiCache[this];

    if (cached != null) {
      return cached;
    }

    final parsed = _parseEmojis();
    _emojiCache[this] = parsed;
    return parsed;
  }

  bool get isNip84Highlight => kind == EventKind.HIGHLIGHT;

  List<List<String>> get eventTags => _eventTags;

  /// The source tag NIP-84 asks publishers to include. Prefer structured and
  /// URL sources, then fall back to nostr-native event/address references.
  String? get highlightSource {
    return highlightSourceTag?[1];
  }

  List<String>? get highlightSourceTag {
    for (final tag in _eventTags) {
      if (tag.length > 1 &&
          (tag.first == 'i' ||
              tag.first == 'r' ||
              tag.first == 'e' ||
              tag.first == 'a') &&
          tag[1].isNotEmpty) {
        return tag;
      }
    }
    return null;
  }

  /// The surrounding source text carried by a NIP-84 highlight. Legacy
  /// TextQuoteSelector tags are supported alongside the standard `context`
  /// tag emitted by this client.
  List<String>? get highlightSurroundingText {
    for (final tag in _eventTags) {
      if (tag.length > 2 &&
          tag.first.toLowerCase() == 'textquoteselector') {
        // Most NIP-84 publishers send [exact, prefix, suffix]; tolerate the
        // shorter [prefix, suffix] form used by early clients as well.
        final before = tag.length > 3 ? tag[2] : tag[1];
        final after = tag.length > 3 ? tag[3] : tag[2];
        if (before.isNotEmpty || after.isNotEmpty) {
          return [before, after];
        }
      }

      if (tag.length > 1 && tag.first.toLowerCase() == 'context') {
        final context = tag[1];
        final selectedOffset = context.indexOf(content);
        if (selectedOffset >= 0) {
          return [
            context.substring(0, selectedOffset),
            context.substring(selectedOffset + content.length),
          ];
        }
      }
    }
    return null;
  }

  /// NIP-84 quote highlights use this as the accompanying note, while the
  /// event content remains the selected source excerpt.
  String? get highlightComment {
    for (final tag in _eventTags) {
      if (tag.length > 1 && tag.first == 'comment' && tag[1].isNotEmpty) {
        return tag[1];
      }
    }
    return null;
  }

  List<List<String>> get _eventTags {
    if (stringifiedEvent.isEmpty) {
      return const [];
    }

    try {
      final json = jsonDecode(stringifiedEvent) as Map<String, dynamic>;
      return (json['tags'] as List<dynamic>)
          .map((tag) =>
              (tag as List<dynamic>).map((item) => item as String).toList())
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Map<String, String> _parseEmojis() {
    if (stringifiedEvent.isEmpty) {
      return const {};
    }

    try {
      final json = jsonDecode(stringifiedEvent) as Map<String, dynamic>;
      final tags = (json['tags'] as List<dynamic>)
          .map((e) => (e as List<dynamic>).map((e) => e as String).toList())
          .toList();
      return parseEmojiTags(tags);
    } catch (_) {
      return const {};
    }
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'pubkey': pubkey,
      'content': content,
      'createdAt': createdAt.toSecondsSinceEpoch(),
      'id': id,
      'isRoot': isRoot,
      'isQuote': isQuote,
      'replyTo': replyTo,
      'originId': originId,
      'stringifiedEvent': stringifiedEvent,
      'pTags': pTags,
      'isPaid': isPaid,
      'isPremium': isPremium,
      'isOriginEtag': isOriginEtag,
      'kind': kind,
      'rootKind': rootKind,
      'rootPubkey': rootPubkey,
      'rootId': rootId,
      'rootAddress': rootAddress,
    };
  }

  factory DetailedNoteModel.fromMap(Map<String, dynamic> map) {
    return DetailedNoteModel(
      id: map['id'],
      pubkey: map['pubkey'],
      content: map['content'],
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt'] * 1000),
      isRoot: map['isRoot'],
      isQuote: map['isQuote'],
      replyTo: map['replyTo'],
      stringifiedEvent: map['stringifiedEvent'],
      pTags: List<String>.from(map['pTags']),
      originId: map['originId'],
      isOriginEtag: map['isOriginEtag'],
      isPaid: map['isPaid'],
      isPremium: map['isPremium'] ?? false,
      kind: map['kind'] ?? EventKind.TEXT_NOTE,
      rootKind: map['rootKind'],
      rootPubkey: map['rootPubkey'],
      rootId: map['rootId'],
      rootAddress: map['rootAddress'],
    );
  }

  factory DetailedNoteModel.fromEvent(Event event) {
    bool root = true;
    bool isQuote = false;
    String replyTo = '';
    String? originEventId;
    bool? isOriginEtag;
    bool isPaid = false;
    bool isPremium = false;
    int? rootKind;
    String? rootPubkey;
    String? rootId;
    String? rootAddress;
    String? parentId;

    for (final tag in event.tags) {
      if (tag.isNotEmpty) {
        if (tag.first == 'e') {
          if (tag.length > 3 && (tag[3] == 'reply')) {
            root = false;
            replyTo = tag[1];
          } else if (tag.length > 3 && (tag[3] == 'root')) {
            root = false;
            isOriginEtag = true;
            originEventId = tag[1];
          } else if (event.kind == EventKind.COMMENT) {
            root = false;
            parentId = tag[1];
          }
        } else if (tag.first == 'a' && tag.length > 3 && tag[3] == 'root') {
          root = false;
          isOriginEtag = false;
          originEventId = tag[1];
        } else if (tag.first == 'K') {
          rootKind = int.tryParse(tag[1]);
        } else if (tag.first == 'P') {
          rootPubkey = tag[1];
        } else if (tag.first == 'A') {
          rootAddress = tag[1];
        } else if (tag.first == 'E') {
          rootId = tag[1];
          if (tag.length > 3) {
            rootPubkey = tag[3];
          }
        } else if (tag.first == 'q') {
          isQuote = true;
        } else if (tag.first == FN_ENCRYPTION && tag.length > 1) {
          isPaid = true;
        } else if (tag.first == 'nip63') {
          isPremium = true;
        }
      }
    }

    // Fallback for legacy comments or partial NIP-22
    if (rootKind == null && originEventId != null) {
      if (isOriginEtag != null && !isOriginEtag) {
        // originEventId is a coordinate string: "kind:pubkey:identifier"
        final parts = originEventId.split(':');
        if (parts.length >= 2) {
          rootKind = int.tryParse(parts[0]);
          rootPubkey = parts[1];
          rootAddress = originEventId;
        }
      } else if (isOriginEtag ?? false) {
        rootId = originEventId;
      }
    }

    // NIP-22 (kind 1111): the root lives in the uppercase A/E tags — the
    // lowercase a/e tags point at the parent and carry no root/reply marker,
    // so the loop above leaves originEventId null. Fall back to A, then E.
    if (originEventId == null) {
      if (rootAddress != null) {
        originEventId = rootAddress;
        isOriginEtag = false;
        root = false;
      } else if (rootId != null) {
        originEventId = rootId;
        isOriginEtag = true;
        root = false;
      }
    }

    final hasOrigin = originEventId?.isNotEmpty ?? false;
    if (replyTo.isEmpty &&
        parentId != null &&
        parentId.isNotEmpty &&
        (!hasOrigin || parentId != originEventId)) {
      replyTo = parentId;
    }

    if (replyTo.isNotEmpty &&
        (originEventId?.isNotEmpty ?? false) &&
        replyTo == originEventId) {
      root = false;
      replyTo = '';
    }

    return DetailedNoteModel(
      pubkey: event.pubkey,
      content: event.content,
      originId: originEventId,
      createdAt: DateTime.fromMillisecondsSinceEpoch(event.createdAt * 1000),
      id: event.id,
      isRoot: root,
      replyTo: replyTo,
      isQuote: isQuote,
      stringifiedEvent: event.toJsonString(),
      pTags: event.pTags
          .where(
            (p) => p.isNotEmpty,
          )
          .toList(),
      isPaid: isPaid,
      isPremium: isPremium,
      isOriginEtag: isOriginEtag,
      kind: event.kind,
      rootKind: rootKind,
      rootPubkey: rootPubkey,
      rootId: rootId,
      rootAddress: rootAddress,
    );
  }

  List<String> cleanPtags() {
    return pTags
        .where(
          (element) => element.isNotEmpty,
        )
        .toList();
  }

  List<List<String>> replyData() {
    final noteRoot = isRoot ? id : originId ?? id;

    final root = [
      if (isOriginEtag != null && !isOriginEtag!) 'a' else 'e',
      noteRoot,
      '',
      'root',
    ];

    return [
      root,
      if (!isRoot) ['e', id, '', 'reply'],
    ];
  }

  String toJson() => json.encode(toMap());

  factory DetailedNoteModel.fromJson(String note) =>
      DetailedNoteModel.fromMap(jsonDecode(note));

  @override
  List<Object?> get props => [
        id,
        pubkey,
        content,
        createdAt,
        isRoot,
        isQuote,
        replyTo,
        stringifiedEvent,
        pTags,
        isPaid,
        isPremium,
        isOriginEtag,
        kind,
        rootKind,
        rootPubkey,
        rootId,
        rootAddress,
      ];

  @override
  String getScheme() {
    return Nip19.encodeShareableEntity(
      'nevent',
      id,
      [],
      pubkey,
      kind,
    );
  }

  @override
  Future<String> getSchemeWithRelays() async {
    final relays = await getEventSeenOnRelays(id: id, isReplaceable: false);

    return Nip19.encodeShareableEntity(
      'nevent',
      id,
      relays,
      pubkey,
      kind,
    );
  }
}

class RepostModel extends Equatable implements BaseEventModel {
  @override
  final String id;
  @override
  final String pubkey;
  final String content;
  @override
  final DateTime createdAt;
  final Event event;

  const RepostModel({
    required this.id,
    required this.pubkey,
    required this.content,
    required this.createdAt,
    required this.event,
  });

  @override
  List<Object?> get props => [
        id,
        pubkey,
        content,
        createdAt,
        event,
      ];

  factory RepostModel.fromEvent(Event event) {
    return RepostModel(
      id: event.id,
      pubkey: event.pubkey,
      content: event.content,
      createdAt: DateTime.fromMillisecondsSinceEpoch(event.createdAt * 1000),
      event: event,
    );
  }

  Event? getRepostedEvent() {
    try {
      if (event.content.isNotEmpty) {
        return Event.fromJson(jsonDecode(event.content));
      } else {
        return null;
      }
    } catch (_) {
      return null;
    }
  }

  @override
  String getScheme() {
    return '';
  }

  @override
  Future<String> getSchemeWithRelays() async {
    return '';
  }
}
