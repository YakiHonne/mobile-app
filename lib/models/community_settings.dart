import 'package:equatable/equatable.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';

enum CommunityNotificationsMode { every, mentions, off }

class CommunitySettings extends Equatable {
  const CommunitySettings({
    this.signInOff = const {},
    this.muted = const {},
    this.lastRead = const {},
    this.unsavedChanges = const {},
    this.notifications = CommunityNotificationsMode.mentions,
    this.newCommunitiesRelay,
    this.waiting = const {},
    this.admins = const {},
    this.moveChecks = const {},
    this.ignoredMoves = const {},
  });

  factory CommunitySettings.fromJson(Map<String, dynamic> json) =>
      CommunitySettings(
        signInOff: _strings(json['sign_in_off']),
        muted: _strings(json['muted']),
        lastRead: {
          for (final entry
              in (json['last_read'] as Map<String, dynamic>? ?? {}).entries)
            if (entry.value is int) entry.key: entry.value as int,
        },
        unsavedChanges: {
          for (final entry
              in (json['unsaved_changes'] as Map<String, dynamic>? ?? {})
                  .entries)
            entry.key: entry.value as String?,
        },
        notifications: CommunityNotificationsMode.values
                .asNameMap()[json['notifications']] ??
            CommunityNotificationsMode.mentions,
        newCommunitiesRelay: json['new_communities_relay'] as String?,
        waiting: {
          for (final entry
              in (json['waiting'] as Map<String, dynamic>? ?? {}).entries)
            if (entry.value is String) entry.key: entry.value as String,
        },
        admins: {
          for (final entry
              in (json['admins'] as Map<String, dynamic>? ?? {}).entries)
            entry.key: _strings(entry.value),
        },
        moveChecks: {
          for (final entry
              in (json['move_checks'] as Map<String, dynamic>? ?? {}).entries)
            if (entry.value is int) entry.key: entry.value as int,
        },
        ignoredMoves: _strings(json['ignored_moves']),
      );

  static const String defaultNewCommunitiesRelay =
      'wss://premium.yakihonne.com';

  final Set<String> signInOff;
  final Set<String> muted;
  final Map<String, int> lastRead;
  final Map<String, String?> unsavedChanges;
  final CommunityNotificationsMode notifications;
  final String? newCommunitiesRelay;
  final Map<String, String> waiting;
  final Map<String, Set<String>> admins;
  final Map<String, int> moveChecks;
  final Set<String> ignoredMoves;

  Set<String> adminsOf(GroupId groupId) => admins[keyOf(groupId)] ?? const {};

  int moveCheckOf(GroupId groupId) => moveChecks[keyOf(groupId)] ?? 0;

  static String _moveKey(GroupId from, GroupId to) =>
      '${keyOf(from)} ${keyOf(to)}';

  bool isMoveIgnored(GroupId from, GroupId to) =>
      ignoredMoves.contains(_moveKey(from, to));

  CommunitySettings withAdmins(Map<GroupId, Iterable<String>> found) => _copy(
        admins: {
          ...admins,
          for (final entry in found.entries)
            keyOf(entry.key): entry.value.toSet(),
        },
      );

  CommunitySettings withMoveCheck(GroupId groupId, int checkedAt) =>
      _copy(moveChecks: {...moveChecks, keyOf(groupId): checkedAt});

  CommunitySettings withMoveIgnored(GroupId from, GroupId to) =>
      _copy(ignoredMoves: {...ignoredMoves, _moveKey(from, to)});

  CommunitySettings withMoved(GroupId from, GroupId to, String name) {
    final read = lastReadOf(from);
    return withLeft(from).withJoined(to, name)._copy(
          muted: isMuted(from)
              ? ({...muted, keyOf(to)}..remove(keyOf(from)))
              : muted,
          lastRead: read == null ? lastRead : {...lastRead, keyOf(to): read},
        );
  }

  String? waitingCreatorOf(GroupId groupId) => waiting[keyOf(groupId)];

  CommunitySettings withWaiting(GroupId groupId, String creator) =>
      _copy(waiting: {...waiting, keyOf(groupId): creator});

  CommunitySettings withoutWaiting(GroupId groupId) =>
      _copy(waiting: {...waiting}..remove(keyOf(groupId)));

  String get createRelay => newCommunitiesRelay ?? defaultNewCommunitiesRelay;

  static Set<String> _strings(dynamic value) =>
      value is List ? value.whereType<String>().toSet() : const {};

