import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pull_down_button/pull_down_button.dart';

import '../../common/nostr_features/custom_emojis.dart';
import '../../utils/bot_toast_util.dart';
import '../../utils/utils.dart';
import 'custom_emoji_text.dart';
import 'dotted_container.dart';
import 'emoji_pack_editor.dart';
import 'fluid_glass_tab_bar.dart';
import 'fluid_pull_down_button.dart';
import 'fluid_sheet.dart';
import 'modal_sheet_container.dart';

enum _PackTab { mine, following, newest }

Future<void> showEmojiPacksSheet(BuildContext context) async {
  final signer = currentSigner;
  if (signer == null) {
    return;
  }
  await showAppModalSheet<void>(
    context: context,
    backgroundColor: kTransparent,
    builder: (_) => _EmojiPacksSheet(pubkey: signer.getPublicKey()),
  );
}

class _EmojiPacksSheet extends StatefulWidget {
  const _EmojiPacksSheet({required this.pubkey});

  final String pubkey;

  @override
  State<_EmojiPacksSheet> createState() => _EmojiPacksSheetState();
}

class _EmojiPacksSheetState extends State<_EmojiPacksSheet>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _search = TextEditingController();
  final _scroll = ScrollController();
  final _following = <CustomEmojiPack>[];
  final _newest = <String, CustomEmojiPack>{};
  static const _followingPageSize = 20;

  _PackTab _tab = _PackTab.mine;
  EmojiLibrary? _library;
  Map<String, int>? _ranking;
  Future<Map<String, int>>? _rankingRequest;
  List<CustomEmojiPack> _matches = [];
  Set<String> _saved = {};
  int _followingOffset = 0;
  int? _until;
  bool _loadedNewest = false;
  bool _loadingMine = true;
  bool _loadingFollowing = false;
  bool _loadingNewest = false;
  bool _searching = false;
  bool _searchFailed = false;
  bool _busy = false;
  final _failed = <_PackTab>{};
  Timer? _debounce;
  int _searchRevision = 0;
  int _libraryRevision = 0;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: _PackTab.values.length, vsync: this);
    unawaited(_loadMine());
    _scroll.addListener(() {
      if (_scroll.position.extentAfter < 240 && _search.text.trim().isEmpty) {
        unawaited(_loadPage());
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _tabs.dispose();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadMine({bool refresh = false}) async {
    final revision = ++_libraryRevision;
    final cached = CustomEmojiRepository.cachedLibrary(widget.pubkey);
    setState(() {
      if (cached != null) {
        _library = cached;
        _saved = cached.saved;
      }
      _loadingMine = cached == null;
      _failed.remove(_PackTab.mine);
    });
    try {
      final library =
          await CustomEmojiRepository.load(widget.pubkey, refresh: refresh);
      if (mounted && revision == _libraryRevision) {
        setState(() {
          _library = library;
          _saved = library.saved;
        });
      }
    } catch (_) {
      if (revision == _libraryRevision) {
        _failed.add(_PackTab.mine);
      }
    } finally {
      if (mounted && revision == _libraryRevision) {
        setState(() => _loadingMine = false);
      }
    }
  }

  Future<Map<String, int>> _loadRanking() async {
    final cached = _ranking;
    if (cached != null) {
      return cached;
    }
    final request = _rankingRequest ??= CustomEmojiRepository.following(
      widget.pubkey,
      List.of(contactListCubit.contacts),
    );
    try {
      final ranking = await request;
      _ranking = ranking;
      return ranking;
    } finally {
      if (_rankingRequest == request) {
        _rankingRequest = null;
      }
    }
  }

  Future<void> _loadPage() async {
    if (_tab == _PackTab.following) {
      if (_loadingFollowing ||
          (_ranking != null && _followingOffset >= _ranking!.length)) {
        return;
      }
      setState(() => _loadingFollowing = true);
      try {
        final ranking = await _loadRanking();
        if (!mounted) {
          return;
        }
        final addresses = ranking.keys
            .skip(_followingOffset)
            .take(_followingPageSize)
            .toList();
        final packs = await CustomEmojiRepository.followingPage(addresses);
        if (mounted) {
          setState(() {
            _following.addAll(packs);
            _followingOffset += addresses.length;
            _failed.remove(_PackTab.following);
          });
        }
      } catch (_) {
        _failed.add(_PackTab.following);
      } finally {
        if (mounted) {
          setState(() => _loadingFollowing = false);
          _fillPage(_PackTab.following);
        }
      }
    } else if (_tab == _PackTab.newest) {
      if (_loadingNewest || (_loadedNewest && _until == null)) {
        return;
      }
      setState(() => _loadingNewest = true);
      try {
        final page = await CustomEmojiRepository.recent(until: _until);
        if (mounted) {
          setState(() {
            for (final pack in page.packs) {
              _newest.putIfAbsent(pack.address, () => pack);
            }
            _until = page.until;
            _loadedNewest = true;
            _failed.remove(_PackTab.newest);
          });
        }
      } catch (_) {
        _failed.add(_PackTab.newest);
      } finally {
        if (mounted) {
          setState(() => _loadingNewest = false);
          _fillPage(_PackTab.newest);
        }
      }
    }
  }

  void _fillPage(_PackTab tab) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          _tab == tab &&
          !_failed.contains(tab) &&
          _search.text.trim().isEmpty &&
          (!_scroll.hasClients || _scroll.position.extentAfter < 240)) {
        unawaited(_loadPage());
      }
    });
  }

  void _switchTab(_PackTab tab) {
    if (_tab == tab) {
      return;
    }
    if (_tab != _PackTab.mine) {
      FocusScope.of(context).unfocus();
    }
    _tabs.animateTo(tab.index);
    _debounce?.cancel();
    _searchRevision++;
    _search.clear();
    setState(() {
      _tab = tab;
      _searching = false;
      _searchFailed = false;
      _matches = [];
    });
    if ((tab == _PackTab.following && _followingOffset == 0) ||
        (tab == _PackTab.newest && !_loadedNewest)) {
      unawaited(_loadPage());
    }
  }

  void _onSearch(String value) {
    _debounce?.cancel();
    final revision = ++_searchRevision;
    final query = value.trim();
    setState(() {
      _searching = query.isNotEmpty;
      _searchFailed = false;
      _matches = [];
    });
    if (query.isEmpty) {
      _fillPage(_tab);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      final loaded = [..._following, ..._newest.values];
      try {
        Map<String, int> ranking = {};
        if (CustomEmojiRepository.packAddress(query) == null) {
          try {
            ranking = await _loadRanking();
          } catch (_) {
            // Search can still show loaded packs and results from nostr.wine.
          }
        }
        if (!mounted || revision != _searchRevision) {
          return;
        }
        final results =
            await CustomEmojiRepository.search(query, loaded, ranking);
        if (mounted && revision == _searchRevision) {
          setState(() => _matches = results);
        }
      } catch (_) {
        if (mounted && revision == _searchRevision) {
          setState(() {
            _matches = loaded
                .where((pack) => pack.matches(query.toLowerCase()))
                .toList();
            _searchFailed = true;
          });
        }
      } finally {
        if (mounted && revision == _searchRevision) {
          setState(() => _searching = false);
        }
      }
    });
  }

  Future<void> _update(CustomEmojiPack pack, {required bool add}) async {
    final signer = currentSigner;
    if (_busy || signer == null || signer.getPublicKey() != widget.pubkey) {
      return;
    }
    setState(() => _busy = true);
    try {
      if (!await CustomEmojiRepository.updatePack(signer, pack.address,
          add: add, pack: pack)) {
        BotToastUtils.showUnreachableRelaysError();
        return;
      }
      if (mounted) {
        unawaited(_loadMine());
      }
    } on EmojiListUnavailable {
      if (mounted) {
        BotToastUtils.showError(context.t.emojiListUnavailable);
      }
    } catch (_) {
      BotToastUtils.showUnreachableRelaysError();
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _edit([CustomEmojiPack? pack]) async {
    final changed = await showEmojiPackEditor(context, pack: pack);
    if (mounted && (changed ?? false)) {
      await _loadMine();
    }
  }

  Future<void> _delete(CustomEmojiPack pack) async {
    final strings = context.t;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.deleteEmojiPack),
        content: Text(strings.deleteEmojiPackNotice),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(strings.cancel.capitalizeFirst())),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(strings.delete.capitalizeFirst())),
        ],
      ),
    );
    final signer = currentSigner;
    if (!mounted ||
        confirmed != true ||
        signer == null ||
        signer.getPublicKey() != widget.pubkey ||
        _busy) {
      return;
    }
    setState(() => _busy = true);
    var removed = false;
    try {
      removed = await CustomEmojiRepository.deletePack(signer, pack);
      if (!removed) {
        BotToastUtils.showUnreachableRelaysError();
      }
    } on EmojiListUnavailable {
      if (mounted) {
        BotToastUtils.showError(context.t.emojiListUnavailable);
      }
    } catch (_) {
      BotToastUtils.showUnreachableRelaysError();
    } finally {
      if (mounted) {
        if (removed) {
          setState(() {
            _following.removeWhere((entry) => entry.address == pack.address);
            _newest.remove(pack.address);
            _matches.removeWhere((entry) => entry.address == pack.address);
          });
        }
        await _loadMine();
        if (mounted) {
          setState(() => _busy = false);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = context.t;
    final searching = _search.text.trim().isNotEmpty && _tab != _PackTab.mine;
    final packs = searching
        ? _matches
        : switch (_tab) {
            _PackTab.mine => _library?.packs
                    .where((pack) =>
                        _saved.contains(pack.address) ||
                        pack.event.pubkey == widget.pubkey)
                    .toList() ??
                [],
            _PackTab.following => _following,
            _PackTab.newest => _newest.values.toList(),
          };
    final loading = searching
        ? _searching
        : switch (_tab) {
            _PackTab.mine => _loadingMine,
            _PackTab.following => _loadingFollowing,
            _PackTab.newest => _loadingNewest,
          };
    final canLoad = !searching &&
        switch (_tab) {
          _PackTab.mine => false,
          _PackTab.following => _followingOffset < (_ranking?.length ?? 0),
          _PackTab.newest => _until != null,
        };

    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboardInset),
      child: ModalSheetContainer(
        child: SafeArea(
          top: false,
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: SizedBox(
                height: MediaQuery.sizeOf(context).height * 0.74,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ModalBottomSheetAppbar(
                      title: strings.customEmojis,
                      isBack: false,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: kDefaultPadding),
                      child: _buildTabs(context),
                    ),
                    if (_tab != _PackTab.mine)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          kDefaultPadding,
                          kDefaultPadding / 2,
                          kDefaultPadding,
                          0,
                        ),
                        child: TextField(
                          key: ValueKey(_tab),
                          controller: _search,
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            isDense: true,
                            prefixIcon:
                                const Icon(LucideIcons.search, size: 18),
                            hintText: strings.searchEmojiPacks,
                            suffixIcon: _search.text.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: strings.clear.capitalizeFirst(),
                                    icon: const Icon(LucideIcons.x, size: 18),
                                    onPressed: () {
                                      _search.clear();
                                      _onSearch('');
                                    },
                                  ),
                          ),
                          onChanged: _onSearch,
                        ),
                      ),
                    Expanded(
                      child: CustomScrollView(
                        key: ValueKey((_tab, searching)),
                        controller: _scroll,
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        slivers: [
                          if (searching)
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(
                                kDefaultPadding,
                                kDefaultPadding / 2,
                                kDefaultPadding,
                                0,
                              ),
                              sliver: SliverToBoxAdapter(
                                child: Text(
                                  strings.emojiPackSearchScope,
                                  style: theme.textTheme.bodySmall
                                      ?.copyWith(color: theme.hintColor),
                                ),
                              ),
                            ),
                          if (packs.isEmpty && !canLoad)
                            SliverFillRemaining(
                              hasScrollBody: false,
                              child: _emptyState(context,
                                  loading: loading, searching: searching),
                            )
                          else
                            SliverPadding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: kDefaultPadding,
                                vertical: kDefaultPadding / 2,
                              ),
                              sliver: SliverList.builder(
                                itemCount: packs.length + 1,
                                itemBuilder: (context, index) {
                                  if (index == packs.length) {
                                    if (loading) {
                                      return _loader(context);
                                    }
                                    if (_failed.contains(_tab) && canLoad) {
                                      return _retry(context, searching: false);
                                    }
                                    return const SizedBox.shrink();
                                  }
                                  final pack = packs[index];
                                  return _EmojiPackCard(
                                    key: ValueKey(pack.address),
                                    pack: pack,
                                    following: _ranking?[pack.address],
                                    saved: _saved.contains(pack.address),
                                    busy: _busy,
                                    browsing: _tab != _PackTab.mine,
                                    owned: _tab == _PackTab.mine &&
                                        pack.event.pubkey == widget.pubkey,
                                    onToggle: () => _update(pack,
                                        add: !_saved.contains(pack.address)),
                                    onEdit: () => _edit(pack),
                                    onDelete: () => _delete(pack),
                                  );
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (keyboardInset == 0)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          kDefaultPadding,
                          kDefaultPadding / 2,
                          kDefaultPadding,
                          kDefaultPadding / 2,
                        ),
                        child: TextButton.icon(
                          onPressed: _busy ? null : () => _edit(),
                          icon: _busy
                              ? SpinKitCircle(
                                  color: theme.primaryColorDark, size: 18)
                              : const Icon(LucideIcons.plus, size: 18),
                          label: Text(strings.createEmojiPack),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabs(BuildContext context) {
    final strings = context.t;
    final labels = [
      strings.myEmojiPacks,
      strings.following.capitalizeFirst(),
      strings.newEmojiPacks,
    ];

    void select(int index) => _switchTab(_PackTab.values[index]);

    if (isFluid()) {
      return FluidGlassTabBar(
        segmented: true,
        controller: _tabs,
        onTap: select,
        tabs: [for (final label in labels) GlassTab(label: label)],
      );
    }

    final theme = Theme.of(context);
    return TabBar(
      controller: _tabs,
      onTap: select,
      dividerHeight: 0,
      indicatorSize: TabBarIndicatorSize.tab,
      indicatorColor: theme.primaryColor,
      labelStyle:
          theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      tabs: [for (final label in labels) Tab(text: label)],
    );
  }

  Widget _loader(BuildContext context) => Padding(
        padding: const EdgeInsets.all(kDefaultPadding),
        child:
            SpinKitCircle(color: Theme.of(context).primaryColorDark, size: 24),
      );

  Widget _retry(BuildContext context, {required bool searching}) => TextButton(
        onPressed: () {
          if (searching) {
            _onSearch(_search.text);
          } else if (_tab == _PackTab.mine) {
            unawaited(_loadMine(refresh: true));
          } else {
            unawaited(_loadPage());
          }
        },
        child: Text(context.t.retry),
      );

  Widget _emptyState(BuildContext context,
      {required bool loading, required bool searching}) {
    if (loading) {
      return Center(child: _loader(context));
    }
    final strings = context.t;
    if (searching ? _searchFailed : _failed.contains(_tab)) {
      return Center(child: _retry(context, searching: searching));
    }
    final noFollows = !searching &&
        _tab == _PackTab.following &&
        contactListCubit.contacts.isEmpty;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: kDefaultPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: kDefaultPadding / 2,
          children: [
            Text(
              noFollows
                  ? strings.noEmojiPackFollows
                  : _tab == _PackTab.mine
                      ? strings.noCustomEmojis
                      : strings.noEmojiPacksFound,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (noFollows)
              OutlinedButton(
                onPressed: () => _switchTab(_PackTab.newest),
                child: Text(strings.newEmojiPacks),
              ),
          ],
        ),
      ),
    );
  }
}

