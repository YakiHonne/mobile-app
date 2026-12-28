import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/models/user_drafts.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/logic/dashboard_cubits/dashboard_bookmarks_cubit/bookmarks_cubit.dart';
import 'package:yakihonne/logic/dashboard_cubits/dashboard_content_cubit/dashboard_content_cubit.dart';
import 'package:yakihonne/logic/dashboard_cubits/dashboard_home_cubit/dashboard_home_cubit.dart';
import 'package:yakihonne/logic/dashboard_cubits/dashboard_scheduled_cubit/dashboard_scheduled_cubit.dart';
import 'package:yakihonne/logic/metadata_cubit/metadata_cubit.dart';
import 'package:yakihonne/logic/notes_events_cubit/notes_events_cubit.dart';
import 'package:yakihonne/logic/points_management_cubit/points_management_cubit.dart';
import 'package:yakihonne/logic/subscription_cubit/subscription_cubit.dart';
import 'package:yakihonne/logic/theme_cubit/theme_cubit.dart';
import 'package:yakihonne/main.dart';
import 'package:yakihonne/models/article_model.dart';
import 'package:yakihonne/models/bookmark_list_model.dart';
import 'package:yakihonne/models/curation_model.dart';
import 'package:yakihonne/models/detailed_note_model.dart';
import 'package:yakihonne/models/flash_news_model.dart';
import 'package:yakihonne/models/unpaid_note.dart';
import 'package:yakihonne/models/video_model.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
import 'package:yakihonne/utils/utils.dart';
import 'package:yakihonne/views/dashboard_view/widgets/bookmarks/bookmarks_dashboard.dart';
import 'package:yakihonne/views/dashboard_view/widgets/content/content_dashboard.dart';
import 'package:yakihonne/views/dashboard_view/widgets/dashboard_items.dart';
import 'package:yakihonne/views/dashboard_view/widgets/dashboard_layout.dart';
import 'package:yakihonne/views/dashboard_view/widgets/drafts/drafts_dashboard.dart';
import 'package:yakihonne/views/dashboard_view/widgets/home/home_dashboard.dart';
import 'package:yakihonne/views/dashboard_view/widgets/interests/interests_dashboard.dart';
import 'package:yakihonne/views/dashboard_view/widgets/paid_notes/paid_notes_dashboard.dart';
import 'package:yakihonne/views/dashboard_view/widgets/scheduled/scheduled_dashboard.dart';
import 'package:yakihonne/views/widgets/common_thumbnail.dart';
import 'package:yakihonne/views/widgets/pull_down_global_button.dart';

const _previews = String.fromEnvironment('previews');
const _long =
    'A very long title that keeps going well past the edge of any phone screen '
    'so that the row has to decide what to do with it';

int _lastId = 0;
String _picture = '';

Event _event(
  int kind, {
  String content = '',
  List<List<String>> tags = const [],
  int day = 20,
}) =>
    Event(
      id: (++_lastId).toRadixString(16).padLeft(64, '0'),
      pubkey: currentSigner!.getPublicKey(),
      createdAt: DateTime(2026, 12, day).millisecondsSinceEpoch ~/ 1000,
      kind: kind,
      content: content,
      tags: tags,
      sig: '',
    );

Event _titled(int kind, String title, {String image = '', int day = 20}) =>
    _event(
      kind,
      content: 'Body',
      day: day,
      tags: [
        ['d', title],
        ['title', title],
        if (image.isNotEmpty) ['image', image],
      ],
    );

Article _article(String title, {bool isDraft = false, String image = ''}) =>
    Article.fromEvent(
      _titled(
        isDraft ? EventKind.LONG_FORM_DRAFT : EventKind.LONG_FORM,
        title,
        image: image,
      ),
      isDraft: isDraft,
    );

DetailedNoteModel _note(String content) =>
    DetailedNoteModel.fromEvent(_event(EventKind.TEXT_NOTE, content: content));

