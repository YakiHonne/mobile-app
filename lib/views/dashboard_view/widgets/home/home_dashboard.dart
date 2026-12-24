import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:numeral/numeral.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import '../../../../logic/dashboard_cubits/dashboard_bookmarks_cubit/bookmarks_cubit.dart';
import '../../../../logic/dashboard_cubits/dashboard_home_cubit/dashboard_home_cubit.dart';
import '../../../../logic/dashboard_cubits/dashboard_scheduled_cubit/dashboard_scheduled_cubit.dart';
import '../../../../logic/points_management_cubit/points_management_cubit.dart';
import '../../../../models/app_models/diverse_functions.dart';
import '../../../../models/detailed_note_model.dart';
import '../../../../routes/navigator.dart';
import '../../../../utils/utils.dart';
import '../../../points_management_view/points_management_view.dart';
import '../../../points_management_view/widgets/points_login_popup.dart';
import '../../../profile_view/profile_view.dart';
import '../../../profile_view/widgets/profile_connections_view.dart';
import '../../../widgets/fluid_sheet.dart';
import '../../../widgets/modal_with_blur.dart';
import '../../../widgets/profile_picture.dart';
import '../../../widgets/pull_down_global_button.dart';
import '../bookmarks/bookmarks_dashboard.dart';
import '../content/content_dashboard.dart';
import '../dashboard_items.dart';
import '../dashboard_layout.dart';
import '../drafts/drafts_dashboard.dart';
import '../interests/interests_dashboard.dart';
import '../paid_notes/paid_notes_dashboard.dart';
import '../scheduled/scheduled_dashboard.dart';
import '../smart_widgets/smart_widgets_dashboard.dart';

class HomeDashboard extends StatefulWidget {
  const HomeDashboard({super.key});

  @override
  State<HomeDashboard> createState() => _HomeDashboardState();
}

class _HomeDashboardState extends State<HomeDashboard> {
  final _refreshController = RefreshController();

  @override
  void dispose() {
    _refreshController.dispose();
    super.dispose();
  }

  void _update() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _refresh() async {
    await context.read<DashboardHomeCubit>().init();
    if (mounted) {
      _refreshController.refreshCompleted();
    }
  }

  Future<void> _open(Widget page) async {
    await YNavigator.pushPage(context, (_) => page);
    _update();
  }

  @override
  Widget build(BuildContext context) => DashboardPage(
        title: context.t.dashboard.capitalizeFirst(),
        actions: [DashboardCreateButton(onReturn: _update)],
        refreshController: _refreshController,
        onRefresh: _refresh,
        slivers: [
          const _Profile(),
          _manage(context),
          BlocBuilder<DashboardHomeCubit, DashboardHomeState>(
            builder: _posts,
          ),
          const _Numbers(),
        ],
      );

  Widget _manage(BuildContext context) {
    final home = context.watch<DashboardHomeCubit>();
    final scheduled = context.watch<DashboardScheduledCubit>();
    final bookmarks = context.watch<DashboardBookmarksCubit>();
    final signer = currentSigner;
    final unpaid = signer == null
        ? 0
        : localDatabaseRepository.getUnpaidNotes(signer.getPublicKey()).length;

    return StreamBuilder<List<String>>(
      stream: nostrRepository.interestsStream,
      initialData: nostrRepository.interests,
      builder: (context, interests) => DashboardSection(
        title: context.t.cmManage,
        children: [
          DashboardRow.link(
            icon: LucideIcons.files,
            title: context.t.content.capitalizeFirst(),
            onTap: () => _open(const ContentDashboard()),
          ),
          DashboardRow.link(
            icon: LucideIcons.pencil,
            title: context.t.drafts.capitalizeFirst(),
            value: _count(
              home.state.drafts.length + UnfinishedDraft.all().length,
            ),
            onTap: () => _open(
              BlocProvider.value(value: home, child: const DraftsDashboard()),
            ),
          ),
          DashboardRow.link(
            icon: LucideIcons.calendar,
            title: context.t.scheduled.capitalizeFirst(),
            value: _count(scheduled.state.notes.length),
            onTap: () => _open(
              BlocProvider.value(
                value: scheduled,
                child: const ScheduledDashboard(),
              ),
            ),
          ),
          DashboardRow.link(
            icon: LucideIcons.wallet,
            title: context.t.unpaidNotes,
            value: _count(unpaid),
            onTap: () => _open(const PaidNotesDashboard()),
          ),
          DashboardRow.link(
            icon: FeatureIcons.smartWidget,
            title: context.t.smartWidgets.capitalizeFirst(),
            onTap: () => _open(const SmartWidgetsDashboard()),
          ),
          DashboardRow.link(
            icon: LucideIcons.bookmark,
            title: context.t.bookmarks.capitalizeFirst(),
            value: _count(bookmarks.state.bookmarksLists.length),
            onTap: () => _open(
              BlocProvider.value(
                value: bookmarks,
                child: const BookmarksDashboard(),
              ),
            ),
          ),
          DashboardRow.link(
            icon: LucideIcons.heart,
            title: context.t.interests.capitalizeFirst(),
            value: _count(interests.data?.length ?? 0),
            onTap: () => _open(const InterestsDashboard()),
          ),
        ],
      ),
    );
  }

