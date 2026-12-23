import 'package:equatable/equatable.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';

class CommunitySettings extends Equatable {
  const CommunitySettings({
    this.signInOff = const {},
    this.muted = const {},
    this.lastRead = const {},
    this.unsavedChanges = const {},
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
      );

  final Set<String> signInOff;
  final Set<String> muted;
  final Map<String, int> lastRead;
  final Map<String, String?> unsavedChanges;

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
  }) =>
      CommunitySettings(
        signInOff: signInOff ?? this.signInOff,
        muted: muted ?? this.muted,
        lastRead: lastRead ?? this.lastRead,
        unsavedChanges: unsavedChanges ?? this.unsavedChanges,
      );

  Map<String, dynamic> toJson() => {
        'sign_in_off': signInOff.toList(),
        'muted': muted.toList(),
        'last_read': lastRead,
        'unsaved_changes': unsavedChanges,
      };

  @override
  List<Object?> get props => [signInOff, muted, lastRead, unsavedChanges];
}
