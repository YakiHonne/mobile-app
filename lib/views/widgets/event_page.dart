import 'package:flutter/widgets.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../models/article_model.dart';
import '../../models/curation_model.dart';
import '../../models/detailed_note_model.dart';
import '../../models/picture_model.dart';
import '../../models/smart_widgets_components.dart';
import '../../models/video_model.dart';
import '../article_view/article_view.dart';
import '../curation_view/curation_view.dart';
import '../note_view/note_view.dart';
import '../smart_widgets_view/widgets/smart_widget_checker.dart';
import 'media_components/horizontal_video_view.dart';
import 'media_components/picture_view.dart';
import 'media_components/vertical_video_view.dart';

Widget? eventPage(Event event) {
  switch (event.kind) {
    case EventKind.LONG_FORM:
      return ArticleView(article: Article.fromEvent(event));
    case EventKind.CURATION_ARTICLES:
    case EventKind.CURATION_VIDEOS:
      return CurationView(curation: Curation.fromEvent(event, ''));
    case EventKind.VIDEO_HORIZONTAL:
    case EventKind.LEGACY_VIDEO_HORIZONTAL:
      return HorizontalVideoView(video: VideoModel.fromEvent(event));
    case EventKind.VIDEO_VERTICAL:
    case EventKind.LEGACY_VIDEO_VERTICAL:
      return VerticalVideoView(video: VideoModel.fromEvent(event));
    case EventKind.TEXT_NOTE:
    case EventKind.HIGHLIGHT:
    case EventKind.COMMENT:
      return NoteView(note: DetailedNoteModel.fromEvent(event));
    case EventKind.PICTURE:
      return PictureView(picture: PictureModel.fromEvent(event));
    case EventKind.SMART_WIDGET_ENH:
      final widget = SmartWidget.fromEvent(event);
      return SmartWidgetChecker(naddr: widget.getScheme(), swm: widget);
  }
  return null;
}
