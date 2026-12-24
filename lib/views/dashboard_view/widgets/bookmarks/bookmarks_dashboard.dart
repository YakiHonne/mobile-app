import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../logic/dashboard_cubits/dashboard_bookmarks_cubit/bookmarks_cubit.dart';
import '../../../../models/bookmark_list_model.dart';
import '../../../../routes/navigator.dart';
import '../../../../utils/utils.dart';
import '../../../widgets/pull_down_global_button.dart';
import '../../../widgets/response_snackbar.dart';
import '../dashboard_items.dart';
import '../dashboard_layout.dart';
import 'add_bookmarks_list_view.dart';
import 'bookmarks_list_details.dart';

class BookmarksDashboard extends StatelessWidget {
  const BookmarksDashboard({super.key});

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<DashboardBookmarksCubit, DashboardBookmarksState>(
        builder: (context, state) {
          final lists = state.bookmarksLists;

          return DashboardPage(
            title: context.t.bookmarks.capitalizeFirst(),
            actions: [
              DashboardAction(
                icon: LucideIcons.plus,
                tooltip: context.t.addBookmarkList.capitalizeFirst(),
                onTap: () => YNavigator.pushNamed(
                  context,
                  AddBookmarksListView.routeName,
                  arguments: [context.read<DashboardBookmarksCubit>()],
                ),
              ),
            ],
            slivers: [
              if (lists.isEmpty)
                DashboardEmpty(
                  description: context.t.noBookmarksListFound.capitalizeFirst(),
                  icon: LucideIcons.bookmark,
                )
              else
                DashboardSliverCard(
                  itemCount: lists.length,
                  itemBuilder: (_, index) => _BookmarkRow(list: lists[index]),
                ),
            ],
          );
        },
      );
}

class _BookmarkRow extends StatelessWidget {
  const _BookmarkRow({required this.list});

  final BookmarkListModel list;

  int get _count =>
      list.bookmarkedEvents.length +
      list.bookmarkedReplaceableEvents.length +
      list.bookmarkedTags.length +
      list.bookmarkedUrls.length;

  void _delete(BuildContext context) {
    final cubit = context.read<DashboardBookmarksCubit>();

    showCupertinoDeletionDialogue(
      context: context,
      title: context.t.deleteBookmarkList.capitalizeFirst(),
      description: context.t.confirmDeleteBookmarkList.capitalizeFirst(),
      buttonText: context.t.delete.capitalizeFirst(),
      onDelete: () {
        YNavigator.pop(context);
        cubit.deleteBookmarksList(
          bookmarkListEventId: list.id,
          bookmarkListIdentifier: list.identifier,
          onSuccess: () {},
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DashboardBookmarksCubit>();

    return DashboardRow(
      onTap: () => YNavigator.pushPage(
        context,
        (_) => BookmarksListDetails(
          bookmarkListModel: list,
          bookmarksCubit: cubit,
        ),
      ),
      leading: DashboardThumbnail(
        image: list.image,
        icon: LucideIcons.bookmark,
      ),
      title: DashboardItemTitle(list.title),
      subtitle: DashboardDetails(
        texts: [
          context.t.itemsNumber(number: '$_count'),
          dateFormat2.format(list.createdAt),
        ],
      ),
      trailing: PullDownGlobalButton(
        model: list,
        icon: LucideIcons.ellipsis,
        iconColor: Theme.of(context).highlightColor,
        iconSize: 20,
        size: 32,
        enableShowRawEvent: true,
        enableEdit: true,
        enableDelete: true,
        onEdit: () => YNavigator.pushNamed(
          context,
          AddBookmarksListView.routeName,
          arguments: [cubit, list],
        ),
        onDelete: () => _delete(context),
      ),
    );
  }
}
