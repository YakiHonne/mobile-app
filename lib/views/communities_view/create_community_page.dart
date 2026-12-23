import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/models/models.dart';

import '../../common/media_handler/media_handler.dart';
import '../../logic/create_community_cubit/create_community_cubit.dart';
import '../../models/app_models/diverse_functions.dart';
import '../../routes/navigator.dart';
import '../../utils/bot_toast_util.dart';
import '../../utils/utils.dart';
import '../subscription_view/pricing/pricing_screen.dart';
import '../widgets/buttons_containers_widgets.dart';
import '../widgets/common_thumbnail.dart';
import '../widgets/dotted_container.dart';
import '../widgets/fluid_scaffold.dart';
import '../widgets/fluid_sheet.dart';
import 'community_page.dart';
import 'widgets/community_common.dart';
import 'widgets/community_sign_in_sheet.dart';

void openCreateCommunity(BuildContext context) => doIfCanSign(
      context: context,
      func: () => YNavigator.pushPage(
        context,
        (_) => const CreateCommunityPage(),
      ),
    );

class CreateCommunityPage extends StatelessWidget {
  const CreateCommunityPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => CreateCommunityCubit(),
        child: const CreateCommunityContent(),
      );
}

class CreateCommunityContent extends StatelessWidget {
  const CreateCommunityContent({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CreateCommunityCubit>();

    return BlocBuilder<CreateCommunityCubit, CreateCommunityState>(
      buildWhen: (previous, current) =>
          previous.step != current.step ||
          previous.isCreating != current.isCreating ||
          previous.canGoOn != current.canGoOn,
      builder: (context, state) {
        final isFirst = state.step == CreateCommunityStep.basics;
        final isLast = state.step == CreateCommunityStep.review;

        return PopScope(
          canPop: isFirst && !state.isCreating,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) {
              cubit.back();
            }
          },
          child: FluidScaffold(
            title: context.t.cmCreateTitle,
            description: _stepLabel(context, state.step),
            leading: _leading(
              context,
              isFirst ? LucideIcons.x : LucideIcons.chevronLeft,
            ),
            actions: const [SizedBox.shrink()],
            body: SafeArea(
              top: false,
              child: Column(
                children: [
                  SizedBox(height: fluidScaffoldTopInset(context)),
                  _Progress(step: state.step),
                  Expanded(
                    child: SingleChildScrollView(
                      key: ValueKey(state.step),
                      padding: const EdgeInsets.all(kDefaultPadding / 1.5),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      child: switch (state.step) {
                        CreateCommunityStep.basics => const _Basics(),
                        CreateCommunityStep.access => const _Access(),
                        CreateCommunityStep.relay => const _Relays(),
                        CreateCommunityStep.review => const _Review(),
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(kDefaultPadding / 1.5),
                    child: SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: TextButton(
                        style: communityPrimaryButtonStyle(context),
                        onPressed: state.canGoOn && !state.isCreating
                            ? () {
                                FocusScope.of(context).unfocus();
                                if (isLast) {
                                  unawaited(_create(context));
                                } else {
                                  cubit.next();
                                }
                              }
                            : null,
                        child: state.isCreating
                            ? SpinKitCircle(
                                color: Theme.of(context).primaryColorDark,
                                size: 20,
                              )
                            : Text(
                                isLast
                                    ? context.t.cmCreateButton
                                    : context.t.next.capitalizeFirst(),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  static Widget _leading(BuildContext context, IconData icon) {
    final button = AppIconButton(
      icon: icon,
      onClicked: () => Navigator.maybePop(context),
    );
    return isFluid() ? button : Center(child: button);
  }

  static String _stepLabel(BuildContext context, CreateCommunityStep step) {
    final index = '${step.index + 1}';
    final total = '${CreateCommunityStep.values.length}';
    return switch (step) {
      CreateCommunityStep.basics =>
        context.t.cmStepBasics(index: index, total: total),
      CreateCommunityStep.access =>
        context.t.cmStepAccess(index: index, total: total),
      CreateCommunityStep.relay =>
        context.t.cmStepRelay(index: index, total: total),
      CreateCommunityStep.review =>
        context.t.cmStepReview(index: index, total: total),
    };
  }

  static Future<void> _create(BuildContext context) async {
    final cubit = context.read<CreateCommunityCubit>();
    final relay = cubit.state.selectedRelay;
    final result = await cubit.create();
    if (!context.mounted) {
      return;
    }

    switch (result) {
      case CreateCommunityResult.created:
        BotToastUtils.showSuccess(context.t.cmCreated);
        unawaited(
          YNavigator.pushReplacement(
            context,
            CommunityPage(groupId: cubit.state.groupId!),
          ),
        );
      case CreateCommunityResult.refused:
        BotToastUtils.showError(context.t.cmCreateRefused);
      case CreateCommunityResult.notSigned:
        BotToastUtils.showError(context.t.cmActionFailed);
      case CreateCommunityResult.stopped:
        BotToastUtils.showWarning(context.t.cmCreateStopped);
      case CreateCommunityResult.signInNeeded:
        if (relay != null) {
          await _signIn(context, GroupId('', relay));
        }
    }
  }

  static Future<void> _signIn(BuildContext context, GroupId groupId) async {
    final accepted = await showAppModalSheet<bool>(
      context: context,
      builder: (_) => CommunitySignInSheet(host: groupId.host),
    );
    if (!(accepted ?? false)) {
      return;
    }
    final isSignedIn = await communitiesRepository.approveSignIn(groupId);
    if (!context.mounted) {
      return;
    }
    if (isSignedIn) {
      await _create(context);
    } else {
      BotToastUtils.showError(context.t.cmActionFailed);
    }
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.step});

  final CreateCommunityStep step;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: kDefaultPadding / 1.5),
      child: Row(
        spacing: kDefaultPadding / 3,
        children: [
          for (final item in CreateCommunityStep.values)
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 4,
                decoration: BoxDecoration(
                  color: item.index <= step.index
                      ? theme.primaryColor
                      : theme.dividerColor,
                  borderRadius: BorderRadius.circular(300),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Basics extends HookWidget {
  const _Basics();

  static const double _bannerHeight = 124;
  static const double _pictureSize = 72;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cubit = context.read<CreateCommunityCubit>();
    final name = useTextEditingController(text: cubit.state.name);
    final about = useTextEditingController(text: cubit.state.about);
    final uploading = useState<String?>(null);

    Future<void> pick(String target, ValueChanged<String> onUploaded) async {
      if (uploading.value != null) {
        return;
      }
      final file = await MediaHandler.selectMedia(MediaType.image);
      if (file == null || !context.mounted) {
        return;
      }
      uploading.value = target;
      final result = await MediaHandler.uploadMediaWithData(file);
      if (!context.mounted) {
        return;
      }
      uploading.value = null;
      final url = result['url'] ?? '';
      if (url.isEmpty) {
        BotToastUtils.showError(
          context.t.errorUploadingMedia.capitalizeFirst(),
        );
      } else {
        onUploaded(url);
      }
    }

    return BlocBuilder<CreateCommunityCubit, CreateCommunityState>(
      buildWhen: (previous, current) =>
          previous.picture != current.picture ||
          previous.banner != current.banner,
      builder: (context, state) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: _bannerHeight + _pictureSize / 2,
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: _bannerHeight,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => unawaited(pick('banner', cubit.setBanner)),
                    child: _banner(
                      context,
                      state.banner,
                      isUploading: uploading.value == 'banner',
                    ),
                  ),
                ),
                PositionedDirectional(
                  start: kDefaultPadding,
                  bottom: 0,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => unawaited(pick('picture', cubit.setPicture)),
                    child: _picture(
                      theme,
                      state.picture,
                      isUploading: uploading.value == 'picture',
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: kDefaultPadding),
          _label(theme, context.t.name.capitalizeFirst()),
          TextField(
            controller: name,
            onChanged: cubit.setName,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: kDefaultPadding / 1.5),
          _label(theme, context.t.cmAbout),
          TextField(
            controller: about,
            onChanged: cubit.setAbout,
            textCapitalization: TextCapitalization.sentences,
            keyboardType: TextInputType.multiline,
            minLines: 3,
            maxLines: 6,
          ),
          const SizedBox(height: kDefaultPadding / 2),
          Text(
            context.t.cmPicturesNote,
            style: theme.textTheme.labelMedium!.copyWith(
              color: theme.highlightColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _label(ThemeData theme, String text) => Padding(
        padding: const EdgeInsets.only(bottom: kDefaultPadding / 4),
        child: Text(
          text,
          style: theme.textTheme.labelMedium!.copyWith(
            color: theme.highlightColor,
          ),
        ),
      );

  Widget _banner(
    BuildContext context,
    String url, {
    required bool isUploading,
  }) {
    final theme = Theme.of(context);
    if (url.isNotEmpty && !isUploading) {
      return CommonThumbnail(
        image: url,
        width: double.infinity,
        height: _bannerHeight,
        radius: kDefaultPadding / 1.25,
        isRound: true,
      );
    }
    return DottedBorder(
      color: theme.highlightColor,
      strokeWidth: 0.5,
      borderType: BorderType.rRect,
      radius: const Radius.circular(kDefaultPadding / 1.25),
      dashPattern: const [4, 4],
      padding: EdgeInsets.zero,
      child: Container(
        width: double.infinity,
        height: _bannerHeight,
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(kDefaultPadding / 1.25),
        ),
        child: isUploading
            ? SpinKitCircle(color: theme.primaryColorDark, size: 24)
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: kDefaultPadding / 4,
                children: [
                  Icon(LucideIcons.imagePlus, color: theme.highlightColor),
                  Text(
                    context.t.cmAddBanner,
                    style: theme.textTheme.labelLarge!.copyWith(
                      color: theme.highlightColor,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _picture(ThemeData theme, String url, {required bool isUploading}) =>
      Container(
        width: _pictureSize,
        height: _pictureSize,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Color.alphaBlend(
            theme.cardColor,
            theme.scaffoldBackgroundColor,
          ),
          borderRadius: BorderRadius.circular(kDefaultPadding),
          border: Border.all(color: theme.scaffoldBackgroundColor, width: 3),
        ),
        child: isUploading
            ? SpinKitCircle(color: theme.primaryColorDark, size: 20)
            : url.isEmpty
                ? Icon(LucideIcons.camera, color: theme.primaryColorDark)
                : CommonThumbnail(
                    image: url,
                    width: _pictureSize,
                    height: _pictureSize,
                    isPfp: true,
                  ),
      );
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.isSelected,
    required this.onTap,
    required this.child,
    this.isLocked = false,
  });

  final bool isLocked;
  final bool isSelected;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: double.infinity,
        padding: const EdgeInsets.all(kDefaultPadding / 1.5),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(kDefaultPadding / 1.25),
          border: Border.all(
            color: isSelected ? theme.primaryColor : theme.dividerColor,
            width: isSelected ? 1 : 0.5,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: kDefaultPadding / 1.5,
          children: [
            Icon(
              isLocked
                  ? LucideIcons.lock
                  : isSelected
                      ? LucideIcons.circleDot
                      : LucideIcons.circle,
              size: 20,
              color: isSelected ? theme.primaryColor : theme.highlightColor,
            ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

class _Access extends StatelessWidget {
  const _Access();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cubit = context.read<CreateCommunityCubit>();

    return BlocBuilder<CreateCommunityCubit, CreateCommunityState>(
      buildWhen: (previous, current) =>
          previous.isInviteOnly != current.isInviteOnly,
      builder: (context, state) => Column(
        spacing: kDefaultPadding / 1.5,
        children: [
          for (final isInviteOnly in [false, true])
            _OptionCard(
              isSelected: state.isInviteOnly == isInviteOnly,
              onTap: () => cubit.setInviteOnly(isInviteOnly: isInviteOnly),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: kDefaultPadding / 4,
                children: [
                  Row(
                    spacing: kDefaultPadding / 3,
                    children: [
                      Icon(
                        isInviteOnly ? LucideIcons.lock : LucideIcons.globe,
                        size: 16,
                      ),
                      Text(
                        isInviteOnly
                            ? context.t.cmInviteOnly
                            : context.t.cmPublic,
                        style: theme.textTheme.titleSmall!.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    isInviteOnly
                        ? context.t.cmInviteOnlyDesc
                        : context.t.cmPublicDesc,
                    style: theme.textTheme.labelLarge!.copyWith(
                      color: theme.highlightColor,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Relays extends StatelessWidget {
  const _Relays();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cubit = context.read<CreateCommunityCubit>();

    return BlocBuilder<CreateCommunityCubit, CreateCommunityState>(
      buildWhen: (previous, current) =>
          previous.relays != current.relays ||
          previous.selectedRelay != current.selectedRelay,
      builder: (context, state) => Column(
        spacing: kDefaultPadding / 1.5,
        children: [
          for (final option in state.relays)
            _OptionCard(
              isSelected:
                  option.relay == state.selectedRelay && option.canSelect,
              isLocked: !option.canSelect &&
                  option.access != CreateRelayAccess.checking,
              onTap: option.canSelect
                  ? () => cubit.selectRelay(option.relay)
                  : option.access == CreateRelayAccess.needsPlan
                      ? () => unawaited(_openPlans(context, cubit, option))
                      : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: kDefaultPadding / 5,
                children: [
                  Text(
                    option.host,
                    style: theme.textTheme.titleSmall!.copyWith(
                      fontWeight: FontWeight.w700,
                      color: option.canSelect ? null : theme.highlightColor,
                    ),
                  ),
                  if (option.isDefault || option.isFromCommunity)
                    Text(
                      option.isDefault
                          ? context.t.cmRelayPremiumDesc
                          : context.t.cmRelayFromYours,
                      style: theme.textTheme.labelLarge!.copyWith(
                        color: theme.highlightColor,
                      ),
                    ),
                  const SizedBox(height: kDefaultPadding / 8),
                  _RelayStatus(access: option.access),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _openPlans(
    BuildContext context,
    CreateCommunityCubit cubit,
    CreateRelayOption option,
  ) async {
    await YNavigator.pushPage(context, (_) => const PricingScreen());
    if (!cubit.isClosed) {
      await cubit.checkRelay(option.relay);
    }
  }
}

class _RelayStatus extends StatelessWidget {
  const _RelayStatus({required this.access});

  final CreateRelayAccess access;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (access == CreateRelayAccess.checking) {
      return SpinKitCircle(color: theme.primaryColorDark, size: 16);
    }

    final color = access == CreateRelayAccess.allowed
        ? kGreen
        : theme.primaryColorDark;
    final style = theme.textTheme.labelLarge!.copyWith(color: color);
    return Row(
      spacing: kDefaultPadding / 3,
      children: [
        Icon(
          switch (access) {
            CreateRelayAccess.allowed => LucideIcons.circleCheck,
            CreateRelayAccess.asksOnCreate => LucideIcons.info,
            CreateRelayAccess.needsPlan => LucideIcons.crown,
            CreateRelayAccess.needsInvite => LucideIcons.ticket,
            _ => LucideIcons.circleX,
          },
          size: 15,
          color: color,
        ),
        Expanded(
          child: Text(
            switch (access) {
              CreateRelayAccess.checking => '',
              CreateRelayAccess.allowed => context.t.cmCheckCanCreate,
              CreateRelayAccess.asksOnCreate => context.t.cmCheckAsks,
              CreateRelayAccess.needsInvite => context.t.cmCheckNeedsInvite,
              CreateRelayAccess.needsPlan => context.t.cmCheckNeedsPlan,
              CreateRelayAccess.noGroups => context.t.cmCheckNoGroups,
              CreateRelayAccess.unreachable => context.t.cmRelayOffline,
            },
            style: style,
          ),
        ),
        if (access == CreateRelayAccess.needsPlan)
          Text(
            context.t.cmSeePlans,
            style: style.copyWith(
              color: theme.primaryColor,
              fontWeight: FontWeight.w600,
            ),
          ),
      ],
    );
  }
}

class _Review extends StatelessWidget {
  const _Review();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = context.watch<CreateCommunityCubit>().state;
    final relay = state.selectedRelay;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: kDefaultPadding / 1.5,
      children: [
        Container(
          padding: const EdgeInsets.all(kDefaultPadding / 1.5),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(kDefaultPadding / 1.25),
            border: Border.all(color: theme.dividerColor, width: 0.5),
          ),
          child: Column(
            children: [
              Row(
                spacing: kDefaultPadding / 2,
                children: [
                  CommunityAvatar(name: state.name, picture: state.picture),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          state.name.trim(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium!.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (state.about.trim().isNotEmpty)
                          Text(
                            state.about.trim(),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelLarge!.copyWith(
                              color: theme.highlightColor,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              _row(
                theme,
                context.t.cmAccess,
                state.isInviteOnly
                    ? context.t.cmInviteOnly
                    : context.t.cmPublic,
              ),
              _row(
                theme,
                context.t.cmRelay,
                relay == null ? '' : GroupId('', relay).host,
              ),
              _row(
                theme,
                context.t.cmMembersCanPost,
                context.t.cmMembersCanPostList,
              ),
            ],
          ),
        ),
        Text(
          context.t.cmKeepOpen,
          style: theme.textTheme.labelLarge!.copyWith(
            color: theme.highlightColor,
          ),
        ),
      ],
    );
  }

  Widget _row(ThemeData theme, String label, String value) => Column(
        children: [
          Divider(
            height: kDefaultPadding * 1.25,
            thickness: 0.5,
            color: theme.dividerColor,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: kDefaultPadding,
            children: [
              Expanded(
                flex: 2,
                child: Text(
                  label,
                  style: theme.textTheme.labelLarge!.copyWith(
                    color: theme.highlightColor,
                  ),
                ),
              ),
              Expanded(
                flex: 3,
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  style: theme.textTheme.labelLarge,
                ),
              ),
            ],
          ),
        ],
      );
}
