import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/models/event_stats.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:numeral/numeral.dart';
import 'package:pull_down_button/pull_down_button.dart';

import '../../../logic/notes_events_cubit/notes_events_cubit.dart';
import '../../../models/article_model.dart';
import '../../../models/curation_model.dart';
import '../../../models/detailed_note_model.dart';
import '../../../models/flash_news_model.dart';
import '../../../models/paid_note.dart';
import '../../../models/picture_model.dart';
import '../../../models/smart_widgets_components.dart';
import '../../../models/video_model.dart';
import '../../../routes/navigator.dart';
import '../../../utils/utils.dart';
import '../../add_content_view/add_content_view.dart';
import '../../article_view/article_view.dart';
import '../../curation_view/curation_view.dart';
import '../../note_view/note_view.dart';
import '../../smart_widgets_view/widgets/smart_widget_checker.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/fluid_pull_down_button.dart';
import '../../widgets/media_components/horizontal_video_view.dart';
import '../../widgets/media_components/picture_view.dart';
import '../../widgets/media_components/vertical_video_view.dart';
import '../../widgets/paid_note_hook.dart';
import '../../widgets/pull_down_global_button.dart';
import '../../widgets/response_snackbar.dart';
import 'dashboard_layout.dart';

const _maxNoteLength = 200;
final _urlRegex = RegExp(r'https?://\S+');
final _mentionRegex = RegExp('nostr:|npub1|nprofile1');

String? noteImage(String content) {
  for (final match in _urlRegex.allMatches(content)) {
    final url = match[0]!;
    final path = Uri.tryParse(url)?.path ?? '';
    final dot = path.lastIndexOf('.');
    if (dot != -1 && isImageExtension(path.substring(dot + 1))) {
      return url;
    }
  }
  return null;
}

String noteText(String content) {
  final text = content
      .replaceAllMapped(
        _urlRegex,
        (match) => noteImage(match[0]!) == null ? match[0]! : '',
      )
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  if (text.length <= _maxNoteLength) {
    return text;
  }

  final cut = text.lastIndexOf(' ', _maxNoteLength);
  return cut > 0
      ? '${text.substring(0, cut)}…'
      : '${text.characters.take(_maxNoteLength)}…';
}

class DashboardItem {
  const DashboardItem({
    required this.model,
    required this.title,
    required this.icon,
    required this.type,
    required this.kind,
    required this.open,
    this.statsId,
    this.image,
    this.emojis,
    this.paidClaim,
    this.isRepost = false,
  });

  static DashboardItem? of(BaseEventModel model) {
    if (model is Article) {
      return DashboardItem(
        model: model,
        title: model.title,
        image: model.image,
        icon: LucideIcons.fileText,
        type: model.isDraft ? t.draft : t.article,
        kind: model.isDraft ? EventKind.LONG_FORM_DRAFT : EventKind.LONG_FORM,
        statsId: model.isDraft
            ? null
            : '${EventKind.LONG_FORM}:${model.pubkey}:${model.identifier}',
        open: () => model.isDraft
            ? AddContentView(
                article: model,
                contentType: AppContentType.article,
              )
            : ArticleView(article: model),
      );
    }

    if (model is Curation) {
      return DashboardItem(
        model: model,
        title: model.title,
        image: model.image,
        icon: LucideIcons.library,
        type: t.curation,
        kind: model.kind,
        statsId: '${model.kind}:${model.pubkey}:${model.identifier}',
        open: () => CurationView(curation: model),
      );
    }

    if (model is VideoModel) {
      return DashboardItem(
        model: model,
        title: model.title,
        image: model.thumbnail,
        icon: LucideIcons.video,
        type: t.video,
        kind: model.kind,
        statsId: model.id,
        open: () => model.isHorizontal
            ? HorizontalVideoView(video: model)
            : VerticalVideoView(video: model),
      );
    }

    if (model is PictureModel) {
      return DashboardItem(
        model: model,
        title: model.title.isNotEmpty ? model.title : model.content,
        image: model.images.isEmpty ? null : model.images.first.url,
        icon: LucideIcons.image,
        type: t.picture,
        kind: EventKind.PICTURE,
        statsId: model.id,
        open: () => PictureView(picture: model),
      );
    }

    if (model is SmartWidget) {
      return DashboardItem(
        model: model,
        title: model.title,
        image: model.smartWidgetBox.image.url,
        icon: FeatureIcons.smartWidget,
        type: t.smartWidget,
        kind: EventKind.SMART_WIDGET_ENH,
        statsId:
            '${EventKind.SMART_WIDGET_ENH}:${model.pubkey}:${model.identifier}',
        open: () => SmartWidgetChecker(swm: model, naddr: model.getScheme()),
      );
    }

    if (model is RepostModel) {
      final event = model.getRepostedEvent();
      return event == null
          ? null
          : _ofNote(
              DetailedNoteModel.fromEvent(event),
              model: model,
              isRepost: true,
            );
    }

    return model is DetailedNoteModel ? _ofNote(model, model: model) : null;
  }

