import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../common/community_links.dart';
import '../../../logic/discover_communities_cubit/discover_communities_cubit.dart';
import '../../../logic/discover_communities_cubit/discover_ranking.dart';
import '../../../utils/bot_toast_util.dart';
import '../../../utils/utils.dart';
import '../community_page.dart';
import 'community_card.dart';
import 'community_common.dart';

class DiscoverCommunitiesList extends StatelessWidget {
  const DiscoverCommunitiesList({super.key, required this.cubit});

  final DiscoverCommunitiesCubit cubit;

  @override
  Widget build(BuildContext context) {
    return SliverMainAxisGroup(
      slivers: [
        const SliverToBoxAdapter(child: _CommunityLinkField()),
        BlocBuilder<DiscoverCommunitiesCubit, DiscoverCommunitiesState>(
          bloc: cubit,
          builder: (context, state) {
            if (state.isEmpty && !state.isLoading) {
              return SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: kDefaultPadding * 2),
                  child: CommunityNotice(
                    icon: LucideIcons.compass,
                    title: context.t.cmNothingFound,
                    actionLabel: context.t.tryAgain.capitalizeFirst(),
                    onAction: cubit.refresh,
                  ),
                ),
              );
            }

            return SliverMainAxisGroup(
              slivers: [
                ..._section(context, context.t.cmFromFollows, state.followed),
                ..._section(context, context.t.cmNewest, state.newest),
                if (state.isLoading)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: state.isEmpty
                            ? kDefaultPadding * 4
                            : kDefaultPadding,
                      ),
                      child: SpinKitCircle(
                        size: state.isEmpty ? 30 : 20,
                        color: Theme.of(context).primaryColorDark,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  List<Widget> _section(
    BuildContext context,
    String title,
    List<DiscoverCommunity> communities,
  ) {
    if (communities.isEmpty) {
      return const [];
    }

    final theme = Theme.of(context);
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.only(
            top: kDefaultPadding,
            bottom: kDefaultPadding / 2,
          ),
          child: Text(
            title,
            style: theme.textTheme.labelLarge!.copyWith(
              color: theme.highlightColor,
            ),
          ),
        ),
      ),
      SliverList.separated(
        itemCount: communities.length,
        separatorBuilder: (_, __) =>
            const SizedBox(height: kDefaultPadding / 1.75),
        itemBuilder: (context, index) => CommunityCard(
          key: ValueKey(communities[index].groupId),
          community: communities[index],
          isForSubscribers: cubit.state.forSubscribers
              .contains(communities[index].groupId),
        ),
      ),
    ];
  }
}

class _CommunityLinkField extends HookWidget {
  const _CommunityLinkField();

  static const int _pastedLength = 10;

  @override
  Widget build(BuildContext context) {
    final controller = useTextEditingController();
    final previousLength = useRef(0);

    void open(String value) {
      if (value.trim().isEmpty) {
        return;
      }
      final link = parseCommunityLink(value);
      if (link == null) {
        BotToastUtils.showError(context.t.cmBadLink);
        return;
      }
      controller.clear();
      previousLength.value = 0;
      FocusManager.instance.primaryFocus?.unfocus();
      openCommunity(context, link.groupId, inviteCode: link.inviteCode);
    }

    void onChanged(String value) {
      final isPasted = value.length - previousLength.value > _pastedLength;
      previousLength.value = value.length;
      if (isPasted) {
        open(value);
      }
    }

    return TextField(
      controller: controller,
      keyboardType: TextInputType.url,
      textInputAction: TextInputAction.go,
      autocorrect: false,
      enableSuggestions: false,
      onChanged: onChanged,
      onSubmitted: open,
      onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
      style: Theme.of(context).textTheme.labelLarge,
      decoration: InputDecoration(
        hintText: context.t.cmPasteLink,
        prefixIcon: Icon(
          LucideIcons.link,
          size: 18,
          color: Theme.of(context).highlightColor,
        ),
      ),
    );
  }
}
