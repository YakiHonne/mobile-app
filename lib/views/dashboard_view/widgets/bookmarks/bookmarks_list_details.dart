import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pull_down_button/pull_down_button.dart';

import '../../../../logic/dashboard_cubits/dashboard_bookmarks_cubit/bookmark_details_cubit/bookmark_details_cubit.dart';
import '../../../../logic/dashboard_cubits/dashboard_bookmarks_cubit/bookmarks_cubit.dart';
import '../../../../models/app_models/popup_menu_common_item.dart';
import '../../../../models/bookmark_list_model.dart';
import '../../../../models/flash_news_model.dart';
import '../../../../repositories/nostr_data_repository.dart';
import '../../../../routes/navigator.dart';
import '../../../../utils/utils.dart';
import '../../../search_view/search_view.dart';
import '../../../widgets/common_thumbnail.dart';
import '../../../widgets/fluid_pull_down_button.dart';
import '../dashboard_items.dart';
import '../dashboard_layout.dart';

class BookmarksListDetails extends HookWidget {
  BookmarksListDetails({
    super.key,
    required this.bookmarkListModel,
    required this.bookmarksCubit,
  }) {
    umamiAnalytics.trackEvent(screenName: 'Bookmarks details view');
  }

  static const routeName = '/bookmarksListDetails';
  static Route route(RouteSettings settings) {
    final bookmarkListModel =
        (settings.arguments! as List).first as BookmarkListModel;
    final bookmarksCubit =
        (settings.arguments! as List)[1] as DashboardBookmarksCubit;

    return CupertinoPageRoute(
      builder: (_) => BookmarksListDetails(
        bookmarkListModel: bookmarkListModel,
        bookmarksCubit: bookmarksCubit,
      ),
    );
  }

  final BookmarkListModel bookmarkListModel;
  final DashboardBookmarksCubit bookmarksCubit;

  @override
  Widget build(BuildContext context) {
    final scrollController = useScrollController();
    final filter = useState(bookmarksTypes.first);

    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: bookmarksCubit),
        BlocProvider(
          create: (context) => BookmarkDetailsCubit(
            nostrRepository: context.read<NostrDataRepository>(),
            bookmarkListModel: bookmarkListModel,
          ),
        ),
      ],
      child: BlocBuilder<BookmarkDetailsCubit, BookmarkDetailsState>(
        builder: (context, state) {
          final items = state.content.whereType<BaseEventModel>().toList();

          return DashboardPage(
            title: context.t.bookmark.capitalizeFirst(),
            scrollController: scrollController,
            actions: [_FilterButton(filter: filter)],
            slivers: [
              _ListInfo(list: state.bookmarkListModel, count: items.length),
              if (items.isNotEmpty)
                DashboardSliverCard(
                  itemCount: items.length,
                  itemBuilder: (_, index) => _SavedRow(model: items[index]),
                )
              else if (state.isLoading)
                const DashboardLoading()
              else
                DashboardEmpty(
                  description:
                      context.t.noElementsInBookmarks.capitalizeFirst(),
                  icon: LucideIcons.bookmark,
                ),
            ],
          );
        },
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({required this.filter});

  final ValueNotifier<String> filter;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BookmarkDetailsCubit>();
    final labels = [
      context.t.all,
      context.t.articles,
      context.t.curations,
      context.t.notes,
      context.t.videos,
      context.t.link,
      context.t.tag,
    ];

    return FluidPullDownButton(
      animationBuilder: (_, __, child) => child,
      routeTheme: PullDownMenuRouteTheme(
        backgroundColor: Theme.of(context).cardColor,
      ),
      itemBuilder: (_) => [
        for (final (index, type) in bookmarksTypes.indexed)
          PullDownMenuItem.selectable(
            title: labels[index].capitalizeFirst(),
            selected: type == filter.value,
            itemTheme: PullDownMenuItemTheme(
              textStyle: Theme.of(context).textTheme.labelLarge,
            ),
            onTap: () {
              cubit.filterBookmarksByType(type);
              filter.value = type;
            },
          ),
      ],
      buttonBuilder: (context, showMenu) => DashboardAction(
        icon: LucideIcons.slidersHorizontal,
        tooltip: context.t.filters.capitalizeFirst(),
        onTap: showMenu,
      ),
    );
  }
}

class _ListInfo extends StatelessWidget {
  const _ListInfo({required this.list, required this.count});

  final BookmarkListModel list;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final description = list.description.trim();

    return SliverPadding(
      padding: EdgeInsets.fromLTRB(
        dashboardSideInset(context),
        0,
        dashboardSideInset(context),
        kDefaultPadding,
      ),
      sliver: SliverToBoxAdapter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: kDefaultPadding / 4,
          children: [
            if (list.image.trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: kDefaultPadding / 2),
                child: CommonThumbnail(
                  image: list.image,
                  width: double.infinity,
                  height: 150,
                  radius: kDefaultPadding / 1.25,
                  isRound: true,
                ),
              ),
            Text(
              list.title.trim().isEmpty
                  ? context.t.noTitle.capitalizeFirst()
                  : list.title.trim().capitalizeFirst(),
              style: theme.textTheme.titleLarge!.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (description.isNotEmpty)
              Text(
                description,
                style: theme.textTheme.bodyMedium!.copyWith(
                  color: theme.highlightColor,
                ),
              ),
            DashboardDetails(
              texts: [
                context.t.itemsNumber(number: '$count'),
                context.t.editedOn(date: dateFormat2.format(list.createdAt)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SavedRow extends StatelessWidget {
  const _SavedRow({required this.model});

  final BaseEventModel model;

  @override
  Widget build(BuildContext context) {
    final model = this.model;
    final removeButton = IconButton(
      tooltip: context.t.bookmark.capitalizeFirst(),
      visualDensity: VisualDensity.compact,
      icon: Icon(
        LucideIcons.bookmark,
        size: 20,
        color: Theme.of(context).primaryColor,
      ),
      onPressed: () => PdmCommonActions.bookmarkBaseEventModel(context, model),
    );

    if (model is BookmarkOtherType) {
      final description = model.description.trim();

      return DashboardRow(
        onTap: () => model.isTag
            ? YNavigator.pushPage(context, (_) => SearchView(search: model.val))
            : openWebPage(url: model.val),
        leading: DashboardThumbnail(
          image: null,
          icon: model.isTag ? LucideIcons.hash : LucideIcons.link,
        ),
        title: DashboardItemTitle(model.val),
        subtitle: DashboardDetails(
          texts: [
            (model.isTag ? context.t.tag : context.t.link).capitalizeFirst(),
            if (!model.isTag && description.isNotEmpty) description,
          ],
        ),
        trailing: removeButton,
      );
    }

    final item = DashboardItem.of(model);

    return item == null
        ? const SizedBox.shrink()
        : DashboardItemRow(
            item: item,
            showType: true,
            showStats: false,
            menu: removeButton,
          );
  }
}
