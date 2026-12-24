// ignore_for_file: public_member_api_docs, sort_constructors_first

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../logic/properties_cubit/update_relays_cubit/update_relays_cubit.dart';
import '../../../repositories/nostr_data_repository.dart';
import '../../../utils/utils.dart';
import '../../communities_view/widgets/community_common.dart';
import '../../widgets/custom_icon_buttons.dart';
import '../../widgets/fluid_scaffold.dart';
import '../../widgets/response_snackbar.dart';
import 'relay_settings_tabs.dart';

class RelayUpdateView extends HookWidget {
  RelayUpdateView({super.key, this.initialIndex}) {
    umamiAnalytics.trackEvent(screenName: 'Relays update view');
  }

  static const routeName = '/relayUpdateView';
  static Route route(RouteSettings settings) {
    return CupertinoPageRoute(
      builder: (_) => RelayUpdateView(),
    );
  }

  final int? initialIndex;

  @override
  Widget build(BuildContext context) {
    final controller = useTabController(
      initialLength: 3,
      initialIndex: initialIndex ?? 0,
    );

    return BlocProvider(
      create: (context) => UpdateRelaysCubit(
        nostrRepository: context.read<NostrDataRepository>(),
      ),
      child: BlocSelector<UpdateRelaysCubit, UpdateRelaysState, bool>(
        selector: (state) => state.isSameRelays,
        builder: (context, isSaved) => PopScope(
          canPop: isSaved,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) {
              _confirmLeave(context, () => Navigator.pop(context));
            }
          },
          child: FluidScaffold(
            title: context.t.relays.capitalizeFirst(),
            onBackClicked: () => unawaited(Navigator.maybePop(context)),
            onLogoClicked: () => isSaved
                ? _goHome(context)
                : _confirmLeave(context, () => _goHome(context)),
            body: Column(
              children: [
                Expanded(child: _FloatingTabsBody(controller: controller)),
                _SaveBar(controller: controller),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _goHome(BuildContext context) {
    final homeController =
        context.read<NostrDataRepository>().homeViewController;
    Navigator.popUntil(context, (route) => route.isFirst);
    homeController.add(true);
  }

  void _confirmLeave(BuildContext context, VoidCallback onLeave) {
    unawaited(
      showCupertinoCustomDialogue(
        context: context,
        title: context.t.rsLeaveTitle,
        description: context.t.rsLeaveDesc,
        buttonText: context.t.rsLeave,
        buttonTextColor: kRed,
        onClicked: () {
          Navigator.pop(context);
          onLeave();
        },
      ),
    );
  }
}

class _FloatingTabsBody extends StatelessWidget {
  const _FloatingTabsBody({required this.controller});

  static const double _gap = kDefaultPadding / 2;
  static const double _glassTabsPadding = 20;
  static const double _maxTabsWidth = 500;

  final TabController controller;

  @override
  Widget build(BuildContext context) {
    final isGlass = isFluid();
    final top = isGlass ? fluidScaffoldTopInset(context) : _gap;
    final contentTop = top + CommunityTabs.height + _gap;
    final background = Theme.of(context).scaffoldBackgroundColor;

    return Stack(
      children: [
        Positioned.fill(
          child: TabBarView(
            controller: controller,
            children: [
              ContentRelaysTab(topInset: contentTop),
              MessageRelaysTab(topInset: contentTop),
              SearchRelaysTab(topInset: contentTop),
            ],
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: contentTop,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, top / contentTop, 1],
                  colors: [
                    background,
                    background,
                    background.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: isGlass ? top - _glassTabsPadding : top,
          child: Align(
            child: SizedBox(
              width: math.min(
                MediaQuery.sizeOf(context).width * 0.84,
                _maxTabsWidth,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(300),
                  boxShadow: [
                    if (!isGlass)
                      BoxShadow(
                        color: kBlack.withValues(alpha: 0.12),
                        blurRadius: 12,
                        offset: const Offset(0, 3),
                      ),
                  ],
                ),
                child: CommunityTabs(
                  controller: controller,
                  labels: [
                    context.t.content.capitalizeFirst(),
                    context.t.rsMessages,
                    context.t.search.capitalizeFirst(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SaveBar extends HookWidget {
  const _SaveBar({required this.controller});

  final TabController controller;

  @override
  Widget build(BuildContext context) {
    final index = useListenableSelector(controller, () => controller.index);
    return BlocBuilder<UpdateRelaysCubit, UpdateRelaysState>(
      builder: (context, state) => AnimatedSize(
        duration: const Duration(milliseconds: 200),
        alignment: Alignment.topCenter,
        child: state.isSameRelays || index != 0
            ? const SizedBox(width: double.infinity)
            : SafeArea(
                top: false,
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal:
                        communitySideInset(context, min: kDefaultPadding / 2),
                    vertical: kDefaultPadding / 2,
                  ),
                  child: TextButton(
                    style: communityPrimaryButtonStyle(context),
                    onPressed: () => unawaited(
                      context
                          .read<UpdateRelaysCubit>()
                          .updateRelays(onSuccess: () {}),
                    ),
                    child: Text(
                      context.t.rsSaveChanges(count: state.unsavedCount),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

class SquareIconButton extends StatelessWidget {
  const SquareIconButton({
    super.key,
    required this.onClicked,
    this.icon = FeatureIcons.search,
  });

  final Function() onClicked;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onClicked,
      child: Container(
        height: 48,
        width: 48,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(
            kDefaultPadding / 1.5,
          ),
          color: Theme.of(context).cardColor,
          border: Border.all(
            color: Theme.of(context).dividerColor,
            width: 0.5,
          ),
        ),
        child: CustomIconButton(
          icon: icon,
          size: 18,
          backgroundColor: Theme.of(context).cardColor,
          vd: -2,
          onClicked: onClicked,
        ),
      ),
    );
  }
}

class RelaySearchTextfield extends StatelessWidget {
  const RelaySearchTextfield({
    super.key,
    required this.addRelayController,
    required this.connect,
    required this.formkey,
    required this.addRelay,
    required this.addRelayState,
    required this.isAdd,
  });

  final TextEditingController addRelayController;
  final ValueNotifier<RelayConnectivity> connect;
  final GlobalKey<FormState> formkey;
  final Function() addRelay;
  final ValueNotifier<String> addRelayState;
  final bool isAdd;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: addRelayController,
      style: Theme.of(context).textTheme.bodyMedium,
      decoration: InputDecoration(
        hintText: 'wss://sort.relay.com',
        suffixIcon: connect.value == RelayConnectivity.idle
            ? null
            : connect.value == RelayConnectivity.searching
                ? SizedBox(
                    width: 25,
                    height: 25,
                    child: SpinKitCircle(
                      color: Theme.of(context).primaryColorDark,
                      size: 20,
                    ),
                  )
                : connect.value == RelayConnectivity.found
                    ? TextButton(
                        style: TextButton.styleFrom(
                          backgroundBuilder: (_, __, child) => child!,
                          backgroundColor: kTransparent,
                        ),
                        onPressed: () async {
                          if (formkey.currentState != null &&
                              formkey.currentState!.validate()) {
                            addRelay();
                          }
                        },
                        child: Text(
                          (isAdd ? context.t.add : context.t.connect)
                              .capitalizeFirst(),
                          style:
                              Theme.of(context).textTheme.labelLarge!.copyWith(
                                    color: kGreen,
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                      )
                    : const Icon(
                        LucideIcons.x,
                        color: kRed,
                        size: 18,
                      ),
      ),
      onChanged: (relay) async {
        addRelayState.value = relay;
        connect.value = relay.isEmpty
            ? RelayConnectivity.idle
            : RelayConnectivity.searching;

        if (relay.isNotEmpty) {
          final res =
              await appSettingsManagerCubit.checkRelayConnectivity(relay);

          connect.value =
              res ? RelayConnectivity.found : RelayConnectivity.notFound;
        }
      },
      validator: (value) {
        if (value == null || value.isEmpty) {
          return context.t.invalidRelayUrl.capitalizeFirst();
        }

        return null;
      },
    );
  }
}