  static String keyOf(GroupId groupId) => "${groupId.relay}'${groupId.id}";

  bool signsInTo(String relay) =>
      !signInOff.contains(GroupId.normalizeRelay(relay));

  bool isMuted(GroupId groupId) => muted.contains(keyOf(groupId));

  int? lastReadOf(GroupId groupId) => lastRead[keyOf(groupId)];

  CommunitySettings withSignIn(String relay, {required bool enabled}) {
    final normalized = GroupId.normalizeRelay(relay);
    return _copy(
      signInOff: enabled
          ? ({...signInOff}..remove(normalized))
          : {...signInOff, normalized},
    );
  }

  CommunitySettings withMuted(GroupId groupId, {required bool isMuted}) {
    final key = keyOf(groupId);
    return _copy(muted: isMuted ? {...muted, key} : ({...muted}..remove(key)));
  }

  CommunitySettings withNotifications(CommunityNotificationsMode mode) =>
      _copy(notifications: mode);

  CommunitySettings withCreateRelay(String relay) =>
      _copy(newCommunitiesRelay: GroupId.normalizeRelay(relay));

  CommunitySettings withLastRead(Map<GroupId, int> read) => _copy(
        lastRead: {
          ...lastRead,
          for (final entry in read.entries) keyOf(entry.key): entry.value,
        },
      );

  CommunitySettings withJoined(GroupId groupId, String name) => _copy(
        unsavedChanges: {...unsavedChanges, keyOf(groupId): name},
      );

  CommunitySettings withLeft(GroupId groupId) => _copy(
        unsavedChanges: {...unsavedChanges, keyOf(groupId): null},
        admins: {...admins}..remove(keyOf(groupId)),
        moveChecks: {...moveChecks}..remove(keyOf(groupId)),
      );

  CommunitySettings withSaved(Map<String, String?> saved) => _copy(
        unsavedChanges: {
          for (final entry in unsavedChanges.entries)
            if (!saved.containsKey(entry.key) || saved[entry.key] != entry.value)
              entry.key: entry.value,
        },
      );

  static GroupsList applyChanges(
    GroupsList list,
    Map<String, String?> changes,
  ) {
    var result = list;
    for (final change in changes.entries) {
      final groupId = GroupId.tryParse(change.key);
      if (groupId == null) {
        continue;
      }
      final name = change.value;
      result = name == null
          ? result.removeGroup(groupId, removeUnusedRelay: true)
          : result.addGroup(groupId, name: name.isEmpty ? null : name);
    }
    return result;
  }

  CommunitySettings _copy({
    Set<String>? signInOff,
    Set<String>? muted,
    Map<String, int>? lastRead,
    Map<String, String?>? unsavedChanges,
    CommunityNotificationsMode? notifications,
    String? newCommunitiesRelay,
    Map<String, String>? waiting,
    Map<String, Set<String>>? admins,
    Map<String, int>? moveChecks,
    Set<String>? ignoredMoves,
  }) =>
      CommunitySettings(
        signInOff: signInOff ?? this.signInOff,
        muted: muted ?? this.muted,
        lastRead: lastRead ?? this.lastRead,
        unsavedChanges: unsavedChanges ?? this.unsavedChanges,
        notifications: notifications ?? this.notifications,
        newCommunitiesRelay: newCommunitiesRelay ?? this.newCommunitiesRelay,
        waiting: waiting ?? this.waiting,
        admins: admins ?? this.admins,
        moveChecks: moveChecks ?? this.moveChecks,
        ignoredMoves: ignoredMoves ?? this.ignoredMoves,
      );

  Map<String, dynamic> toJson() => {
        'sign_in_off': signInOff.toList(),
        'muted': muted.toList(),
        'last_read': lastRead,
        'unsaved_changes': unsavedChanges,
        'notifications': notifications.name,
        if (newCommunitiesRelay != null)
          'new_communities_relay': newCommunitiesRelay,
        'waiting': waiting,
        'admins': admins.map((k, v) => MapEntry(k, v.toList())),
        'move_checks': moveChecks,
        'ignored_moves': ignoredMoves.toList(),
      };

  @override
  List<Object?> get props => [
        signInOff,
        muted,
        lastRead,
        unsavedChanges,
        notifications,
        newCommunitiesRelay,
        waiting,
        admins,
        moveChecks,
        ignoredMoves,
      ];
}
