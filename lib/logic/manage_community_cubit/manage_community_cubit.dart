import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../repositories/communities_repository.dart';
import '../../utils/utils.dart';
import '../community_room_cubit/community_room_cubit.dart';

part 'manage_community_state.dart';

class ManageCommunityCubit extends Cubit<ManageCommunityState> {
  ManageCommunityCubit({
    required CommunityRoomCubit room,
    CommunitiesRepository? repository,
    this.updateTimeout = const Duration(seconds: 4),
  })  : _room = room,
        _repository = repository ?? communitiesRepository,
        super(const ManageCommunityState());

  static const String adminRole = 'admin';
  static const String moderatorRole = 'moderator';

  final CommunityRoomCubit _room;
  final CommunitiesRepository _repository;
  final Duration updateTimeout;

  GroupId get _groupId => _room.state.groupId;

  GroupPreviousTracker get _tracker => _repository.relays.tracker;

  String? get _me => currentSigner?.getPublicKey();

  void setName(String value) => emit(state.copyWith(name: value));

  void setAbout(String value) => emit(state.copyWith(about: value));

  void setPicture(String value) => emit(state.copyWith(picture: value));

  void setBanner(String value) => emit(state.copyWith(banner: value));

  void setInviteOnly({required bool isInviteOnly}) =>
      emit(state.copyWith(isInviteOnly: isInviteOnly));

  void setPost(CommunityPostType type, {required bool isAllowed}) =>
      emit(state.copyWith(posts: {...state.posts, type: isAllowed}));

  Future<ManageResult> saveInfo() => _run(ManageTask.info, () async {
        final edits = state;
        final result = await _edit(
          (info) => _metadata(
            info,
            name: edits.name?.trim(),
            about: edits.about?.trim(),
            picture: edits.picture,
            banner: edits.banner,
          ),
        );
        if (result == ManageResult.done && !isClosed) {
          emit(state.withoutInfoChanges());
        }
        return result;
      });

  Future<ManageResult> saveAccess() => _run(ManageTask.access, () async {
        final edits = state;
        final result = await _edit(
          (info) => _metadata(
            info,
            isInviteOnly: edits.isInviteOnly,
            posts: edits.posts,
          ),
        );
        if (result == ManageResult.done && !isClosed) {
          emit(state.withoutAccessChanges());
        }
        return result;
      });

  GroupEventTemplate _metadata(
    GroupInfo info, {
    String? name,
    String? about,
    String? picture,
    String? banner,
    bool? isInviteOnly,
    Map<CommunityPostType, bool> posts = const {},
  }) {
    final changesAccess = isInviteOnly != null &&
        info.type != CommunityType.subscribers &&
        isInviteOnly != (info.type != CommunityType.public);
    return Nip29Builder.editMetadata(
      info.groupId,
      name: name ?? info.name,
      about: about ?? info.about,
      picture: picture ?? info.picture,
      banner: banner ?? info.banner,
      isPrivate: !changesAccess && info.isPrivate,
      isRestricted: changesAccess ? isInviteOnly : info.isRestricted,
      isClosed: changesAccess ? isInviteOnly : info.isClosed,
      isHidden: info.isHidden,
      supportedKinds: kindsAfter(info, posts),
      keepTags: info.event?.tags ?? const [],
      tracker: _tracker,
    );
  }

  static List<int>? kindsAfter(
    GroupInfo info,
    Map<CommunityPostType, bool> posts,
  ) {
    final changes =
        posts.entries.where((e) => e.key.isAllowedBy(info) != e.value);
    if (changes.isEmpty) {
      return info.supportedKinds;
    }
    final kinds = {...info.supportedKinds ?? Nip29.defaultContentKinds};
    for (final change in changes) {
      change.value
          ? kinds.addAll(change.key.kinds)
          : kinds.removeAll(change.key.kinds);
    }
    return kinds.toList();
  }

  Future<ManageResult> _edit(
    GroupEventTemplate Function(GroupInfo info) template,
  ) async {
    if (!await _room.refreshInfo()) {
      return ManageResult.noAnswer;
    }
    final info = _room.state.info;
    if (info?.event == null) {
      return ManageResult.noAnswer;
    }
    if (!_room.state.isModerator(_me)) {
      return ManageResult.notAllowed;
    }
    return _send(
      template(info!),
      isApplied: (room) => room.info?.event?.id != info.event?.id,
    );
  }

  Future<ManageResult> addMember(String pubkey) =>
      _run(ManageTask.addMember, () async {
        if (!await _room.refreshInfo()) {
          return ManageResult.noAnswer;
        }
        final admins = _room.state.admins;
        if (admins == null || !_room.state.isModerator(_me)) {
          return ManageResult.notAllowed;
        }
        if (_room.state.isListed(pubkey)) {
          return ManageResult.alreadyMember;
        }
        return _send(
          Nip29Builder.addMembers(
            _groupId,
            [pubkey],
            admins: admins,
            tracker: _tracker,
          ),
          alreadyDone: 'members already',
          isApplied: (room) => room.members == null || room.isListed(pubkey),
        );
      });

