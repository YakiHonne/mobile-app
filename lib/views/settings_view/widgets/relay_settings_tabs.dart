import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/core/nostr_core_repository.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../../logic/properties_cubit/update_relays_cubit/update_relays_cubit.dart';
import '../../../utils/bot_toast_util.dart';
import '../../../utils/utils.dart';
import '../../communities_view/widgets/community_common.dart';
import '../../widgets/data_providers.dart';
import '../../widgets/fluid_sheet.dart';
import 'properties_relay_list.dart';
import 'relay_actions_sheet.dart';
import 'relay_settings_widgets.dart';

class ContentRelaysTab extends StatelessWidget {
  const ContentRelaysTab({super.key, this.topInset = 0});

  final double topInset;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<UpdateRelaysCubit, UpdateRelaysState>(
        builder: (context, state) {
          final waiting = <String>[];
          final connected = <String>[];
          final offline = <String>[];
          for (final relay in state.relays.keys) {
            if (state.pendingRelays.containsKey(relay) ||
                state.toBeDeleted.contains(relay)) {
              waiting.add(relay);
            } else if (state.activeRelays.contains(relay)) {
              connected.add(relay);
            } else {
              offline.add(relay);
            }
          }

          List<Widget> rows(List<String> relays) => [
                for (final relay in relays)
                  _ContentRelayRow(key: ValueKey(relay), relay: relay),
              ];

          return _RelayTabList(
            topInset: topInset,
            children: [
              _AddRelayCard(
                index: 0,
                description: context.t.rsContentDesc,
                note: context.t.rsContentSaving,
              ),
              if (state.relays.isEmpty) _NoRelays(),
              if (waiting.isNotEmpty)
                RelaySection(
                  title: context.t.rsWaiting,
                  count: waiting.length,
                  dotColor: Theme.of(context).highlightColor,
                  children: rows(waiting),
                ),
              if (connected.isNotEmpty)
                RelaySection(
                  title: context.t.connected,
                  count: connected.length,
                  dotColor: kGreen,
                  children: rows(connected),
                ),
              if (offline.isNotEmpty)
                RelaySection(
                  title: context.t.rsNotConnected,
                  count: offline.length,
                  dotColor: kRed,
                  children: rows(offline),
                ),
              const SizedBox(height: kDefaultPadding / 1.5),
              RelayHint(context.t.fewerRelays),
            ],
          );
        },
      );
}

class _ContentRelayRow extends StatelessWidget {
  const _ContentRelayRow({super.key, required this.relay});

  final String relay;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<UpdateRelaysCubit>();
    final state = cubit.state;
    final marker = state.relays[relay]!;
    final isRemoved = state.toBeDeleted.contains(relay);
    final isPending = state.pendingRelays.containsKey(relay);
    final mode = relayMarkerLabel(context, marker);

    return RelayInfoProvider(
      relay: relay,
      child: (info) => RelaySettingsRow(
        leading: RelayRowAvatar(relay: relay, relayInfo: info),
        title: relayLabel(relay),
        subtitle: isRemoved
            ? context.t.rsWillRemove
            : isPending
                ? '${context.t.rsWillAdd} · $mode'
                : mode,
        subtitleColor: isRemoved ? kRed : null,
        onTap: () => showRelayActions(context, relay: relay, index: 0),
        trailing: isRemoved
            ? [
                RelayRowAction(
                  icon: LucideIcons.undo2,
                  label: context.t.undo.capitalizeFirst(),
                  color: Theme.of(context).primaryColorDark,
                  onTap: () => cubit.setToBeDeleted(relay),
                ),
              ]
            : [
                RelayRowAction(
                  icon: LucideIcons.bookOpen,
                  label: context.t.rsRead,
                  isSelected: marker.isRead,
                  onTap: () => _toggle(context, marker, isRead: true),
                ),
                RelayRowAction(
                  icon: LucideIcons.pencil,
                  label: context.t.rsWrite,
                  isSelected: marker.isWrite,
                  onTap: () => _toggle(context, marker, isRead: false),
                ),
                if (state.relays.length > 1 || isPending)
                  RelayRowAction(
                    icon: LucideIcons.trash2,
                    label: context.t.remove.capitalizeFirst(),
                    onTap: () => cubit.setToBeDeleted(relay),
                  ),
              ],
      ),
    );
  }

  void _toggle(
    BuildContext context,
    ReadWriteMarker marker, {
    required bool isRead,
  }) {
    final reads = isRead ? !marker.isRead : marker.isRead;
    final writes = isRead ? marker.isWrite : !marker.isWrite;
    if (!reads && !writes) {
      BotToastUtils.showWarning(context.t.rsKeepOne);
      return;
    }
    context.read<UpdateRelaysCubit>().updateRelayMarker(
          relay: relay,
          rwMarker: ReadWriteMarker.from(read: reads, write: writes),
        );
  }
}

class MessageRelaysTab extends StatelessWidget {
  const MessageRelaysTab({super.key, this.topInset = 0});

