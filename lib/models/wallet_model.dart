// ignore_for_file: public_member_api_docs, sort_constructors_first, constant_identifier_names
import 'dart:convert';

import 'package:equatable/equatable.dart';

const NostrWalletConnectKind = 1;

({String wallets, List<String> owners}) dropAlbyWallets(String storedWallets) {
  final owners = <String>[];

  try {
    final data = json.decode(storedWallets) as Map<String, dynamic>;

    for (final owner in data.keys.toList()) {
      final entries = data[owner];
      if (entries is! List) {
        continue;
      }

      final kept = entries.where((entry) => !_isAlbyWallet(entry)).toList();
      if (kept.length != entries.length) {
        data[owner] = kept;
        owners.add(owner);
      }
    }

    if (owners.isNotEmpty) {
      return (wallets: json.encode(data), owners: owners);
    }
  } catch (_) {}

  return (wallets: storedWallets, owners: const []);
}

bool _isAlbyWallet(dynamic entry) =>
    entry is Map && (entry['kind'] == 2 || entry.containsKey('accessToken'));

class WalletModel extends Equatable {
  final String id;
  final int kind;
  final String lud16;

  const WalletModel({
    required this.id,
    required this.kind,
    required this.lud16,
  });

  @override
  List<Object?> get props => [
        id,
        kind,
        lud16,
      ];
}

class NostrWalletConnectModel extends WalletModel {
  final String connectionString;
  final List<String> relays;
  final String secret;
  final String walletPubkey;
  final List<String> permissions;

  const NostrWalletConnectModel({
    required super.id,
    required super.kind,
    required super.lud16,
    required this.connectionString,
    required this.relays,
    required this.secret,
    required this.walletPubkey,
    required this.permissions,
  });

  @override
  List<Object?> get props => [
        id,
        kind,
        connectionString,
        relays,
        secret,
        walletPubkey,
        lud16,
        permissions,
      ];

  NostrWalletConnectModel copyWith({
    String? connectionString,
    List<String>? relays,
    String? secret,
    String? walletPubkey,
    String? lud16,
    List<String>? permissions,
  }) {
    return NostrWalletConnectModel(
      id: id,
      kind: kind,
      connectionString: connectionString ?? this.connectionString,
      relays: relays ?? this.relays,
      secret: secret ?? this.secret,
      walletPubkey: walletPubkey ?? this.walletPubkey,
      lud16: lud16 ?? this.lud16,
      permissions: permissions ?? this.permissions,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'kind': kind,
      'connectionString': connectionString,
      'relays': relays,
      'secret': secret,
      'walletPubkey': walletPubkey,
      'lud16': lud16,
      'permissions': permissions,
    };
  }

  factory NostrWalletConnectModel.fromMap(Map<String, dynamic> map) {
    return NostrWalletConnectModel(
      id: map['id'] as String,
      kind: map['kind'] as int,
      connectionString: map['connectionString'] as String,
      relays: map['relays'] != null
          ? List<String>.from(map['relays'] as List)
          : (map['relay'] != null ? [map['relay'] as String] : []),
      secret: map['secret'] as String,
      walletPubkey: map['walletPubkey'] as String,
      lud16: map['lud16'] as String,
      permissions: List<String>.from(map['permissions'] as List),
    );
  }

  String toJson() => json.encode(toMap());

  factory NostrWalletConnectModel.fromJson(String source) =>
      NostrWalletConnectModel.fromMap(
          json.decode(source) as Map<String, dynamic>);
}

extension WalletModelName on WalletModel {
  String get name {
    if (this is NostrWalletConnectModel) {
      return 'NWC (${(this as NostrWalletConnectModel).lud16.isNotEmpty ? (this as NostrWalletConnectModel).lud16 : '...'})';
    }
    return 'Wallet';
  }
}
