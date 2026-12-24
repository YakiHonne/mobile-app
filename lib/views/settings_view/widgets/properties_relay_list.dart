// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/models/models.dart';

import '../../../logic/properties_cubit/update_relays_cubit/update_relays_cubit.dart';
import '../../../utils/utils.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/common_thumbnail.dart';
import '../../widgets/data_providers.dart';
import '../../widgets/dotted_container.dart';
import '../../widgets/empty_list.dart';
import '../../widgets/modal_sheet_container.dart';
import 'relay_info_view.dart';
import 'relay_settings_widgets.dart';

class RelaysList extends HookWidget {
  const RelaysList({required this.index, super.key});

  final int index;

  @override
  Widget build(BuildContext context) {
    final searchController = useState('');
    final busy = useState<String?>(null);

    return BlocBuilder<UpdateRelaysCubit, UpdateRelaysState>(
      builder: (context, state) {
        return ModalSheetContainer(
          child: DraggableScrollableSheet(
            initialChildSize: 0.9,
            minChildSize: 0.60,
            maxChildSize: 0.9,
            expand: false,
            builder: (context, scrollController) => Scrollbar(
              controller: scrollController,
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: CustomScrollView(
                  controller: scrollController,
                  slivers: [
                    SliverToBoxAdapter(
                      child: ModalBottomSheetAppbar(
                        title: index == 2
                            ? context.t.rsBrowseSearch
                            : context.t.rsBrowse,
                        isBack: false,
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(
                          kDefaultPadding / 2,
                        ),
                        child: TextField(
                          decoration: InputDecoration(
                            hintText: context.t.searchRelay.capitalizeFirst(),
                          ),
                          onChanged: (text) {
                            searchController.value = text;
                          },
                        ),
                      ),
                    ),
                    _relaysList(context, state, searchController.value, busy),
                    const SliverToBoxAdapter(
                      child: SizedBox(height: kDefaultPadding * 2),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _relaysList(
    BuildContext context,
    UpdateRelaysState state,
    String search,
    ValueNotifier<String?> busy,
  ) {
    if (state.isLoadingOnlineRelays) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(kDefaultPadding * 2),
          child: SpinKitCircle(
            color: Theme.of(context).primaryColorDark,
            size: 32,
          ),
        ),
      );
    }

    if (state.onlineRelays.isEmpty) {
      return SliverToBoxAdapter(
        child: Column(
          children: [
            EmptyList(
              description: context.t.relaysNotReached,
              icon: FeatureIcons.relays,
            ),
            OutlinedButton(
              onPressed: () => context
                  .read<UpdateRelaysCubit>()
                  .setOnlineRelays(isSearch: index == 2),
              child: Text(context.t.tryAgain.capitalizeFirst()),
            ),
          ],
        ),
      );
    }

    final query = search.trim().toLowerCase();
    final relays = [
      for (final relay in state.onlineRelays)
        if (relay.toLowerCase().contains(query)) relay,
    ];

    if (relays.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(kDefaultPadding),
          child: Text(
            context.t.rsNoMatch,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelLarge!.copyWith(
                  color: Theme.of(context).highlightColor,
                ),
          ),
        ),
      );
    }

    final used = switch (index) {
      0 => state.relays.keys.toSet(),
      1 => state.dmRelays.toSet(),
      _ => state.searchRelays.toSet(),
    };

    return SliverList.separated(
      itemCount: relays.length,
      separatorBuilder: (_, __) => const Divider(
        height: 0.5,
        thickness: 0.5,
        indent: RelaySettingsRow.textStart,
      ),
      itemBuilder: (context, i) => _BrowsedRelay(
        key: ValueKey(relays[i]),
        relay: relays[i],
        isUsed: used.contains(relays[i]),
        isBusy: busy.value == relays[i],
        onAdd: () => _add(context, relays[i], busy),
      ),
    );
  }

  Future<void> _add(
    BuildContext context,
    String relay,
    ValueNotifier<String?> busy,
  ) async {
    final cubit = context.read<UpdateRelaysCubit>();
    if (index == 0) {
      cubit.setRelay(relay, textfield: true);
      return;
    }
    if (busy.value != null) {
      return;
    }
    busy.value = relay;
    try {
      await (index == 1
          ? cubit.updateDmRelay(relay: relay, isAdding: true)
          : cubit.updateSearchRelay(relay: relay, isAdding: true));
    } finally {
      if (context.mounted) {
        busy.value = null;
      }
    }
  }
}

class _BrowsedRelay extends StatelessWidget {
  const _BrowsedRelay({
    super.key,
    required this.relay,
    required this.isUsed,
    required this.isBusy,
    required this.onAdd,
  });

  final String relay;
  final bool isUsed;
  final bool isBusy;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return RelayInfoProvider(
      relay: relay,
      child: (info) => RelaySettingsRow(
        leading: RelayImage(
          relay: relay,
          relayInfo: info,
          size: RelaySettingsRow.leadingSize,
        ),
        title: relayLabel(relay),
        subtitle: info == null || info.name == relay || info.name.isEmpty
            ? null
            : info.name,
        onTap: info == null
            ? null
            : () => Navigator.pushNamed(
                  context,
                  RelayInfoView.routeName,
                  arguments: info,
                ),
        trailing: [
          if (isBusy)
            SizedBox(
              width: 38,
              height: 44,
              child: SpinKitCircle(color: theme.primaryColorDark, size: 18),
            )
          else if (isUsed)
            SizedBox(
              width: 38,
              height: 44,
              child: Icon(
                LucideIcons.check,
                size: 17,
                color: theme.highlightColor,
              ),
            )
          else
            RelayRowAction(
              icon: LucideIcons.plus,
              label: context.t.add.capitalizeFirst(),
              color: theme.primaryColorDark,
              onTap: onAdd,
            ),
        ],
      ),
    );
  }
}

class AvailableRelaysList extends HookWidget {
  const AvailableRelaysList({
    super.key,
    required this.onlineRelays,
    required this.setRelay,
    required this.removeRelay,
    this.excludeContantRelays = true,
  });

  final List<String> onlineRelays;
  final Function(String) setRelay;
  final Function(String) removeRelay;
  final bool excludeContantRelays;

  @override
  Widget build(BuildContext context) {
    final searchController = useState('');
    final activeRelays = useState(onlineRelays);

    // Use useFuture instead of FutureBuilder
    final relaysFuture = useMemoized(() => nostrRepository.fetchRelays());
    final relaysSnapshot = useFuture(relaysFuture);

    return ModalSheetContainer(
      child: DraggableScrollableSheet(
        initialChildSize: 0.95,
        minChildSize: 0.60,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => Scrollbar(
          controller: scrollController,
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: CustomScrollView(
              controller: scrollController,
              slivers: [
                _header(context, searchController),
                // Use the snapshot directly instead of FutureBuilder
                if (relaysSnapshot.connectionState == ConnectionState.waiting)
                  _loading(context)
                else if (relaysSnapshot.hasData)
                  _relaysList(relaysSnapshot, searchController, activeRelays)
                else
                  SliverToBoxAdapter(
                    child: EmptyList(
                      description: context.t.relaysNotReached,
                      icon: FeatureIcons.relays,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Builder _relaysList(
    AsyncSnapshot<List<String>> relaysSnapshot,
    ValueNotifier<String> searchController,
    ValueNotifier<List<String>> activeRelays,
  ) {
    return Builder(
      builder: (context) {
        final relays = relaysSnapshot.data!
            .where(
              (relay) => !((searchController.value.trim().isNotEmpty &&
                      !relay.contains(searchController.value.trim())) ||
                  (excludeContantRelays && constantRelays.contains(relay))),
            )
            .toList();

        return SliverPadding(
          padding: const EdgeInsets.symmetric(vertical: kDefaultPadding / 2),
          sliver: SliverList.separated(
            separatorBuilder: (context, index) => const Divider(
              thickness: 0.5,
              indent: kDefaultPadding / 2,
              endIndent: kDefaultPadding / 2,
            ),
            itemBuilder: (context, index) {
              final relay = relays[index];

              final isAvailable = activeRelays.value.contains(relay);

              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: kDefaultPadding / 2,
                  vertical: kDefaultPadding / 8,
                ),
                child: RelayListTile(
                  relay: relay,
                  canRemove: true,
                  isAvailable: isAvailable,
                  setAction: () {
                    if (!isAvailable) {
                      setRelay(relay);
                      activeRelays.value = List<String>.from(
                        activeRelays.value,
                      )..add(relay);
                    } else {
                      removeRelay(relay);
                      activeRelays.value = List<String>.from(
                        activeRelays.value,
                      )..remove(relay);
                    }
                  },
                ),
              );
            },
            itemCount: relays.length,
          ),
        );
      },
    );
  }

  SliverToBoxAdapter _loading(BuildContext context) {
    return SliverToBoxAdapter(
      child: Container(
        height: 20,
        width: 20,
        margin: const EdgeInsets.symmetric(
          vertical: kDefaultPadding,
        ),
        alignment: Alignment.center,
        child: SpinKitCircle(
          color: Theme.of(context).primaryColorDark,
          size: 20,
        ),
      ),
    );
  }

  SliverFloatingHeader _header(
      BuildContext context, ValueNotifier<String> searchController) {
    return SliverFloatingHeader(
      child: Container(
        color: Theme.of(context).scaffoldBackgroundColor,
        padding: const EdgeInsets.symmetric(
          horizontal: kDefaultPadding / 2,
        ),
        child: Column(
          children: [
            const ModalBottomSheetHandle(),
            TextField(
              decoration: InputDecoration(
                hintText: context.t.searchRelay.capitalizeFirst(),
              ),
              onChanged: (text) {
                searchController.value = text;
              },
            ),
          ],
        ),
      ),
    );
  }
}

class RelayListTile extends HookWidget {
  const RelayListTile({
    super.key,
    required this.relay,
    required this.isAvailable,
    required this.setAction,
    required this.canRemove,
  });

  final String relay;
  final bool isAvailable;
  final Function() setAction;
  final bool canRemove;

  @override
  Widget build(BuildContext context) {
    final expandRelayInfo = useState(false);

    return RelayInfoProvider(
      relay: relay,
      child: (relayInfo) => Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: kDefaultPadding / 4,
          vertical: kDefaultPadding / 4,
        ),
        child: Column(
          children: [
            _relayRow(relayInfo, context, expandRelayInfo),
            _relayInfo(expandRelayInfo, relayInfo),
          ],
        ),
      ),
    );
  }

  AnimatedCrossFade _relayInfo(
      ValueNotifier<bool> expandRelayInfo, RelayInfo? relayInfo) {
    return AnimatedCrossFade(
      firstChild: const SizedBox(
        height: 0,
        width: double.infinity,
      ),
      secondChild: GestureDetector(
        onTap: () {
          expandRelayInfo.value = !expandRelayInfo.value;
        },
        child: SizedBox(
          width: double.infinity,
          child: AnimatedCrossFade(
            firstChild: const SizedBox(
              height: 0,
              width: double.infinity,
            ),
            secondChild: relayInfo == null
                ? const SizedBox()
                : Container(
                    margin: const EdgeInsets.only(
                      top: kDefaultPadding / 2,
                    ),
                    child: RelayGeneralInfo(
                      relayInfo: relayInfo,
                    ),
                  ),
            crossFadeState: expandRelayInfo.value
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 300),
          ),
        ),
      ),
      crossFadeState: relayInfo != null
          ? CrossFadeState.showSecond
          : CrossFadeState.showFirst,
      duration: const Duration(milliseconds: 300),
    );
  }

  Row _relayRow(RelayInfo? relayInfo, BuildContext context,
      ValueNotifier<bool> expandRelayInfo) {
    return Row(
      children: [
        RelayImage(
          relay: relay,
          relayInfo: relayInfo,
        ),
        const SizedBox(
          width: kDefaultPadding / 2,
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                relay.split('wss://').last,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                relay,
                maxLines: 2,
                style: Theme.of(context).textTheme.labelMedium!.copyWith(
                      color: Theme.of(context).highlightColor,
                    ),
              ),
            ],
          ),
        ),
        const SizedBox(
          width: kDefaultPadding / 4,
        ),
        if (!isAvailable || (isAvailable && canRemove))
          _addDeleteButton(context),
        if (relayInfo != null) ...[
          const SizedBox(
            width: kDefaultPadding / 4,
          ),
          _expandButton(expandRelayInfo, context),
        ]
      ],
    );
  }

  GestureDetector _expandButton(
      ValueNotifier<bool> expandRelayInfo, BuildContext context) {
    return GestureDetector(
      onTap: () {
        expandRelayInfo.value = !expandRelayInfo.value;
      },
      child: Container(
        width: 40,
        height: 40,
        padding: const EdgeInsets.all(kDefaultPadding / 2),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(
            kDefaultPadding / 2,
          ),
          border: Border.all(
            color: Theme.of(context).dividerColor,
            width: 0.5,
          ),
        ),
        child: RotatedBox(
          quarterTurns: expandRelayInfo.value ? 2 : 4,
          child: AppIcon(
            FeatureIcons.arrowDown,
            size: 17,
            color: Theme.of(context).primaryColorDark,
          ),
        ),
      ),
    );
  }

  GestureDetector _addDeleteButton(BuildContext context) {
    return GestureDetector(
      onTap: setAction,
      behavior: HitTestBehavior.translucent,
      child: Container(
        width: 40,
        height: 40,
        padding: const EdgeInsets.all(kDefaultPadding / 2),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(
            kDefaultPadding / 2,
          ),
          border: Border.all(
            color: Theme.of(context).dividerColor,
            width: 0.5,
          ),
        ),
        child: AppIcon(
          isAvailable ? FeatureIcons.trash : FeatureIcons.addRaw,
          size: 17,
          color: isAvailable ? kRed : Theme.of(context).primaryColorDark,
        ),
      ),
    );
  }
}

class RelayImage extends StatelessWidget {
  const RelayImage({
    super.key,
    required this.relay,
    required this.relayInfo,
    this.backgroundColor,
    this.size = 40,
  });

  final String relay;
  final RelayInfo? relayInfo;
  final Color? backgroundColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size / 4),
        color: backgroundColor ?? Theme.of(context).cardColor,
      ),
      alignment: Alignment.center,
      child: relayInfo != null && relayInfo!.icon.isNotEmpty
          ? CommonThumbnail(
              image: relayInfo!.icon,
              width: size * 0.875,
              height: size * 0.875,
              isRound: true,
              radius: size / 4,
            )
          : Text(
              relay.split('wss://').last.characters.first.capitalizeFirst(),
              textScaler: TextScaler.noScaling,
              style: Theme.of(context).textTheme.titleMedium!.copyWith(
                    fontSize: size < 40 ? size / 2 : null,
                    fontWeight: FontWeight.w900,
                  ),
            ),
    );
  }
}
