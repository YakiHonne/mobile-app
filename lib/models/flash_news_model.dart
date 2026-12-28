// ignore_for_file: public_member_api_docs, sort_constructors_first, constant_identifier_names

import 'package:equatable/equatable.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../utils/utils.dart';

const FN_ENCRYPTION = 'yaki_flash_news';
const FN_SEARCH_KEY = 'l';
const FN_SEARCH_VALUE = 'FLASH NEWS';
const UN_SEARCH_VALUE = 'UNCENSORED NOTE';
const UN_SEALED_SEARCH_VALUE = 'SEALED UNCENSORED NOTE';

abstract class BaseEventModel extends Equatable {
  final DateTime createdAt;
  final String pubkey;
  final String id;

  const BaseEventModel({
    required this.createdAt,
    required this.pubkey,
    required this.id,
  });

  @override
  List<Object?> get props => [createdAt, pubkey, id];

  String getScheme();

  Future<String> getSchemeWithRelays();
}

class LightMetadata implements BaseEventModel {
  @override
  final DateTime createdAt;
  @override
  final String pubkey;
  @override
  final String id;

  const LightMetadata({
    required this.createdAt,
    required this.pubkey,
    required this.id,
  });

  factory LightMetadata.fromMetadata(Metadata metadata) {
    return LightMetadata(
      createdAt: DateTime.fromMillisecondsSinceEpoch(metadata.createdAt * 1000),
      pubkey: metadata.pubkey,
      id: metadata.pubkey,
    );
  }

  @override
  bool? get stringify => throw UnimplementedError();

  @override
  List<Object?> get props => [
        createdAt,
        pubkey,
        id,
      ];

  @override
  String getScheme() {
    return Nip19.encodeShareableEntity(
      'nprofile',
      pubkey,
      [],
      '',
      EventKind.METADATA,
    );
  }

  @override
  Future<String> getSchemeWithRelays() async {
    final relays = await getEventSeenOnRelays(id: id, isReplaceable: false);

    return Nip19.encodeShareableEntity(
      'nprofile',
      pubkey,
      relays,
      '',
      EventKind.METADATA,
    );
  }
}