  String? _count(int count) => count == 0 ? null : '$count';

  Widget _posts(BuildContext context, DashboardHomeState state) {
    final latest = state.latest.map(DashboardItem.of).nonNulls.toList();
    final popular = state.popular.map(DashboardItem.of).nonNulls.toList();

    if (latest.isEmpty && popular.isEmpty) {
      return state.isLoading
          ? const DashboardLoading()
          : const SliverToBoxAdapter();
    }

    return SliverMainAxisGroup(
      slivers: [
        if (latest.isNotEmpty)
          DashboardSection(
            title: context.t.latest.capitalizeFirst(),
            children: [
              for (final item in latest)
                DashboardItemRow(
                  key: ValueKey(item.model.id),
                  item: item,
                  showType: true,
                  onDelete: (id) {
                    YNavigator.pop(context);
                    context.read<DashboardHomeCubit>().onDeleteContent(id);
                  },
                ),
            ],
          ),
        if (popular.isNotEmpty)
          DashboardSection(
            title: context.t.popularNotes.capitalizeFirst(),
            children: [
              for (final item in popular)
                DashboardItemRow(
                  key: ValueKey(item.model.id),
                  item: item,
                  menu: _PopularNoteMenu(item.model as DetailedNoteModel),
                ),
            ],
          ),
      ],
    );
  }
}

class _PopularNoteMenu extends StatelessWidget {
  const _PopularNoteMenu(this.note);

  final DetailedNoteModel note;

  @override
  Widget build(BuildContext context) => PullDownGlobalButton(
        model: note,
        icon: LucideIcons.ellipsis,
        iconColor: Theme.of(context).highlightColor,
        iconSize: 20,
        size: 32,
        enableShare: true,
        enableCopyId: true,
        enableShowRawEvent: true,
      );
}

class _Profile extends StatelessWidget {
  const _Profile();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metadata = nostrRepository.currentMetadata;

    void open() => YNavigator.pushPage(
          context,
          (_) => ProfileView(pubkey: metadata.pubkey),
        );

    return DashboardSection(
      children: [
        DashboardRow(
          onTap: open,
          leading: ProfilePicture2(
            size: 44,
            pubkey: metadata.pubkey,
            image: metadata.picture,
            padding: 0,
            strokeWidth: 0,
            strokeColor: kTransparent,
            onClicked: open,
          ),
          title: Text(
            metadata.getName(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium!.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: DashboardDetails(
            texts: [context.t.viewProfile.capitalizeFirst()],
          ),
          trailing: DashboardRow.chevron,
        ),
      ],
    );
  }
}

class _Numbers extends StatelessWidget {
  const _Numbers();

  void _openConnections(BuildContext context, {required bool isFollowers}) =>
      showAppModalSheet(
        context: context,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        builder: (_) => ProfileConnectionsView(
          pubkey: currentSigner!.getPublicKey(),
          isFollowers: isFollowers,
        ),
      );

  void _openProfile(BuildContext context, ProfileData data) =>
      YNavigator.pushPage(
        context,
        (_) => ProfileView(
          pubkey: currentSigner!.getPublicKey(),
          profileData: data,
        ),
      );

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<DashboardHomeCubit, DashboardHomeState>(
        buildWhen: (previous, current) => previous.stats != current.stats,
        builder: (context, state) {
          String number(String key) =>
              state.stats[key]?.numeral(digits: 1) ?? '–';

          final sats = context.t.sats.toLowerCase();

          return DashboardSection(
            title: context.t.yourNumbers,
            children: [
              DashboardRow.link(
                title: context.t.following.capitalizeFirst(),
                value: number('followings'),
                onTap: () => _openConnections(context, isFollowers: false),
              ),
              DashboardRow.link(
                title: context.t.followers.capitalizeFirst(),
                value: number('followers'),
                onTap: () => _openConnections(context, isFollowers: true),
              ),
              DashboardRow.link(
                title: context.t.notes.capitalizeFirst(),
                value: number('notes'),
                onTap: () => _openProfile(context, ProfileData.notes),
              ),
              DashboardRow.link(
                title: context.t.replies.capitalizeFirst(),
                value: number('replies'),
                onTap: () => _openProfile(context, ProfileData.replies),
              ),
              DashboardRow.link(
                title: context.t.zapReceived.capitalizeFirst(),
                value: state.stats.containsKey('zaps_received')
                    ? '${number('zaps_received_count')} · '
                        '${number('zaps_received')} $sats'
                    : '–',
              ),
              if (canSign()) const _Points(),
            ],
          );
        },
      );
}

class _Points extends StatelessWidget {
  const _Points();

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<PointsManagementCubit, PointsManagementState>(
        builder: (context, state) {
          final hasPoints = state.userGlobalStats != null;

          return DashboardRow.link(
            title: context.t.yakiPoints,
            value: hasPoints
                ? context.t.levelNumber(number: '${state.currentLevel}')
                : null,
            onTap: () => hasPoints
                ? YNavigator.pushNamed(context, PointsStatisticsView.routeName)
                : showBlurredModal(
                    context: context,
                    view: const PointsLoginPopup(),
                  ),
          );
        },
      );
}
