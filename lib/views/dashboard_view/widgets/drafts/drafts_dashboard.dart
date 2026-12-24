import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import '../../../../logic/dashboard_cubits/dashboard_home_cubit/dashboard_home_cubit.dart';
import '../../../../models/article_model.dart';
import '../../../../models/smart_widgets_components.dart';
import '../../../../routes/navigator.dart';
import '../../../../utils/utils.dart';
import '../dashboard_items.dart';
import '../dashboard_layout.dart';

class UnfinishedDraft {
  const UnfinishedDraft({
    required this.type,
    required this.title,
    this.components,
  });

  static List<UnfinishedDraft> all() {
    final drafts = nostrRepository.userDrafts;

    return [
      if (drafts != null) ...[
        if (drafts.articleDraft.isNotEmpty)
          UnfinishedDraft(
            type: AppContentType.article,
            title: _articleTitle(drafts.articleDraft),
          ),
        if (drafts.noteDraft.trim().isNotEmpty)
          UnfinishedDraft(
            type: AppContentType.note,
            title: noteText(drafts.noteDraft),
          ),
        if (drafts.smartWidgetsDraft.isNotEmpty)
          _smartWidget(drafts.smartWidgetsDraft.values.first),
      ],
    ];
  }

  static String _articleTitle(String source) {
    try {
      return ArticleAutoSaveModel.fromJson(source).title;
    } catch (_) {
      return '';
    }
  }

  static UnfinishedDraft _smartWidget(String source) {
    var title = '';
    var components = 0;

    try {
      final draft = SWAutoSaveModel.fromJson(source);
      title = draft.title;
      for (final row in draft.content['components'] as List? ?? const []) {
        components += (row?['left_side'] as List? ?? const []).length +
            (row?['right_side'] as List? ?? const []).length;
      }
    } catch (_) {}

    return UnfinishedDraft(
      type: AppContentType.smartWidget,
      title: title,
      components: components,
    );
  }

  final AppContentType type;
  final String title;
  final int? components;
}

class DraftsDashboard extends StatefulWidget {
  const DraftsDashboard({super.key});

  @override
  State<DraftsDashboard> createState() => _DraftsDashboardState();
}

class _DraftsDashboardState extends State<DraftsDashboard> {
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
    await context.read<DashboardHomeCubit>().getArticlesDrafts();
    if (mounted) {
      _refreshController.refreshCompleted();
    }
  }

  @override
  Widget build(BuildContext context) {
    final unfinished = UnfinishedDraft.all();

    return BlocBuilder<DashboardHomeCubit, DashboardHomeState>(
      builder: (context, state) {
        final saved = [
          for (final draft in state.drafts) DashboardItem.of(draft)!,
        ];

        return DashboardPage(
          title: context.t.drafts.capitalizeFirst(),
          actions: [DashboardCreateButton(onReturn: _update)],
          refreshController: _refreshController,
          onRefresh: _refresh,
          slivers: [
            if (unfinished.isNotEmpty)
              DashboardSection(
                title: context.t.unfinished,
                children: [
                  for (final draft in unfinished)
                    _UnfinishedRow(draft: draft, onReturn: _update),
                ],
              ),
            if (saved.isNotEmpty) ...[
              SliverPadding(
                padding: EdgeInsets.symmetric(
                  horizontal: dashboardSideInset(context),
                ),
                sliver: SliverToBoxAdapter(
                  child: DashboardSectionTitle(
                    context.t.saved.capitalizeFirst(),
                  ),
                ),
              ),
              DashboardSliverCard(
                itemCount: saved.length,
                itemBuilder: (context, index) => DashboardItemRow(
                  item: saved[index],
                  showType: true,
                  onDelete: (id) {
                    YNavigator.pop(context);
                    context.read<DashboardHomeCubit>().onDeleteContent(id);
                  },
                ),
              ),
            ] else if (state.isLoadingDrafts)
              const DashboardLoading()
            else if (unfinished.isEmpty)
              DashboardEmpty(
                description: context.t
                    .noContentCanBeFound(type: context.t.drafts.toLowerCase())
                    .capitalizeFirst(),
                icon: LucideIcons.pencil,
              ),
          ],
        );
      },
    );
  }
}

class _UnfinishedRow extends StatelessWidget {
  const _UnfinishedRow({required this.draft, required this.onReturn});

  final UnfinishedDraft draft;
  final VoidCallback onReturn;

  @override
  Widget build(BuildContext context) {
    final (icon, type) = switch (draft.type) {
      AppContentType.article => (LucideIcons.fileText, context.t.article),
      AppContentType.note => (LucideIcons.stickyNote, context.t.note),
      _ => (FeatureIcons.smartWidget, context.t.smartWidget),
    };

    return DashboardRow(
      leading: DashboardThumbnail(image: null, icon: icon),
      title: DashboardItemTitle(draft.title),
      subtitle: DashboardDetails(
        texts: [
          type.capitalizeFirst(),
          if (draft.components != null)
            context.t.componentsSMCount(number: '${draft.components}'),
        ],
      ),
      trailing: DashboardRow.chevron,
      onTap: () => openDashboardEditor(
        context,
        draft.type,
        selectFirstSmartWidgetDraft: draft.type == AppContentType.smartWidget,
        onReturn: onReturn,
      ),
    );
  }
}
