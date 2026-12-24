import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../logic/dashboard_cubits/dashboard_content_cubit/dashboard_content_cubit.dart';
import '../../../../logic/tools_cubit/tools_cubit.dart';
import '../../../../models/smart_widgets_components.dart';
import '../../../../routes/navigator.dart';
import '../../../../utils/utils.dart';
import '../../../add_content_view/tools_view/tools_view.dart';
import '../content/content_dashboard.dart';
import '../dashboard_items.dart';
import '../dashboard_layout.dart';

class SmartWidgetsDashboard extends StatelessWidget {
  const SmartWidgetsDashboard({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => DashboardContentCubit(AppContentType.smartWidget),
        child: ContentTypeList(
          type: AppContentType.smartWidget,
          header: DashboardSection(
            children: [
              DashboardRow.link(
                icon: LucideIcons.wrench,
                title: context.t.mySavedTools.capitalizeFirst(),
                onTap: () => YNavigator.pushPage(
                  context,
                  (_) => const SavedToolsDashboard(),
                ),
              ),
            ],
          ),
          listTitle: context.t.myWidgets.capitalizeFirst(),
        ),
      );
}

class SavedToolsDashboard extends StatelessWidget {
  const SavedToolsDashboard({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => ToolsCubit(),
        child: BlocBuilder<ToolsCubit, ToolsState>(
          builder: (context, state) => DashboardPage(
            title: context.t.mySavedTools.capitalizeFirst(),
            slivers: [
              if (state.savedTools.isNotEmpty)
                DashboardSliverCard(
                  itemCount: state.savedTools.length,
                  itemBuilder: (_, index) {
                    final tool = state.savedTools[index];
                    return _ToolRow(
                        tool: tool, app: state.apps[tool.identifier]);
                  },
                )
              else if (state.isLoading)
                const DashboardLoading()
              else
                DashboardEmpty(
                  title: context.t.noToolsAvailable.capitalizeFirst(),
                  description: context.t.discoverTools.capitalizeFirst(),
                  icon: LucideIcons.wrench,
                  action: context.t.addWidgetTools,
                  onAction: () {
                    YNavigator.popToRoot(context);
                    nostrRepository.mainCubit
                        .updateIndex(MainViews.smartWidgets);
                  },
                ),
            ],
          ),
        ),
      );
}

class _ToolRow extends StatelessWidget {
  const _ToolRow({required this.tool, required this.app});

  final SmartWidget tool;
  final AppSmartWidget? app;

  @override
  Widget build(BuildContext context) => DashboardRow(
        leading: DashboardThumbnail(
          image: tool.type == SWType.basic ? tool.image : tool.icon,
          icon: LucideIcons.wrench,
        ),
        title: DashboardItemTitle(tool.title),
        subtitle: DashboardDetails(
          texts: [dateFormat2.format(tool.createdAt)],
        ),
        onTap: () => openSmartWidgetTool(context, tool: tool, app: app),
        trailing: IconButton(
          tooltip: context.t.remove.capitalizeFirst(),
          visualDensity: VisualDensity.compact,
          icon: Icon(
            LucideIcons.trash2,
            size: 20,
            color: Theme.of(context).highlightColor,
          ),
          onPressed: () => context
              .read<ToolsCubit>()
              .addBookmark(tool.identifier, app?.pubkey ?? tool.pubkey),
        ),
      );
}
