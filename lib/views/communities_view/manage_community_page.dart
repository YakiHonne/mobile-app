import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

import '../../logic/community_room_cubit/community_room_cubit.dart';
import '../../logic/manage_community_cubit/manage_community_cubit.dart';
import '../../routes/navigator.dart';
import '../../utils/utils.dart';
import '../widgets/fluid_scaffold.dart';
import 'widgets/community_common.dart';
import 'widgets/manage/manage_access_tab.dart';
import 'widgets/manage/manage_info_tab.dart';
import 'widgets/manage/manage_invites_tab.dart';
import 'widgets/manage/manage_members_tab.dart';
import 'widgets/manage/manage_pins_tab.dart';

Future<bool> openManageCommunity(
  BuildContext context,
  CommunityRoomCubit room,
) async =>
    await YNavigator.pushPage<bool>(
      context,
      (_) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: room),
          BlocProvider(create: (_) => ManageCommunityCubit(room: room)),
        ],
        child: const ManageCommunityPage(),
      ),
    ) ??
    false;

class ManageCommunityPage extends HookWidget {
  const ManageCommunityPage({super.key});

  static const double _glassTabsPadding = 20;

  @override
  Widget build(BuildContext context) {
    final room = context.read<CommunityRoomCubit>();
    final showPins = useMemoized(
      () => room.state.canPin(currentSigner?.getPublicKey()),
    );
    final tabs = useTabController(initialLength: showPins ? 5 : 4);

    return FluidScaffold(
      title: context.t.cmManageTitle,
      description: context.select<CommunityRoomCubit, String>(
        (cubit) => cubit.state.name,
      ),
      actions: const [SizedBox.shrink()],
      body: Builder(
        builder: (context) => Column(
          children: [
            SizedBox(
              height: isFluid()
                  ? fluidScaffoldTopInset(context) - _glassTabsPadding
                  : kDefaultPadding / 2,
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: communitySideInset(
                  context,
                  min: isFluid() ? 0 : kDefaultPadding / 1.5,
                ),
              ),
              child: CommunityTabs(
                controller: tabs,
                labels: [
                  context.t.info.capitalizeFirst(),
                  context.t.cmAccess,
                  context.t.cmMembers,
                  context.t.cmInvites,
                  if (showPins) context.t.cmPins,
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: tabs,
                children: [
                  const ManageInfoTab(),
                  const ManageAccessTab(),
                  const ManageMembersTab(),
                  const ManageInvitesTab(),
                  if (showPins) const ManagePinsTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
