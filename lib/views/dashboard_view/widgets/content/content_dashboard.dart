import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import '../../../../logic/dashboard_cubits/dashboard_content_cubit/dashboard_content_cubit.dart';
import '../../../../routes/navigator.dart';
import '../../../../utils/utils.dart';
import '../dashboard_items.dart';
import '../dashboard_layout.dart';

class ContentDashboard extends StatelessWidget {
  const ContentDashboard({super.key});

  static const _types = [
    AppContentType.article,
    AppContentType.note,
    AppContentType.curation,
    AppContentType.video,
    AppContentType.picture,
  ];

  @override
  Widget build(BuildContext context) => DashboardPage(
        title: context.t.content.capitalizeFirst(),
        actions: const [DashboardCreateButton()],
        slivers: [
          DashboardSection(
            children: [
              for (final type in _types)
                DashboardRow.link(
                  icon: _iconOf(type),
                  title: _titleOf(context, type),
                  onTap: () => YNavigator.pushPage(
                    context,
                    (_) => ContentTypeDashboard(type: type),
                  ),
                ),
            ],
          ),
        ],
      );
}

IconData _iconOf(AppContentType type) => switch (type) {
      AppContentType.article => LucideIcons.fileText,
      AppContentType.note => LucideIcons.stickyNote,
      AppContentType.curation => LucideIcons.library,
      AppContentType.video => LucideIcons.video,
      AppContentType.picture => LucideIcons.image,
      AppContentType.smartWidget => FeatureIcons.smartWidget,
    };

String _titleOf(BuildContext context, AppContentType type) => switch (type) {
      AppContentType.article => context.t.articles,
      AppContentType.note => context.t.notes,
      AppContentType.curation => context.t.curations,
      AppContentType.video => context.t.videos,
      AppContentType.picture => context.t.pictures,
      AppContentType.smartWidget => context.t.smartWidgets,
    }
        .capitalizeFirst();

class ContentTypeDashboard extends StatelessWidget {
  const ContentTypeDashboard({super.key, required this.type});

  final AppContentType type;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => DashboardContentCubit(type),
        child: ContentTypeList(type: type),
      );
}

class ContentTypeList extends StatefulWidget {
  const ContentTypeList({
    super.key,
    required this.type,
    this.header,
    this.listTitle,
  });

  final AppContentType type;
  final Widget? header;
  final String? listTitle;

  @override
  State<ContentTypeList> createState() => _ContentTypeListState();
}

class _ContentTypeListState extends State<ContentTypeList> {
  final _refreshController = RefreshController();

  @override
  void dispose() {
    _refreshController.dispose();
    super.dispose();
  }

  void _onState(BuildContext context, DashboardContentState state) {
    if (state.updatingState == UpdatingState.progress) {
      return;
    }
    if (state.updatingState == UpdatingState.idle) {
      _refreshController.loadNoData();
    } else {
      _refreshController.loadComplete();
    }
    _refreshController.refreshCompleted();
  }

  Future<void> _refresh() async {
    await context.read<DashboardContentCubit>().load();
    if (mounted) {
      _refreshController.refreshCompleted();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DashboardContentCubit>();
    final title = _titleOf(context, widget.type);

    return BlocConsumer<DashboardContentCubit, DashboardContentState>(
      listenWhen: (previous, current) =>
          previous.updatingState != current.updatingState ||
          previous.content != current.content,
      listener: _onState,
      builder: (context, state) {
        final items = state.content.map(DashboardItem.of).nonNulls.toList();

        return DashboardPage(
          title: title,
          actions: [
            DashboardAction(
              icon: LucideIcons.plus,
              tooltip: context.t.add.capitalizeFirst(),
              onTap: () => openDashboardEditor(context, widget.type),
            ),
          ],
          refreshController: _refreshController,
          onRefresh: _refresh,
          onLoading: () => cubit.load(isMore: true),
          slivers: [
            if (widget.header != null) widget.header!,
            if (widget.listTitle != null && items.isNotEmpty)
              SliverPadding(
                padding: EdgeInsets.symmetric(
                  horizontal: dashboardSideInset(context),
                ),
                sliver: SliverToBoxAdapter(
                  child: DashboardSectionTitle(widget.listTitle!),
                ),
              ),
            if (items.isNotEmpty)
              DashboardSliverCard(
                itemCount: items.length,
                itemBuilder: (context, index) => DashboardItemRow(
                  key: ValueKey(items[index].model.id),
                  item: items[index],
                  onDelete: (id) {
                    YNavigator.pop(context);
                    cubit.onDeleteContent(id);
                  },
                ),
              )
            else if (state.isLoading)
              const DashboardLoading()
            else
              DashboardEmpty(
                description: context.t
                    .noContentCanBeFound(type: title.toLowerCase())
                    .capitalizeFirst(),
                icon: _iconOf(widget.type),
              ),
          ],
        );
      },
    );
  }
}