class _Metadata extends MetadataCubit {
  @override
  void requestMetadata(String pubkey) {}

  @override
  Future<List<Metadata>> fetchMetadata(List<String> pubkeys) async => [];
}

class _Home extends Cubit<DashboardHomeState> implements DashboardHomeCubit {
  _Home(super.state);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Content extends Cubit<DashboardContentState>
    implements DashboardContentCubit {
  _Content(super.state);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Scheduled extends Cubit<DashboardScheduledState>
    implements DashboardScheduledCubit {
  _Scheduled(super.state);

  @override
  Future<void> getScheduledNotes() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Bookmarks extends Cubit<DashboardBookmarksState>
    implements DashboardBookmarksCubit {
  _Bookmarks(super.state);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Points extends Cubit<PointsManagementState>
    implements PointsManagementCubit {
  _Points()
      : super(
          const PointsManagementState(
            isUpdated: true,
            isNew: false,
            currentXp: 0,
            standards: [],
            additionalXp: 0,
            currentLevel: 0,
            currentLevelXp: 0,
            nextLevelXp: 0,
            percentage: 0,
            consumablePoints: 0,
          ),
        );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Notes extends Cubit<NotesEventsState> implements NotesEventsCubit {
  _Notes()
      : super(
          const NotesEventsState(
            eventsStats: {},
            previousNotes: {},
            mutes: [],
            mutesEvents: [],
            bookmarks: {},
            deletedNotes: {},
          ),
        );

  final List<String> requested = [];

  @override
  void getContentStats(
    String id, {
    bool r = false,
    bool includeComments = false,
  }) =>
      requested.add(id);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Notes notes;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    localDatabaseRepository = LocalDatabaseRepository();
    themeCubit = ThemeCubit();
    nostrRepository = NostrDataRepository();
    metadataCubit = _Metadata();
    subscriptionCubit = SubscriptionCubit();
    notesEventsCubit = notes = _Notes();
    final keys = Keychain.generate();
    currentSigner = Bip340EventSigner(keys.private, keys.public);
    nostrRepository
      ..currentMetadata = Metadata.empty(pubkey: keys.public)
          .copyWith(name: 'Amira Haddad', displayName: 'Amira Haddad')
      ..interests = ['bitcoin', 'photography', 'open source', 'gardening']
      ..userDrafts = UserDrafts(
        pubkey: keys.public,
        replies: {},
        noteDraft: 'Thinking about what to share from the trip this week',
        articleDraft: ArticleAutoSaveModel(
          content: 'Body',
          title: 'A slow guide to running your own relay',
          description: '',
          isSensitive: false,
          tags: [],
        ).toJson(),
        smartWidgetsDraft: {},
      );
  });

  tearDown(() => currentSigner = null);

  DashboardHomeState homeState() => DashboardHomeState(
        stats: const {
          'followings': 312,
          'followers': 4820,
          'notes': 1290,
          'replies': 3405,
          'zaps_received': 182400,
          'zaps_received_count': 640,
        },
        popular: [
          _note('Good morning. The best relay is the one you run.'),
          _note('Good night'),
          _note('$_long. $_long. $_long'),
        ],
        drafts: [_article('Travel kit for 2027', isDraft: true)],
        latest: [
          _article('Why small relays matter more', image: _picture),
          _article('Notes from a year of publishing on Nostr'),
        ],
        isLoading: false,
        isLoadingDrafts: false,
      );

  BookmarkListModel bookmarkList(String title) => BookmarkListModel(
        id: title,
        title: title,
        description: '',
        image: title == 'Recipes' ? _picture : '',
        identifier: title,
        bookmarkedReplaceableEvents: [],
        bookmarkedEvents: ['1', '2'],
        pubkey: currentSigner!.getPublicKey(),
        createdAt: DateTime(2026, 12, 20),
        stringifiedEvent: '',
        bookmarkedUrls: [],
        bookmarkedTags: [],
      );

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    Size size = const Size(390, 844),
    DashboardHomeState? home,
    DashboardContentState? content,
    double textScale = 1,
    TextDirection direction = TextDirection.ltr,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      TranslationProvider(
        child: MultiBlocProvider(
          key: UniqueKey(),
          providers: [
            BlocProvider<MetadataCubit>.value(value: metadataCubit),
            BlocProvider<NotesEventsCubit>.value(value: notesEventsCubit),
            BlocProvider<PointsManagementCubit>(create: (_) => _Points()),
            BlocProvider<DashboardHomeCubit>(
              create: (_) => _Home(home ?? homeState()),
            ),
            BlocProvider<DashboardContentCubit>(
              create: (_) => _Content(
                content ??
                    DashboardContentState(
                      content: [
                        _article('Why small relays matter', image: _picture),
                        _article('Notes from a year of publishing on Nostr'),
                        _article(_long),
                      ],
                      isLoading: false,
                    ),
              ),
            ),
            BlocProvider<DashboardScheduledCubit>(
              create: (_) => _Scheduled(
                DashboardScheduledState(
                  notes: [
                    DvmPendingItem.fromMap({
                      'jobId': 'job',
                      'noteId': 'n' * 64,
                      'scheduledAt':
                          DateTime(2027).millisecondsSinceEpoch ~/ 1000,
                      'notePreview': {'content': 'Happy new year'},
                    }),
                  ],
                ),
              ),
            ),
            BlocProvider<DashboardBookmarksCubit>(
              create: (_) => _Bookmarks(
                DashboardBookmarksState(
                  refresh: false,
                  bookmarksLists: [
                    bookmarkList('Read later'),
                    bookmarkList('Recipes'),
                  ],
                ),
              ),
            ),
          ],
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: themeCubit.state.theme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(textScale)),
              child: Directionality(
                textDirection: direction,
                child: ResponsiveBreakpoints.builder(
                  breakpoints: AppConstants.responsiveBreakpoints,
                  child: child!,
                ),
              ),
            ),
            home: child,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
  }

  Map<String, Widget> screens() => {
        'home': const HomeDashboard(),
        'content': const ContentDashboard(),
        'articles': const ContentTypeList(type: AppContentType.article),
        'drafts': const DraftsDashboard(),
        'scheduled': const ScheduledDashboard(),
        'bookmarks': const BookmarksDashboard(),
        'interests': const InterestsDashboard(),
        'unpaid': const PaidNotesDashboard(),
      };

  group('overview', () {
    testWidgets('shows a count next to each section that has items',
        (tester) async {
      await localDatabaseRepository.saveUnpaidNote(
        currentSigner!.getPublicKey(),
        UnpaidNote(event: _event(EventKind.TEXT_NOTE, content: 'Pay me')),
      );
      await pump(tester, const HomeDashboard(), size: const Size(390, 1800));

      String? valueOf(String title) => tester
          .widget<DashboardRow>(
            find.ancestor(
              of: find.text(title),
              matching: find.byType(DashboardRow),
            ),
          )
          .value;

      expect(valueOf(t.drafts), '3');
      expect(valueOf(t.scheduled), '1');
      expect(valueOf(t.unpaidNotes), '1');
      expect(valueOf(t.bookmarks), '2');
      expect(valueOf(t.interests.capitalizeFirst()), '4');
      expect(valueOf(t.content), isNull);
      expect(find.text(t.zapSent), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('does not show zeros before the numbers arrive',
        (tester) async {
      await pump(
        tester,
        const HomeDashboard(),
        size: const Size(390, 1800),
        home: const DashboardHomeState(),
      );
      expect(find.text('0'), findsNothing);
      expect(find.text('–'), findsNWidgets(5));
      expect(find.byType(DashboardLoading), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('a section opens its own page', (tester) async {
      await pump(tester, const HomeDashboard());
      await tester.tap(find.text(t.content));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(ContentDashboard), findsOneWidget);
      expect(find.text(t.curations.capitalizeFirst()), findsOneWidget);
    });
  });

  group('drafts', () {
    test('a note alone counts as unfinished and keeps its type', () {
      nostrRepository.userDrafts!.articleDraft = '';
      expect(UnfinishedDraft.all().single.type, AppContentType.note);
    });

    test('a broken article draft is still listed', () {
      nostrRepository.userDrafts!.articleDraft = 'not json';
      expect(UnfinishedDraft.all().first.type, AppContentType.article);
    });

    testWidgets('lists unfinished and saved drafts', (tester) async {
      await pump(tester, const DraftsDashboard());
      expect(find.text(t.unfinished), findsOneWidget);
      expect(find.text(t.saved.capitalizeFirst()), findsOneWidget);
      expect(find.text('Travel kit for 2027'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('items', () {
    test('a note uses its first picture and drops it from the text', () {
      const url = 'https://example.com/a.JPG?x=1';
      const content = 'Look $url\n\nand https://example.com/page';
      expect(noteImage(content), url);
      expect(noteText(content), 'Look and https://example.com/page');
      expect(noteImage('no picture https://example.com'), isNull);
    });

    testWidgets('a short note is one line, a long one two, and taps go through',
        (tester) async {
      var taps = 0;
      Future<double> heightOf(String text) async {
        await pump(
          tester,
          Scaffold(
            body: Column(
              children: [
                DashboardItemRow(
                  item: DashboardItem.of(_note(text))!,
                  onTap: () => taps++,
                ),
              ],
            ),
          ),
        );
        await tester.tapAt(tester.getCenter(find.byType(DashboardItemTitle)));
        await tester.pump(const Duration(milliseconds: 500));
        return tester.getSize(find.byType(DashboardItemTitle)).height;
      }

      final short = await heightOf('Hi');
      final long = await heightOf('$_long $_long $_long');
      expect(long, moreOrLessEquals(short * 2, epsilon: 2));
      await heightOf('Hello nostr:${Nip19.encodePubkey('b' * 64)} there');
      expect(find.byType(ParsedText), findsOneWidget);
      expect(taps, 3);
    });

    test('a repost counts reactions on the original note', () async {
      final original = (await Event.genEvent(
        kind: EventKind.TEXT_NOTE,
        tags: const [],
        content: 'Original',
        signer: currentSigner,
      ))!;
      final item = DashboardItem.of(
        RepostModel.fromEvent(
          _event(EventKind.REPOST, content: jsonEncode(original.toJson())),
        ),
      )!;
      expect(item.isRepost, isTrue);
      expect(item.statsId, original.id);
      expect(item.model.id, isNot(original.id));
    });

    test('a repost without its note is left out', () {
      expect(
        DashboardItem.of(RepostModel.fromEvent(_event(EventKind.REPOST))),
        isNull,
      );
    });

    testWidgets('notes cannot be edited, articles can', (tester) async {
      Future<PullDownGlobalButton> menuOf(BaseEventModel model) async {
        await pump(
          tester,
          Scaffold(
            body: DashboardItemRow(
              item: DashboardItem.of(model)!,
              onDelete: (_) {},
            ),
          ),
        );
        return tester.widget(find.byType(PullDownGlobalButton));
      }

      expect((await menuOf(_note('Hello'))).enableEdit, isFalse);
      expect((await menuOf(_article('Hello'))).enableEdit, isTrue);
      expect(
        (await menuOf(_article('Hello', isDraft: true))).enableShare,
        isFalse,
      );
      expect(notes.requested, hasLength(2));
    });

    testWidgets('shows an icon instead of a picture when there is none',
        (tester) async {
      await pump(
        tester,
        const Scaffold(
          body: DashboardThumbnail(image: ' ', icon: LucideIcons.video),
        ),
      );
      expect(find.byType(CommonThumbnail), findsNothing);
      expect(find.byIcon(LucideIcons.video), findsOneWidget);
    });

    test('latest is newest first, two of each type', () {
      final latest = DashboardHomeCubit.latestOf([
        for (final day in [3, 9, 5])
          _titled(EventKind.LONG_FORM, '$day', day: day),
        _titled(EventKind.CURATION_ARTICLES, 'c', day: 7),
        _titled(EventKind.VIDEO_VERTICAL, 'v', day: 12),
      ]);
      expect(latest.map((e) => e.createdAt.day), [12, 9, 7, 5]);
      expect(latest.first, isA<VideoModel>());
      expect(latest[2], isA<Curation>());
    });
  });

  testWidgets('an empty list says so, a loading one does not', (tester) async {
    const page = ContentTypeList(type: AppContentType.video);
    await pump(tester, page, content: const DashboardContentState());
    expect(find.byType(DashboardLoading), findsOneWidget);
    expect(find.byType(DashboardEmpty), findsNothing);
    await pump(
      tester,
      page,
      content: const DashboardContentState(isLoading: false),
    );
    expect(find.byType(DashboardEmpty), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final isGlass in [false, true]) {
    testWidgets(
        'fits small phones, large text, long names and tablets '
        '(${isGlass ? 'glass' : 'normal'})', (tester) async {
      themeCubit.setFluidMode(isGlass);
      nostrRepository
        ..currentMetadata =
            nostrRepository.currentMetadata.copyWith(displayName: _long)
        ..interests = [_long]
        ..userDrafts!.noteDraft = _long;
      for (final (size, scale, direction) in [
        (const Size(320, 640), isGlass ? 1.6 : 2.0, TextDirection.ltr),
        (const Size(390, 844), 1.0, TextDirection.rtl),
        (const Size(1024, 1366), 1.0, TextDirection.ltr),
      ]) {
        for (final screen in screens().entries) {
          await pump(
            tester,
            screen.value,
            size: size,
            textScale: scale,
            direction: direction,
          );
          expect(
            tester.takeException(),
            isNull,
            reason: '${screen.key} at $size',
          );
        }
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('previews', skip: _previews.isEmpty, (tester) async {
    await tester.runAsync(() async {
      Future<void> load(String family, List<String> paths) async {
        final loader = FontLoader(family);
        for (final path in paths) {
          final bytes = await File(path).readAsBytes();
          loader.addFont(Future.value(ByteData.sublistView(bytes)));
        }
        await loader.load();
      }

      await load('DMSans', [
        for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold', 'Black'])
          'assets/fonts/DMSans-$weight.ttf',
      ]);
      await load(
        'packages/lucide_icons_flutter/Lucide',
        [Platform.environment['LUCIDE']!],
      );
    });
    _picture = 'data:image/png;base64,'
        '${base64Encode(File('test/logo.png').readAsBytesSync())}';
    addTearDown(() => _picture = '');
    for (final (mode, isGlass) in [
      (AppThemeMode.ivory, false),
      (AppThemeMode.graphite, false),
      (AppThemeMode.ivory, true),
      (AppThemeMode.graphite, true),
    ]) {
      themeCubit
        ..setTheme(mode: mode, primaryColor: themeCubit.state.primaryColor)
        ..setFluidMode(isGlass);
      for (final screen in screens().entries) {
        await pump(
          tester,
          screen.value,
          size: Size(390, screen.key == 'home' ? 1400 : 700),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 60)),
        );
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 300));
        }
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byType(RepaintBoundary).first,
        );
        await tester.runAsync(() async {
          final image = await boundary.toImage();
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          await File('$_previews/${mode.name}-$isGlass-${screen.key}.png')
              .writeAsBytes(data!.buffer.asUint8List());
        });
      }
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