  static DashboardItem _ofNote(
    DetailedNoteModel note, {
    required BaseEventModel model,
    bool isRepost = false,
  }) =>
      DashboardItem(
        model: model,
        title: noteText(note.content),
        image: noteImage(note.content),
        emojis: note.emojis,
        icon: LucideIcons.stickyNote,
        type: t.note,
        kind: EventKind.TEXT_NOTE,
        statsId: note.id,
        paidClaim: note.paidClaim,
        isRepost: isRepost,
        open: () => NoteView(note: note),
      );

  final BaseEventModel model;
  final String title;
  final String? image;
  final Map<String, String>? emojis;
  final IconData icon;
  final String type;
  final int kind;
  final String? statsId;
  final PaidClaim? paidClaim;
  final bool isRepost;
  final Widget Function() open;

  bool get isNote => kind == EventKind.TEXT_NOTE;

  bool get isDraft => kind == EventKind.LONG_FORM_DRAFT;
}

class DashboardItemRow extends HookWidget {
  const DashboardItemRow({
    super.key,
    required this.item,
    this.showType = false,
    this.showStats = true,
    this.date,
    this.menu,
    this.onDelete,
    this.onTap,
  });

  final DashboardItem item;
  final bool showType;
  final bool showStats;
  final String? date;
  final Widget? menu;
  final ValueChanged<String>? onDelete;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isPaid = usePaidNote(item.paidClaim);

    void open() => onTap != null
        ? onTap!()
        : YNavigator.pushPage(context, (_) => item.open());

    return DashboardRow(
      onTap: open,
      leading: DashboardThumbnail(image: item.image, icon: item.icon),
      title: DashboardItemTitle(item.title, emojis: item.emojis),
      subtitle: DashboardDetails(
        texts: [
          if (showType) item.type.capitalizeFirst(),
          date ?? dateFormat2.format(item.model.createdAt),
          if (isPaid) context.t.paid.capitalizeFirst(),
          if (item.isRepost) context.t.reposted.capitalizeFirst(),
        ],
        stats: showStats && item.statsId != null
            ? DashboardStats(
                id: item.statsId!,
                includeComments: item.kind == EventKind.LONG_FORM ||
                    VideoModel.isVideo(item.kind),
              )
            : null,
      ),
      trailing: menu ?? DashboardItemMenu(item: item, onDelete: onDelete),
    );
  }
}

class DashboardItemTitle extends StatelessWidget {
  const DashboardItemTitle(this.text, {super.key, this.emojis});

  final String text;
  final Map<String, String>? emojis;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyMedium!;

    if (text.trim().isEmpty) {
      return Text(
        context.t.noTitle.capitalizeFirst(),
        style: style.copyWith(color: theme.highlightColor),
      );
    }

    final emojis = this.emojis;

    if (emojis != null && (emojis.isNotEmpty || text.contains(_mentionRegex))) {
      return IgnorePointer(
        child: ParsedText(
          text: text,
          emojis: emojis,
          style: style,
          minLines: 1,
          maxLines: 2,
          enableTruncation: false,
          disableNoteParsing: true,
          disableUrlParsing: true,
        ),
      );
    }

    return Text(
      text.trim(),
      style: style,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }
}

class DashboardDetails extends StatelessWidget {
  const DashboardDetails({super.key, required this.texts, this.stats});

  final List<String> texts;
  final Widget? stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Wrap(
      spacing: kDefaultPadding / 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          texts.join(' · '),
          style: theme.textTheme.labelMedium!.copyWith(
            color: theme.highlightColor,
          ),
        ),
        if (stats != null) stats!,
      ],
    );
  }
}

class DashboardStats extends HookWidget {
  const DashboardStats({
    super.key,
    required this.id,
    this.includeComments = false,
  });

  final String id;
  final bool includeComments;

