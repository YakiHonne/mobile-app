import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../logic/community_room_cubit/community_room_cubit.dart';
import '../../../../models/community_models.dart';
import '../../../../utils/utils.dart';
import '../community_common.dart';
import 'community_chat_rows.dart';
import 'community_event_card.dart';
import 'community_message_tile.dart';

class CommunityChatList extends StatefulWidget {
  const CommunityChatList({
    super.key,
    required this.actions,
    this.topInset = 0,
  });

  final CommunityMessageActions actions;
  final double topInset;

  @override
  State<CommunityChatList> createState() => CommunityChatListState();
}

class CommunityChatListState extends State<CommunityChatList> {
  static const double _nearBottom = 40;
  static const double _jumpButtonAfter = 300;
  static const double _loadOlderBefore = 600;
  static const double _maxAnimatedDistance = 2000;
  static const int _maxJumpSteps = 400;

  static const Key _centerKey = ValueKey('older');

  final ScrollController _scroll = ScrollController();
  final ValueNotifier<bool> _showJump = ValueNotifier(false);
  final ValueNotifier<String?> _highlighted = ValueNotifier(null);
  final Map<String, ({CommunityChatRow row, Widget widget})> _items = {};

  List<CommunityChatRow> _rows = const [];
  CommunityMessage? _pivot;
  Timer? _highlightTimer;
  String? _me;
  int _newer = 0;
  int _messagesCount = 0;
  int _jump = 0;

