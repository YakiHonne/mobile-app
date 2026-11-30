import 'dart:async';
import 'dart:math';

import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../common/nostr_features/custom_emojis.dart';
import '../../utils/utils.dart';
import 'custom_emoji_text.dart';
import 'dotted_container.dart';
import 'emoji_packs_sheet.dart';
import 'fluid_sheet.dart';
import 'modal_sheet_container.dart';

typedef EmojiChoice = ({String text, CustomEmoji? custom});

Future<EmojiChoice?> showEmojiPicker(
  BuildContext context, {
  String? pubkey,
  bool standard = true,
}) =>
    showAppModalSheet<EmojiChoice>(
      context: context,
      backgroundColor: kTransparent,
      builder: (context) {
        final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
        return Padding(
          padding: EdgeInsets.only(bottom: keyboardInset),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final height = min(
                constraints.maxHeight * (keyboardInset == 0 ? 0.62 : 1),
                kDefaultPadding * 23,
              );
              return Align(
                alignment: Alignment.bottomCenter,
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints:
                      const BoxConstraints(maxWidth: kDefaultPadding * 24),
                  child: ModalSheetContainer(
                    height: height,
                    child: SafeArea(
                      top: false,
                      child: Column(
                        children: [
                          if (keyboardInset == 0 &&
                              height >= kDefaultPadding * 10)
                            const ModalBottomSheetHandle(),
                          Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.all(kDefaultPadding / 2),
                              child: EmojiPickerPanel(
                                pubkey: pubkey ?? currentSigner?.getPublicKey(),
                                onStandard: standard
                                    ? (emoji) => Navigator.pop(
                                        context, (text: emoji, custom: null))
                                    : null,
                                onCustom: (emoji) => Navigator.pop(
                                  context,
                                  (text: emoji.token, custom: emoji),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );

Future<CustomEmoji?> showCustomEmojiPicker(BuildContext context) async =>
    (await showEmojiPicker(context, standard: false))?.custom;

void insertEmoji(TextEditingController controller, String textToInsert) {
  final text = controller.text;
  final selection = controller.selection;
  final start = selection.isValid ? selection.start : text.length;
  final end = selection.isValid ? selection.end : text.length;
  controller.value = TextEditingValue(
    text: text.replaceRange(start, end, textToInsert),
    selection: TextSelection.collapsed(offset: start + textToInsert.length),
  );
}

void insertCustomEmoji(TextEditingController controller, CustomEmoji emoji) =>
    insertEmoji(controller, '${emoji.token} ');

class EmojiPickerPanel extends HookWidget {
  const EmojiPickerPanel({
    super.key,
    required this.pubkey,
    this.recent,
    this.onStandard,
    this.onCustom,
  });

  final String? pubkey;
  final List<RecentEmoji>? recent;
  final ValueChanged<String>? onStandard;
  final ValueChanged<CustomEmoji>? onCustom;

  static const _standard = 'standard';
  static const _singles = 'singles';
  static const _rowHeight = 42.0;
  static const _tabWidth = 48.0;

  @override
  Widget build(BuildContext context) {
    final active = useState(onStandard != null ? _standard : _singles);
    final search = useState('');
    final searchController = useTextEditingController();
    final scroll = useScrollController();
    final tabScroll = useScrollController();
    final tabJump = useRef(false);
    final revision = useState(0);
    final cached =
        pubkey == null ? null : CustomEmojiRepository.cachedLibrary(pubkey!);
    final future = useMemoized(
      () => pubkey == null ? null : CustomEmojiRepository.load(pubkey!),
      [pubkey, revision.value],
    );
    final result = useFuture(future, initialData: cached, preserveState: false);
    final library = result.data ?? cached;
    final customRecents = useMemoized(
      () => pubkey == null || onCustom == null
          ? const <CustomEmoji>[]
          : CustomEmojiRepository.recentEmojis(pubkey!),
      [pubkey, onCustom != null],
    );

    void pickCustom(CustomEmoji emoji) {
      final account = pubkey;
      if (account != null) {
        unawaited(CustomEmojiRepository.recordRecent(account, emoji));
      }
      onCustom?.call(emoji);
    }

    final recentFuture = useMemoized(
      () => recent == null && onStandard != null
          ? EmojiPickerUtils().getRecentEmojis()
          : null,
      [recent, onStandard != null],
    );
    final recentResult = useFuture(recentFuture);
    final recents = recent ?? recentResult.data;
    final packs = library?.packs
            .where((pack) => library.byPack.containsKey(pack.address))
            .toList() ??
        const <CustomEmojiPack>[];
    final singles = library?.singles ?? const <CustomEmoji>[];
    final canManage = pubkey != null &&
        pubkey == currentSigner?.getPublicKey() &&
        (currentSigner?.canSign() ?? false);
    final useStandard = active.value == _standard && onStandard != null;
    final query = search.value.trim().toLowerCase();
    final showCustomHistory =
        onStandard == null && query.isEmpty && customRecents.isNotEmpty;
    final theme = Theme.of(context);
    final headingHeight = MediaQuery.textScalerOf(context)
            .scale(theme.textTheme.titleSmall?.fontSize ?? 14) *
        1.4;
    final historyHeight = showCustomHistory
        ? _rowHeight + headingHeight + kDefaultPadding / 2
        : 0.0;

    return LayoutBuilder(builder: (context, constraints) {
      final columns = (constraints.maxWidth / _rowHeight).floor().clamp(1, 12);
      final rows = <({String id, String? title, List<CustomEmoji> emojis})>[];
      void addSection(String id, String title, List<CustomEmoji> emojis) {
        final filtered = query.isEmpty || title.toLowerCase().contains(query)
            ? emojis
            : emojis
                .where((emoji) => emoji.token.toLowerCase().contains(query))
                .toList();
        if (filtered.isEmpty) {
          return;
        }
        rows.add((id: id, title: title, emojis: const []));
        for (var i = 0; i < filtered.length; i += columns) {
          rows.add((
            id: id,
            title: null,
            emojis: filtered.sublist(i, min(i + columns, filtered.length)),
          ));
        }
      }

      if (!useStandard || query.isNotEmpty) {
        for (final pack in packs) {
          addSection(pack.address, pack.title, library!.byPack[pack.address]!);
        }
        addSection(_singles, context.t.emojiSingles, singles);
      }

      void selectPack(String id) {
        active.value = id;
        searchController.clear();
        search.value = '';
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted && id != _standard && scroll.hasClients) {
            final index = _sectionIndex(
              id,
              columns,
              packs,
              library?.byPack ?? const {},
            );
            tabJump.value = true;
            scroll.jumpTo((historyHeight + index * _rowHeight)
                .clamp(0.0, scroll.position.maxScrollExtent));
            tabJump.value = false;
          }
        });
      }

      final entries = <({String id, String title, Widget icon})>[
        if (onStandard != null)
          (
            id: _standard,
            title: context.t.standardEmojis,
            icon: const Text('😀')
          ),
        for (final pack in packs)
          (
            id: pack.address,
            title: pack.title,
            icon: CustomEmojiImage(
              CustomEmoji(pack.title, pack.cover ?? pack.emojis.first.image),
              size: 24,
              showFallback: false,
            ),
          ),
        if (singles.isNotEmpty)
          (
            id: _singles,
            title: context.t.emojiSingles,
            icon: const Icon(LucideIcons.smilePlus, size: 20),
          ),
      ];
      final selected =
          active.value == _singles && singles.isEmpty && packs.isNotEmpty
              ? packs.first.address
              : active.value;

      Widget buildRow(BuildContext context, int index) {
        final row = rows[index];
        if (row.title case final title?) {
          return Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(title,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall),
          );
        }
        return Row(
          children: [
            for (final emoji in row.emojis)
              SizedBox(
                width: constraints.maxWidth / columns,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  tooltip: emoji.token,
                  onPressed: onCustom == null ? null : () => pickCustom(emoji),
                  icon: CustomEmojiImage(emoji, size: 32, showFallback: false),
                ),
              ),
          ],
        );
      }

      void updateSearch(String value) {
        search.value = value;
        if (scroll.hasClients) {
          scroll.jumpTo(0);
        }
      }

      return Column(
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: constraints.maxHeight * 0.7),
            child: SingleChildScrollView(
              primary: false,
              padding: const EdgeInsets.only(bottom: kDefaultPadding / 4),
              child: Column(
                spacing: kDefaultPadding / 4,
                children: [
                  TextField(
                    controller: searchController,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      isDense: true,
                      prefixIcon: const Icon(LucideIcons.search, size: 18),
                      hintText: context.t.search.capitalizeFirst(),
                      suffixIcon: search.value.isEmpty
                          ? null
                          : IconButton(
                              tooltip: context.t.clear.capitalizeFirst(),
                              icon: const Icon(LucideIcons.x, size: 18),
                              onPressed: () {
                                searchController.clear();
                                updateSearch('');
                              },
                            ),
                    ),
                    onChanged: updateSearch,
                  ),
                  if (pubkey != null && (entries.isNotEmpty || canManage))
                    DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius:
                            BorderRadius.circular(kDefaultPadding / 1.5),
                        border:
                            Border.all(color: theme.dividerColor, width: 0.5),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: _rowHeight,
                              child: ListView.builder(
                                controller: tabScroll,
                                scrollDirection: Axis.horizontal,
                                itemExtent: _tabWidth,
                                itemCount: entries.length,
                                itemBuilder: (context, index) {
                                  final entry = entries[index];
                                  final isSelected = entry.id == selected;
                                  return IconButton(
                                    tooltip: entry.title,
                                    isSelected: isSelected,
                                    padding: EdgeInsets.zero,
                                    onPressed: () => selectPack(entry.id),
                                    icon: Container(
                                      width: _rowHeight - kDefaultPadding / 4,
                                      height: _rowHeight - kDefaultPadding / 4,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: isSelected
                                            ? theme.dividerColor
                                            : null,
                                      ),
                                      child: entry.icon,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          if (canManage) ...[
                            SizedBox(
                              height: _rowHeight,
                              child: VerticalDivider(
                                width: kDefaultPadding / 4,
                                indent: kDefaultPadding / 4,
                                endIndent: kDefaultPadding / 4,
                                color: theme.dividerColor,
                              ),
                            ),
                            IconButton(
                              tooltip: context.t.manageEmojiPacks,
                              icon: const Icon(LucideIcons.plus, size: 20),
                              onPressed: () async {
                                await showEmojiPacksSheet(context);
                                if (context.mounted) {
                                  active.value =
                                      onStandard != null ? _standard : _singles;
                                  revision.value++;
                                }
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: useStandard
                ? _StandardEmojiGrid(
                    query: query,
                    columns: columns,
                    recent: recents,
                    customRecents: customRecents,
                    onCustom: pickCustom,
                    onSelected: onStandard!,
                    matchingPacks: rows.isEmpty
                        ? null
                        : SliverFixedExtentList.builder(
                            itemExtent: _rowHeight,
                            itemCount: rows.length,
                            itemBuilder: buildRow,
                          ),
                  )
                : NotificationListener<ScrollUpdateNotification>(
                    onNotification: (notification) {
                      if (notification.depth != 0 ||
                          tabJump.value ||
                          query.isNotEmpty ||
                          rows.isEmpty) {
                        return false;
                      }
                      final index =
                          ((notification.metrics.pixels - historyHeight) /
                                  _rowHeight)
                              .floor()
                              .clamp(0, rows.length - 1);
                      final id = notification.metrics.extentAfter <= 1
                          ? rows.last.id
                          : rows[index].id;
                      if (id != active.value) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (!context.mounted ||
                              search.value.isNotEmpty ||
                              !scroll.hasClients) {
                            return;
                          }
                          active.value = id;
                          if (tabScroll.hasClients) {
                            final tab =
                                entries.indexWhere((entry) => entry.id == id);
                            final start = tab * _tabWidth;
                            final position = tabScroll.position;
                            if (start < position.pixels ||
                                start + _tabWidth >
                                    position.pixels +
                                        position.viewportDimension) {
                              tabScroll.jumpTo(
                                  start.clamp(0.0, position.maxScrollExtent));
                            }
                          }
                        });
                      }
                      return false;
                    },
                    child: CustomScrollView(
                      controller: scroll,
                      slivers: [
                        if (showCustomHistory)
                          SliverToBoxAdapter(
                            child: SizedBox(
                              height: historyHeight,
                              child: _EmojiRecentStrip(
                                custom: customRecents,
                                onCustom: pickCustom,
                              ),
                            ),
                          ),
                        if (rows.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: result.connectionState ==
                                      ConnectionState.waiting
                                  ? SpinKitCircle(
                                      color: theme.primaryColorDark, size: 20)
                                  : Text(
                                      result.hasError
                                          ? context.t.emojiListUnavailable
                                          : query.isEmpty
                                              ? context.t.noCustomEmojis
                                              : context.t.noEmojiSearchResults,
                                      textAlign: TextAlign.center,
                                    ),
                            ),
                          )
                        else
                          SliverFixedExtentList.builder(
                            itemExtent: _rowHeight,
                            itemCount: rows.length,
                            itemBuilder: buildRow,
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      );
    });
  }

  int _sectionIndex(String id, int columns, List<CustomEmojiPack> packs,
      Map<String, List<CustomEmoji>> byPack) {
    var index = 0;
    for (final pack in packs) {
      if (pack.address == id) {
        break;
      }
      index += 1 + (byPack[pack.address]!.length / columns).ceil();
    }
    return index;
  }
}

class _StandardEmojiGrid extends StatelessWidget {
  const _StandardEmojiGrid({
    required this.query,
    required this.columns,
    required this.recent,
    required this.onSelected,
    required this.customRecents,
    required this.onCustom,
    this.matchingPacks,
  });

  final String query;
  final int columns;
  final List<RecentEmoji>? recent;
  final ValueChanged<String> onSelected;
  final List<CustomEmoji> customRecents;
  final ValueChanged<CustomEmoji> onCustom;
  final Widget? matchingPacks;

  @override
  Widget build(BuildContext context) => EmojiPicker(
        onEmojiSelected: (_, emoji) => onSelected(emoji.emoji),
        customWidget: (config, state, _) {
          final categories = config.emojiSet!(Localizations.localeOf(context));
          final standard = [
            for (final category in categories)
              ..._category(category, context, state),
          ];
          return CustomScrollView(
            key: ValueKey(query),
            slivers: [
              if (query.isEmpty &&
                  (customRecents.isNotEmpty || (recent?.isNotEmpty ?? false)))
                SliverToBoxAdapter(
                  child: _EmojiRecentStrip(
                    custom: customRecents,
                    onCustom: onCustom,
                    standard: recent ?? const [],
                    onStandard: (emoji) =>
                        state.onEmojiSelected(Category.RECENT, emoji),
                  ),
                ),
              if (matchingPacks case final packs?) packs,
              ...standard,
              if (query.isNotEmpty && standard.isEmpty && matchingPacks == null)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: Text(context.t.noEmojiSearchResults)),
                ),
            ],
          );
        },
      );

  Iterable<Widget> _category(
    CategoryEmoji category,
    BuildContext context,
    EmojiViewState state,
  ) sync* {
    final emojis = query.isEmpty
        ? category.emoji
        : category.emoji
            .where((emoji) =>
                emoji.emoji.contains(query) ||
                emoji.name.toLowerCase().contains(query))
            .toList();
    if (emojis.isEmpty) {
      return;
    }
    yield SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.only(top: kDefaultPadding / 2),
        child: Text(category.category.name.capitalizeFirst(),
            style: Theme.of(context).textTheme.titleSmall),
      ),
    );
    yield SliverGrid.builder(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        mainAxisExtent: EmojiPickerPanel._rowHeight,
      ),
      itemCount: emojis.length,
      itemBuilder: (context, index) {
        final emoji = emojis[index];
        return InkWell(
          onTap: () => state.onEmojiSelected(category.category, emoji),
          child: Center(
              child: Text(emoji.emoji, style: const TextStyle(fontSize: 24))),
        );
      },
    );
  }
}

class _EmojiRecentStrip extends StatelessWidget {
  const _EmojiRecentStrip({
    required this.custom,
    required this.onCustom,
    this.standard = const [],
    this.onStandard,
  });

  final List<CustomEmoji> custom;
  final List<RecentEmoji> standard;
  final ValueChanged<CustomEmoji> onCustom;
  final ValueChanged<Emoji>? onStandard;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: kDefaultPadding / 4,
      children: [
        Text(
          context.t.recent.capitalizeFirst(),
          style: Theme.of(context).textTheme.titleSmall,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        SizedBox(
          height: EmojiPickerPanel._rowHeight,
          child: ListView(
            scrollDirection: Axis.horizontal,
            itemExtent: EmojiPickerPanel._rowHeight,
            children: [
              for (final emoji in custom)
                IconButton(
                  padding: EdgeInsets.zero,
                  tooltip: emoji.token,
                  icon: CustomEmojiImage(emoji, size: 24, showFallback: false),
                  onPressed: () => onCustom(emoji),
                ),
              for (final entry in standard)
                IconButton(
                  padding: EdgeInsets.zero,
                  tooltip: entry.emoji.name,
                  icon: Text(entry.emoji.emoji,
                      style: const TextStyle(fontSize: 24)),
                  onPressed: () => onStandard?.call(entry.emoji),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