  final double topInset;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<UpdateRelaysCubit, UpdateRelaysState>(
        builder: (context, state) => _InstantRelaysTab(
          topInset: topInset,
          index: 1,
          description: context.t.rsMessagesDesc,
          relays: state.dmRelays,
          activeRelays: state.activeRelays,
          suggestions: DEFAULT_DM_RELAYS,
          onUpdate: (relay, isAdding) => context
              .read<UpdateRelaysCubit>()
              .updateDmRelay(relay: relay, isAdding: isAdding),
        ),
      );
}

class SearchRelaysTab extends StatelessWidget {
  const SearchRelaysTab({super.key, this.topInset = 0});

  final double topInset;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<UpdateRelaysCubit, UpdateRelaysState>(
        builder: (context, state) => _InstantRelaysTab(
          topInset: topInset,
          index: 2,
          description: context.t.rsSearchDesc,
          relays: state.searchRelays,
          activeRelays: state.activeSearchRelays,
          checkedRelays: state.checkedSearchRelays,
          suggestions: DEFAULT_SEARCH_RELAYS,
          onUpdate: (relay, isAdding) => context
              .read<UpdateRelaysCubit>()
              .updateSearchRelay(relay: relay, isAdding: isAdding),
        ),
      );
}

class _InstantRelaysTab extends HookWidget {
  const _InstantRelaysTab({
    required this.topInset,
    required this.index,
    required this.description,
    required this.relays,
    required this.activeRelays,
    required this.suggestions,
    required this.onUpdate,
    this.checkedRelays,
  });

  final double topInset;
  final int index;
  final String description;
  final List<String> relays;
  final List<String> activeRelays;
  final Set<String>? checkedRelays;
  final List<String> suggestions;
  final Future<void> Function(String relay, bool isAdding) onUpdate;

  @override
  Widget build(BuildContext context) {
    final busy = useState<String?>(null);

    Future<void> update(String relay, bool isAdding) async {
      if (busy.value != null) {
        return;
      }
      busy.value = relay;
      try {
        await onUpdate(relay, isAdding);
      } finally {
        if (context.mounted) {
          busy.value = null;
        }
      }
    }

    final connected = <String>[];
    final checking = <String>[];
    final offline = <String>[];
    for (final relay in relays) {
      if (activeRelays.contains(relay)) {
        connected.add(relay);
      } else if (checkedRelays != null && !checkedRelays!.contains(relay)) {
        checking.add(relay);
      } else {
        offline.add(relay);
      }
    }
    final suggested = [
      for (final relay in suggestions)
        if (!relays.contains(relay)) relay,
    ];

    List<Widget> rows(List<String> relays, {bool isSuggested = false}) => [
          for (final relay in relays)
            _InstantRelayRow(
              key: ValueKey(relay),
              relay: relay,
              isSuggested: isSuggested,
              isBusy: busy.value == relay,
              onUpdate: () => unawaited(update(relay, isSuggested)),
              onTap: isSuggested
                  ? null
                  : () => showRelayActions(
                        context,
                        relay: relay,
                        index: index,
                        onRemove: () => unawaited(update(relay, false)),
                      ),
            ),
        ];

    return _RelayTabList(
      topInset: topInset,
      children: [
        _AddRelayCard(
          index: index,
          description: description,
          note: context.t.rsSavedNow,
        ),
        if (relays.isEmpty) _NoRelays(),
        if (connected.isNotEmpty)
          RelaySection(
            title: context.t.connected,
            count: connected.length,
            dotColor: kGreen,
            children: rows(connected),
          ),
        if (checking.isNotEmpty)
          RelaySection(
            title: context.t.rsChecking,
            count: checking.length,
            dotColor: Theme.of(context).highlightColor,
            children: rows(checking),
          ),
        if (offline.isNotEmpty)
          RelaySection(
            title: context.t.rsNotConnected,
            count: offline.length,
            dotColor: kRed,
            children: rows(offline),
          ),
        if (suggested.isNotEmpty)
          RelaySection(
            title: context.t.suggestions,
            children: rows(suggested, isSuggested: true),
          ),
      ],
    );
  }
}

class _InstantRelayRow extends StatelessWidget {
  const _InstantRelayRow({
    super.key,
    required this.relay,
    required this.isSuggested,
    required this.isBusy,
    required this.onUpdate,
    required this.onTap,
  });

  final String relay;
  final bool isSuggested;
  final bool isBusy;
  final VoidCallback onUpdate;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return RelayInfoProvider(
      relay: relay,
      child: (info) => RelaySettingsRow(
        leading: RelayRowAvatar(relay: relay, relayInfo: info),
        title: relayLabel(relay),
        onTap: onTap,
        trailing: [
          if (isBusy)
            SizedBox(
              width: 38,
              height: 44,
              child: SpinKitCircle(color: theme.primaryColorDark, size: 18),
            )
          else
            RelayRowAction(
              icon: isSuggested ? LucideIcons.plus : LucideIcons.trash2,
              label: (isSuggested ? context.t.add : context.t.remove)
                  .capitalizeFirst(),
              color: isSuggested ? theme.primaryColorDark : null,
              onTap: onUpdate,
            ),
        ],
      ),
    );
  }
}

class _RelayTabList extends StatelessWidget {
  const _RelayTabList({required this.topInset, required this.children});