  CommunityRoomCubit get _cubit => context.read<CommunityRoomCubit>();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _highlightTimer?.cancel();
    _scroll.dispose();
    _showJump.dispose();
    _highlighted.dispose();
    super.dispose();
  }

  void _onScroll() {
    final position = _scroll.position;
    final distance = position.pixels - position.minScrollExtent;
    if (distance > _nearBottom) {
      _pivot ??= _cubit.state.messages.firstOrNull;
    } else if (_newer == 0) {
      _pivot = null;
    }
    _showJump.value = distance > _jumpButtonAfter;
    _loadOlderIfNeeded(position);
  }

  void _loadOlderIfNeeded(ScrollPosition position) {
    if (position.maxScrollExtent - position.pixels < _loadOlderBefore) {
      unawaited(_cubit.loadOlder());
    }
  }

  void _afterMessagesChanged() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) {
        final position = _scroll.position;
        _showJump.value =
            position.pixels - position.minScrollExtent > _jumpButtonAfter;
        _loadOlderIfNeeded(position);
      }
    });
  }

  bool _onScrollEnd(ScrollEndNotification notification) {
    if (notification.depth == 0 && _newer > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scroll.hasClients || _newer == 0) {
          return;
        }
        final position = _scroll.position;
        final distance = position.pixels - position.minScrollExtent;
        if (distance <= _nearBottom && !position.isScrollingNotifier.value) {
          position.correctPixels(distance);
          setState(() => _pivot = null);
        }
      });
    }
    return false;
  }

  void scrollToNewest() {
    if (!_scroll.hasClients) {
      return;
    }
    final position = _scroll.position;
    if (position.pixels - position.minScrollExtent > _maxAnimatedDistance) {
      position.jumpTo(0);
      setState(() => _pivot = null);
      return;
    }
    unawaited(
      position.animateTo(
        position.minScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      ),
    );
  }

  Future<void> openMessage(String id) async {
    final jump = ++_jump;
    for (var step = 0; step < _maxJumpSteps; step++) {
      if (!mounted || jump != _jump || !_scroll.hasClients) {
        return;
      }
      final target = _rows.indexWhere((row) => row.id == id);
      if (target == -1) {
        return;
      }
      final found = _contextOf(id);
      if (found != null && found.mounted) {
        await Scrollable.ensureVisible(
          found,
          alignment: 0.5,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
        _highlight(id);
        return;
      }
      final built = _rows.indexWhere((row) => _contextOf(row.id) != null);
      if (built == -1) {
        return;
      }
      final position = _scroll.position;
      final distance = position.viewportDimension * 0.9;
      final next = (position.pixels + (target > built ? distance : -distance))
          .clamp(position.minScrollExtent, position.maxScrollExtent);
      if (next == position.pixels) {
        return;
      }
      position.jumpTo(next);
      await WidgetsBinding.instance.endOfFrame;
    }
  }

  BuildContext? _contextOf(String id) => _RowKey(this, id).currentContext;

  void _highlight(String id) {
    if (!mounted) {
      return;
    }
    _highlighted.value = id;
    _highlightTimer?.cancel();
    _highlightTimer = Timer(
      const Duration(milliseconds: 1200),
      () => _highlighted.value = null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CommunityRoomCubit, CommunityRoomState>(
      listenWhen: (previous, current) =>
          current.pending.length > previous.pending.length,
      listener: (context, state) => WidgetsBinding.instance
          .addPostFrameCallback((_) => mounted ? scrollToNewest() : null),
      buildWhen: (previous, current) =>
          previous.messages != current.messages ||
          previous.pending != current.pending ||
          previous.isLoadingMessages != current.isLoadingMessages ||
          previous.lastReadAtOpen != current.lastReadAtOpen,
      builder: (context, state) {
        _updateRows(state);
        if (_rows.isEmpty) {
          return state.isLoadingMessages
              ? Center(
                  child: SpinKitCircle(
                    color: Theme.of(context).primaryColorDark,
                    size: 32,
                  ),
                )
              : CommunityNotice(
                  icon: LucideIcons.messageCircle,
                  title: context.t.cmNoMessages,
                );
        }
        return Stack(
          children: [
            Positioned.fill(child: _list()),
            PositionedDirectional(
              end: communitySideInset(context),
              bottom: kDefaultPadding / 1.5,
              child: _jumpButton(context),
            ),
          ],
        );
      },
    );
  }

  void _updateRows(CommunityRoomState state) {
    final me = currentSigner?.getPublicKey();
    if (me != _me) {
      _me = me;
      _items.clear();
    }
    _rows = buildCommunityChatRows(
      messages: state.messages,
      pending: state.pending,
      lastReadAtOpen: state.lastReadAtOpen,
      me: me,
      now: DateTime.now(),
    );
    _newer = newerCommunityRowsCount(_rows, _pivot);
    if (state.messages.length != _messagesCount) {
      _messagesCount = state.messages.length;
      _afterMessagesChanged();
    }
    final ids = {for (final row in _rows) row.id};
    _items.removeWhere((id, _) => !ids.contains(id));
  }

  Widget _list() {
    final newer = _rows.sublist(0, _newer).reversed.toList();
    final older = _rows.sublist(_newer);

    return NotificationListener<ScrollEndNotification>(
      onNotification: _onScrollEnd,
      child: CustomScrollView(
        controller: _scroll,
        reverse: true,
        center: _centerKey,
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          _sliver(newer),
          _sliver(older, key: _centerKey),
          const SliverToBoxAdapter(child: _OlderLoader()),
          SliverToBoxAdapter(child: SizedBox(height: widget.topInset)),
        ],
      ),
    );
  }

  Widget _sliver(List<CommunityChatRow> rows, {Key? key}) {
    final indexes = {for (var i = 0; i < rows.length; i++) rows[i].id: i};
    return SliverPadding(
      key: key,
      padding: EdgeInsets.symmetric(horizontal: communitySideInset(context)),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) => _item(rows[index]),
          childCount: rows.length,
          addAutomaticKeepAlives: false,
          findChildIndexCallback: (key) =>
              key is _RowKey ? indexes[key.id] : null,
        ),
      ),
    );
  }

  Widget _item(CommunityChatRow row) {
    final cached = _items[row.id];
    if (cached != null && cached.row == row) {
      return cached.widget;
    }
    final widget = KeyedSubtree(
      key: _RowKey(this, row.id),
      child: _buildRow(row),
    );
    _items[row.id] = (row: row, widget: widget);
    return widget;
  }

  Widget _buildRow(CommunityChatRow row) => switch (row) {
        CommunityDayRow(:final day) => CommunityChatDivider(day: day),
        CommunityNewMessagesRow() => const CommunityChatDivider(),
        CommunityMessageRow() => _Highlight(
            id: row.id,
            highlighted: _highlighted,
            child: _spaced(
              row.isFirst,
              row.isLast,
              CommunityMessageTile(
                message: row.message,
                me: _me,
                isMine: row.isMine,
                isFirst: row.isFirst,
                isLast: row.isLast,
                actions: widget.actions,
              ),
            ),
          ),
        CommunityPendingRow(:final pending) => _spaced(
            row.isFirst,
            row.isLast,
            CommunityPendingTile(
              pending: pending,
              onRetry: () => unawaited(_cubit.retry(pending)),
              onDiscard: () => _cubit.discard(pending),
            ),
          ),
      };

  Widget _spaced(bool isFirst, bool isLast, Widget child) => Padding(
        padding: EdgeInsets.only(
          top: isFirst ? kDefaultPadding / 3 : kDefaultPadding / 10,
          bottom: isLast ? kDefaultPadding / 3 : kDefaultPadding / 10,
        ),
        child: child,
      );

  Widget _jumpButton(BuildContext context) {
    final theme = Theme.of(context);
    return ValueListenableBuilder(
      valueListenable: _showJump,
      builder: (context, isShown, child) => IgnorePointer(
        ignoring: !isShown,
        child: AnimatedScale(
          duration: const Duration(milliseconds: 200),
          scale: isShown ? 1 : 0,
          child: child,
        ),
      ),
      child: IconButton(
        onPressed: scrollToNewest,
        style: IconButton.styleFrom(
          backgroundColor:
              Color.alphaBlend(theme.cardColor, theme.scaffoldBackgroundColor),
          side: BorderSide(color: theme.dividerColor, width: 0.5),
          shape: const CircleBorder(),
        ),
        icon: Icon(
          LucideIcons.chevronDown,
          size: 20,
          color: theme.primaryColorDark,
        ),
      ),
    );
  }
}