  @override
  Widget build(BuildContext context) {
    useMemoized(
      () => notesEventsCubit.getContentStats(
        id,
        r: true,
        includeComments: includeComments,
      ),
      [id],
    );

    return BlocBuilder<NotesEventsCubit, NotesEventsState>(
      buildWhen: (previous, current) =>
          previous.eventsStats[id] != current.eventsStats[id] ||
          previous.mutes != current.mutes,
      builder: (context, state) {
        final stats = state.eventsStats[id];
        final zaps =
            stats?.getZapsData(state.mutes) ?? EventStats.emptyZapData();
        final values = <(IconData, num)>[
          (FeatureIcons.heart, stats?.reactions.length ?? 0),
          (FeatureIcons.comments, stats?.replies.length ?? 0),
          (FeatureIcons.zap, zaps['total'] as num),
        ];

        return Row(
          mainAxisSize: MainAxisSize.min,
          spacing: kDefaultPadding / 2.5,
          children: [
            for (final (icon, value) in values)
              if (value > 0) _Stat(icon: icon, value: value),
          ],
        );
      },
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.value});

  final IconData icon;
  final num value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: kDefaultPadding / 6,
      children: [
        AppIcon(icon, size: 12, color: theme.highlightColor),
        Text(
          value.numeral(digits: 1),
          style: theme.textTheme.labelMedium!.copyWith(
            color: theme.highlightColor,
          ),
        ),
      ],
    );
  }
}

class DashboardItemMenu extends StatelessWidget {
  const DashboardItemMenu({super.key, required this.item, this.onDelete});

  final DashboardItem item;
  final ValueChanged<String>? onDelete;

  @override
  Widget build(BuildContext context) {
    final kind = item.kind;
    final isWidget = item.model is SmartWidget;
    final isPublished = !item.isDraft;
    final hasId = item.isNote ||
        kind == EventKind.PICTURE ||
        kind == EventKind.VIDEO_HORIZONTAL ||
        kind == EventKind.VIDEO_VERTICAL;

    return PullDownGlobalButton(
      model: item.model,
      icon: LucideIcons.ellipsis,
      iconColor: Theme.of(context).highlightColor,
      iconSize: 20,
      size: 32,
      enablePostInNote: isPublished && !item.isNote,
      enableCheckValidity: isWidget,
      enableClone: isWidget,
      enableShowRawEvent: true,
      enableEdit: !item.isNote && kind != EventKind.PICTURE,
      enableCopyId: isPublished && hasId,
      enableCopyNaddr: isPublished && !hasId,
      enableShare: isPublished,
      enableDelete: onDelete != null,
      onDelete: () => confirmDashboardDelete(
        context,
        type: item.type,
        onDelete: () => onDelete!(item.model.id),
      ),
    );
  }
}

void confirmDashboardDelete(
  BuildContext context, {
  required String type,
  required VoidCallback onDelete,
}) =>
    showCupertinoDeletionDialogue(
      context: context,
      title: context.t.deleteContent(type: type).capitalizeFirst(),
      description: context.t.confirmDeleteContent(type: type).capitalizeFirst(),
      buttonText: context.t.delete.capitalizeFirst(),
      onDelete: onDelete,
    );

class DashboardCreateButton extends StatelessWidget {
  const DashboardCreateButton({super.key, this.onReturn});

  final VoidCallback? onReturn;

  @override
  Widget build(BuildContext context) => FluidPullDownButton(
        animationBuilder: (_, __, child) => child,
        routeTheme: PullDownMenuRouteTheme(
          backgroundColor: Theme.of(context).cardColor,
        ),
        itemBuilder: (_) => [
          for (final (type, icon, title) in [
            (
              AppContentType.note,
              FeatureIcons.addNote,
              context.t.postNote,
            ),
            (
              AppContentType.article,
              FeatureIcons.addArticle,
              context.t.postArticle,
            ),
            (
              AppContentType.smartWidget,
              FeatureIcons.addSmartWidget,
              context.t.postSmartWidget,
            ),
          ])
            PullDownMenuItem(
              title: title.capitalizeFirst(),
              iconWidget: AppIcon(
                icon,
                size: 20,
                color: Theme.of(context).primaryColorDark,
              ),
              itemTheme: PullDownMenuItemTheme(
                textStyle: Theme.of(context).textTheme.labelLarge,
              ),
              onTap: () => openDashboardEditor(
                context,
                type,
                onReturn: onReturn,
              ),
            ),
        ],
        buttonBuilder: (context, showMenu) => DashboardAction(
          icon: LucideIcons.plus,
          tooltip: context.t.add.capitalizeFirst(),
          onTap: showMenu,
        ),
      );
}

Future<void> openDashboardEditor(
  BuildContext context,
  AppContentType type, {
  bool selectFirstSmartWidgetDraft = false,
  VoidCallback? onReturn,
}) async {
  await YNavigator.pushPage(
    context,
    (_) => AddContentView(
      contentType: type,
      selectFirstSmartWidgetDraft: selectFirstSmartWidgetDraft ? true : null,
    ),
  );
  onReturn?.call();
}