class _EmojiPackCard extends HookWidget {
  const _EmojiPackCard({
    super.key,
    required this.pack,
    required this.following,
    required this.saved,
    required this.busy,
    required this.browsing,
    required this.owned,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  final CustomEmojiPack pack;
  final int? following;
  final bool saved;
  final bool busy;
  final bool browsing;
  final bool owned;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final strings = context.t;
    final theme = Theme.of(context);
    final metadata = useFuture(useMemoized(
      () => metadataCubit.getAvailableMetadata(pack.event.pubkey),
      [pack.event.pubkey],
    )).data;
    final previews = pack.emojis.take(24).toList();
    final failedImages = useState(<String>{});
    if (browsing &&
        previews.isNotEmpty &&
        previews.every((emoji) => failedImages.value.contains(emoji.image))) {
      return const SizedBox.shrink();
    }
    final details = [
      strings.emojiPackCount(count: pack.emojis.length),
      if (following != null) strings.emojiPackFollowingCount(count: following!),
      if (metadata != null) metadata.getName(),
    ].join(' · ');
    const actionPadding =
        EdgeInsets.symmetric(horizontal: kDefaultPadding / 1.5);

    return Card(
      margin: const EdgeInsets.only(bottom: kDefaultPadding / 2),
      elevation: 0,
      color: theme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kDefaultPadding / 1.5),
        side: BorderSide(color: theme.dividerColor, width: 0.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(kDefaultPadding / 1.5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: kDefaultPadding / 2,
          children: [
            Row(
              spacing: kDefaultPadding / 4,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: kDefaultPadding / 4,
                    children: [
                      Text(
                        pack.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        details,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: theme.hintColor),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (saved)
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(padding: actionPadding),
                    onPressed: busy ? null : onToggle,
                    child: Text(strings.remove),
                  )
                else
                  TextButton(
                    style: TextButton.styleFrom(padding: actionPadding),
                    onPressed: busy ? null : onToggle,
                    child: Text(strings.add.capitalizeFirst()),
                  ),
                if (owned)
                  FluidPullDownButton(
                    itemBuilder: (_) => [
                      PullDownMenuItem(
                        title: strings.edit.capitalizeFirst(),
                        icon: LucideIcons.pencil,
                        onTap: onEdit,
                      ),
                      PullDownMenuItem(
                        title: strings.delete.capitalizeFirst(),
                        icon: LucideIcons.trash2,
                        isDestructive: true,
                        onTap: onDelete,
                      ),
                    ],
                    buttonBuilder: (_, showMenu) => IconButton(
                      tooltip: strings.more,
                      icon: const Icon(LucideIcons.ellipsis, size: 20),
                      onPressed: busy ? null : showMenu,
                    ),
                  ),
              ],
            ),
            Wrap(
              spacing: kDefaultPadding / 4,
              runSpacing: kDefaultPadding / 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final emoji in previews)
                  if (!failedImages.value.contains(emoji.image))
                    Tooltip(
                      message: emoji.token,
                      child: CustomEmojiImage(
                        emoji,
                        size: 24,
                        showFallback: false,
                        onError: browsing
                            ? () {
                                if (context.mounted) {
                                  failedImages.value = {
                                    ...failedImages.value,
                                    emoji.image
                                  };
                                }
                              }
                            : null,
                      ),
                    ),
                if (pack.emojis.length > previews.length)
                  Text('+${pack.emojis.length - previews.length}',
                      style: theme.textTheme.bodySmall),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