  Future<ManageResult> setRole(String pubkey, String? role) =>
      _run(ManageTask.member, target: pubkey, () async {
        if (!await _room.refreshInfo()) {
          return ManageResult.noAnswer;
        }
        if (!_room.state.canSetRoles(_me, pubkey)) {
          return ManageResult.notAllowed;
        }
        final roles = [if (role != null) role];
        return _send(
          Nip29Builder.setRoles(_groupId, pubkey, roles, tracker: _tracker),
          isApplied: (room) =>
              room.rolesOf(pubkey).join(',') == roles.join(',') &&
              room.isModerator(pubkey) == roles.isNotEmpty,
        );
      });

  Future<ManageResult> removeMember(String pubkey) =>
      _run(ManageTask.member, target: pubkey, () async {
        if (!await _room.refreshInfo()) {
          return ManageResult.noAnswer;
        }
        if (!_room.state.canRemove(_me, pubkey)) {
          return ManageResult.notAllowed;
        }
        return _send(
          Nip29Builder.removeUsers(_groupId, [pubkey], tracker: _tracker),
          alreadyDone: 'left already',
          isApplied: (room) => !room.isListed(pubkey),
        );
      });

  Future<void> loadInvites() async {
    if (state.invites.isEmpty) {
      emit(state.copyWith(invitesStatus: InvitesStatus.loading));
    }
    final loaded = await _repository.loadInvites(_groupId);
    if (isClosed) {
      return;
    }
    emit(
      loaded == null
          ? state.copyWith(
              invitesStatus: state.invites.isEmpty
                  ? InvitesStatus.failed
                  : InvitesStatus.ready,
            )
          : state.copyWith(
              invites: _merged(state.invites, loaded),
              invitesStatus: InvitesStatus.ready,
            ),
    );
  }

  static List<CommunityInvite> _merged(
    List<CommunityInvite> known,
    List<CommunityInvite> loaded,
  ) {
    final codes = <String>{};
    return [...loaded, ...known].where((i) => codes.add(i.code)).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<String?> createInvite() async {
    String? link;
    await _run(ManageTask.invite, () async {
      link = await _repository.createInviteLink(_groupId);
      final code = link == null ? null : GroupLink.parse(link!)?.inviteCode;
      if (code == null) {
        return ManageResult.refused;
      }
      if (!isClosed) {
        final invite = CommunityInvite(
          code: code,
          createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        );
        emit(
          state.copyWith(
            invites: _merged([invite], state.invites),
            invitesStatus: InvitesStatus.ready,
          ),
        );
      }
      return ManageResult.done;
    });
    return link;
  }

  Future<String?> linkOf(CommunityInvite invite) =>
      _repository.inviteLinkOf(_groupId, invite.code);

  Future<ManageResult> unpin(GroupPin pin) =>
      _run(ManageTask.pin, target: pin.value, () async {
        if (!_room.state.canPin(_me)) {
          return ManageResult.notAllowed;
        }
        return await _room.setPin(pin, isPinned: false)
            ? ManageResult.done
            : ManageResult.refused;
      });

  Future<ManageResult> deleteCommunity() => _run(ManageTask.delete, () async {
        if (!_room.state.isAdmin(_me)) {
          return ManageResult.notAllowed;
        }
        return _resultOf(await _repository.deleteCommunity(_groupId));
      });

  Future<ManageResult> _run(
    ManageTask task,
    Future<ManageResult> Function() action, {
    String? target,
  }) async {
    if (state.isBusy) {
      return ManageResult.notAllowed;
    }
    emit(state.withTask(task, target));
    try {
      return await action();
    } finally {
      if (!isClosed) {
        emit(state.withTask(null));
      }
    }
  }

  Future<ManageResult> _send(
    GroupEventTemplate template, {
    required bool Function(CommunityRoomState room) isApplied,
    String? alreadyDone,
  }) async {
    final sent = await _repository.sendWhileOpen(_groupId, () => template);
    final isDone = sent.isAccepted ||
        (alreadyDone != null &&
            sent.message.toLowerCase().contains(alreadyDone));
    if (!isDone) {
      return _resultOf(sent);
    }
    await _waitUntil(isApplied);
    return ManageResult.done;
  }

  Future<void> _waitUntil(
    bool Function(CommunityRoomState room) isApplied,
  ) async {
    if (_room.isClosed || isApplied(_room.state)) {
      return;
    }
    try {
      await _room.stream.firstWhere(isApplied).timeout(updateTimeout);
    } on TimeoutException {
      await _room.refreshInfo();
    } on StateError {
      return;
    }
  }

  static ManageResult _resultOf(GroupSendResult result) =>
      switch (result.status) {
        GroupSendStatus.accepted => ManageResult.done,
        GroupSendStatus.signFailed => ManageResult.notSigned,
        GroupSendStatus.refused =>
          result.refusal?.code == GroupRefusalCode.authRequired
              ? ManageResult.signInNeeded
              : ManageResult.refused,
        _ => ManageResult.noAnswer,
      };
}