  final double topInset;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.symmetric(
          horizontal: communitySideInset(context, min: kDefaultPadding / 2),
        ).copyWith(
          top: topInset + kDefaultPadding / 4,
          bottom: kDefaultPadding * 2 + MediaQuery.paddingOf(context).bottom,
        ),
        children: children,
      );
}

class _NoRelays extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: kDefaultPadding),
        child: RelaySettingsCard(
          children: [
            RelaySettingsRow.icon(
              icon: FeatureIcons.relays,
              title: context.t.noRelays.capitalizeFirst(),
            ),
          ],
        ),
      );
}

class _AddRelayCard extends StatelessWidget {
  const _AddRelayCard({
    required this.index,
    required this.description,
    required this.note,
  });

  final int index;
  final String description;
  final String note;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: kDefaultPadding / 2,
        children: [
          RelayHint(description),
          RelaySettingsCard(
            children: [
              if (index != 2) _AddressRow(index: index),
              RelaySettingsRow.icon(
                icon: LucideIcons.globe,
                title:
                    index == 2 ? context.t.rsBrowseSearch : context.t.rsBrowse,
                onTap: () => _browse(context),
                trailing: [
                  Icon(
                    LucideIcons.chevronRight,
                    size: 18,
                    color: Theme.of(context).highlightColor,
                  ),
                ],
              ),
            ],
          ),
          RelayHint(note),
        ],
      );

  void _browse(BuildContext context) {
    final cubit = context.read<UpdateRelaysCubit>();
    unawaited(cubit.setOnlineRelays(isSearch: index == 2));
    showAppModalSheet(
      context: context,
      backgroundColor: kTransparent,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: RelaysList(index: index),
      ),
    );
  }
}

class _AddressRow extends HookWidget {
  const _AddressRow({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = useTextEditingController();
    final status = useState(RelayConnectivity.idle);
    final isAdding = useState(false);

    Future<void> check(String text) async {
      if (text.trim().isEmpty) {
        status.value = RelayConnectivity.idle;
        return;
      }
      status.value = RelayConnectivity.searching;
      final isFound =
          await appSettingsManagerCubit.checkRelayConnectivity(text);
      if (!context.mounted || controller.text != text) {
        return;
      }
      status.value =
          isFound ? RelayConnectivity.found : RelayConnectivity.notFound;
    }

    Future<void> add() async {
      if (isAdding.value || status.value != RelayConnectivity.found) {
        return;
      }
      FocusScope.of(context).unfocus();
      isAdding.value = true;
      final cubit = context.read<UpdateRelaysCubit>();
      final relay = getProperRelayUrl(controller.text);
      void clear() {
        if (context.mounted) {
          controller.clear();
          status.value = RelayConnectivity.idle;
        }
      }

      try {
        if (index == 0) {
          await cubit.addTypedRelay(relay, onSuccess: clear);
        } else {
          await cubit.updateDmRelay(
            relay: relay,
            isAdding: true,
            onSuccess: clear,
          );
        }
      } finally {
        if (context.mounted) {
          isAdding.value = false;
        }
      }
    }

    final isBusy =
        isAdding.value || status.value == RelayConnectivity.searching;
    final style = theme.textTheme.labelLarge!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsetsDirectional.only(
              start: kDefaultPadding / 1.5,
              end: kDefaultPadding / 2,
            ),
            child: Row(
              children: [
                SizedBox.square(
                  dimension: RelaySettingsRow.leadingSize,
                  child: Icon(
                    LucideIcons.plus,
                    size: 20,
                    color: theme.highlightColor,
                  ),
                ),
                const SizedBox(width: kDefaultPadding / 2),
                Expanded(
                  child: TextField(
                    controller: controller,
                    enabled: !isAdding.value,
                    autocorrect: false,
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.done,
                    style: style,
                    onChanged: (text) => unawaited(check(text)),
                    onSubmitted: (_) => unawaited(add()),
                    decoration: InputDecoration(
                      hintText: context.t.rsAddHint,
                      hintStyle: style.copyWith(color: theme.highlightColor),
                      filled: false,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                ),
                if (isBusy)
                  SizedBox(
                    width: 38,
                    child: SpinKitCircle(
                      color: theme.primaryColorDark,
                      size: 18,
                    ),
                  )
                else if (status.value == RelayConnectivity.found)
                  TextButton(
                    onPressed: () => unawaited(add()),
                    style: TextButton.styleFrom(
                      backgroundBuilder: (_, __, child) => child!,
                      backgroundColor: kTransparent,
                      foregroundColor: theme.primaryColor,
                      visualDensity: VisualDensity.compact,
                    ),
                    child: Text(
                      context.t.add.capitalizeFirst(),
                      style: style.copyWith(
                        color: theme.primaryColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (status.value == RelayConnectivity.notFound)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: RelaySettingsRow.textStart,
              end: kDefaultPadding / 2,
              bottom: kDefaultPadding / 2,
            ),
            child: Text(
              context.t.rsUnreachable,
              style: theme.textTheme.labelMedium!.copyWith(color: kRed),
            ),
          ),
      ],
    );
  }
}
