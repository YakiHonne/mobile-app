import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nostr_core_enhanced/models/models.dart';

import '../../../../logic/community_room_cubit/community_room_cubit.dart';
import '../../../../models/app_models/diverse_functions.dart';
import '../../../../utils/utils.dart';
import '../../../widgets/profile_picture.dart';
import 'community_preview_text.dart';

class CommunityMentionList extends StatefulWidget {
  const CommunityMentionList({
    super.key,
    required this.query,
    required this.onSelected,
    this.excludesMembers = false,
  });

  final bool excludesMembers;
  final String query;
  final ValueChanged<Metadata> onSelected;

  @override
  State<CommunityMentionList> createState() => CommunityMentionListState();
}

class CommunityMentionListState extends State<CommunityMentionList> {
  static const int _limit = 8;
  static const int _membersToLoad = 200;
  static const double _rowHeight = kDefaultPadding * 2.4;

  List<Metadata> _people = const [];
  int _request = 0;

  List<String> get _members =>
      context.read<CommunityRoomCubit?>()?.state.members?.pubkeys ?? const [];

  @override
  void initState() {
    super.initState();
    if (!widget.excludesMembers) {
      unawaited(_loadMembers());
    }
    unawaited(_search());
  }

  @override
  void didUpdateWidget(CommunityMentionList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.query != widget.query) {
      unawaited(_search());
    }
  }

  Future<void> _loadMembers() async {
    final missing = _members
        .where((p) => metadataCubit.getMemoryMetadata(p) == null)
        .take(_membersToLoad)
        .toList();
    if (missing.isEmpty) {
      return;
    }
    await metadataCubit.fetchMetadata(missing);
    if (mounted) {
      await _search();
    }
  }

  static final RegExp _hexKey = RegExp(r'^[0-9a-f]{64}$');

  static String? _pubkeyOf(String query) {
    final value =
        query.startsWith('nostr:') ? query.substring(6) : query.trim();
    if (_hexKey.hasMatch(value)) {
      return value;
    }
    return value.startsWith('npub1') || value.startsWith('nprofile1')
        ? communityMentionPubkey(value)
        : null;
  }

  Future<void> _search() async {
    final request = ++_request;
    final query = widget.query.toLowerCase();
    final me = currentSigner?.getPublicKey();
    final found = <String, Metadata>{};
    final excluded = {
      if (widget.excludesMembers)
        ...?context.read<CommunityRoomCubit?>()?.state.people,
    };

    void add(Iterable<Metadata> people) {
      for (final person in people) {
        if (person.pubkey != me &&
            !excluded.contains(person.pubkey) &&
            !isUserMuted(person.pubkey)) {
          found.putIfAbsent(person.pubkey, () => person);
        }
      }
    }

    final typed = widget.excludesMembers ? _pubkeyOf(query) : null;
    if (typed != null) {
      add([
        await metadataCubit.getFutureMetadata(typed) ??
            Metadata.empty(pubkey: typed),
      ]);
      if (mounted && request == _request) {
        setState(() => _people = found.values.toList());
      }
      return;
    }

    if (!widget.excludesMembers) {
      add(
        _members.map(metadataCubit.getMemoryMetadata).nonNulls.where(
              (m) =>
                  m.name.toLowerCase().contains(query) ||
                  m.displayName.toLowerCase().contains(query),
            ),
      );
    }
    if (query.isNotEmpty && found.length < _limit) {
      add(await metadataCubit.searchCacheMetadatasFromContactList(query));
      if (found.length < _limit) {
        add(await metadataCubit.searchCacheMetadatas(query));
      }
    }
    if (mounted && request == _request) {
      setState(() => _people = found.values.take(_limit).toList());
    }
  }

  bool selectFirst() {
    if (_people.isEmpty) {
      return false;
    }
    widget.onSelected(_people.first);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    if (_people.isEmpty) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);

    return Container(
      constraints: const BoxConstraints(maxHeight: _rowHeight * 3.5),
      margin: const EdgeInsets.only(bottom: kDefaultPadding / 2.5),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Color.alphaBlend(theme.cardColor, theme.scaffoldBackgroundColor),
        borderRadius: BorderRadius.circular(kDefaultPadding / 1.25),
        border: Border.all(color: theme.dividerColor, width: 0.5),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: ListView.builder(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          itemExtent: _rowHeight,
          itemCount: _people.length,
          itemBuilder: (context, index) {
            final person = _people[index];
            return InkWell(
              key: ValueKey(person.pubkey),
              onTap: () => widget.onSelected(person),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: kDefaultPadding / 1.5,
                ),
                child: Row(
                  spacing: kDefaultPadding / 2,
                  children: [
                    IgnorePointer(
                      child: ProfilePicture3(
                        size: 30,
                        image: person.picture,
                        pubkey: person.pubkey,
                        padding: 0,
                        strokeWidth: 0,
                        strokeColor: kTransparent,
                        onClicked: () {},
                      ),
                    ),
                    Expanded(
                      child: Text(
                        person.getName(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge!.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