class _RowKey extends GlobalKey {
  const _RowKey(this.owner, this.id) : super.constructor();

  final Object owner;
  final String id;

  @override
  bool operator ==(Object other) =>
      other is _RowKey && identical(other.owner, owner) && other.id == id;

  @override
  int get hashCode => Object.hash(identityHashCode(owner), id);
}

class _Highlight extends StatelessWidget {
  const _Highlight({
    required this.id,
    required this.highlighted,
    required this.child,
  });

  final String id;
  final ValueNotifier<String?> highlighted;
  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: highlighted,
        builder: (context, value, child) => AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          decoration: BoxDecoration(
            color: Theme.of(context)
                .primaryColor
                .withValues(alpha: value == id ? 0.15 : 0),
            borderRadius: BorderRadius.circular(kDefaultPadding / 1.25),
          ),
          child: child,
        ),
        child: child,
      );
}

class _OlderLoader extends StatelessWidget {
  const _OlderLoader();

  @override
  Widget build(BuildContext context) => SizedBox(
        height: kDefaultPadding * 2,
        child: BlocSelector<CommunityRoomCubit, CommunityRoomState, bool>(
          selector: (state) => state.isLoadingOlder,
          builder: (context, isLoading) => isLoading
              ? SpinKitCircle(color: Theme.of(context).primaryColor, size: 20)
              : const SizedBox.shrink(),
        ),
      );
}

class CommunityChatDivider extends StatelessWidget {
  const CommunityChatDivider({super.key, this.day});

  final DateTime? day;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isNew = day == null;
    final color = isNew ? theme.primaryColor : theme.highlightColor;
    final line = Expanded(
      child: Divider(
        height: 1,
        thickness: 0.5,
        color: isNew
            ? theme.primaryColor.withValues(alpha: 0.5)
            : theme.dividerColor,
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: kDefaultPadding / 2.5),
      child: Row(
        spacing: kDefaultPadding / 2,
        children: [
          line,
          Text(
            isNew
                ? context.t.cmNewMessages
                : communityDateLabel(context, day!),
            style: theme.textTheme.labelMedium!.copyWith(color: color),
          ),
          line,
        ],
      ),
    );
  }
}
