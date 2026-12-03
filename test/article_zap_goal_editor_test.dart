import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/db/nostr_cache_manager.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/nostr_core.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/logic/subscription_cubit/subscription_cubit.dart';
import 'package:yakihonne/logic/theme_cubit/theme_cubit.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
import 'package:yakihonne/utils/utils.dart';
import 'package:yakihonne/views/add_content_view/related_adding_views/article_widgets/article_publish_sections.dart';
import 'package:yakihonne/views/add_content_view/related_adding_views/article_widgets/article_zap_goal_editor.dart';
import 'package:yakihonne/views/widgets/zap_goal_fields.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const pubkey =
      'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    localDatabaseRepository = LocalDatabaseRepository();
    themeCubit = ThemeCubit();
    nostrRepository = NostrDataRepository();
    subscriptionCubit = SubscriptionCubit();
    nc = _EmptyRelay();
    currentUserRelayList = UserRelayList(
      pubkey: pubkey,
      relays: {},
      createdAt: 0,
      refreshedTimestamp: 0,
    );
  });

  Widget buildEditor({
    required Metadata owner,
    required ValueNotifier<ArticleGoalAction> action,
    List<String>? goalTag,
    Future<bool> Function(Metadata)? checkWallet,
    VoidCallback? onEditProfile,
    bool canEditProfile = true,
  }) {
    final amount = TextEditingController();
    final description = TextEditingController();
    final endDate = ValueNotifier<DateTime?>(null);

    return TranslationProvider(
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ValueListenableBuilder<ArticleGoalAction>(
              valueListenable: action,
              builder: (_, __, ___) => ArticleZapGoalEditor(
                pubkey: pubkey,
                goalTag: goalTag,
                action: action,
                amount: amount,
                description: description,
                endDate: endDate,
                ownerOverride: owner,
                checkWallet: checkWallet,
                onEditProfile: onEditProfile,
                canEditProfile: canEditProfile,
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets(
      'shows Lightning address warning immediately and hides fields when missing',
      (tester) async {
    final action = ValueNotifier(ArticleGoalAction.keep);
    var editTapped = false;

    await tester.pumpWidget(
      buildEditor(
        owner: Metadata.empty(pubkey: pubkey),
        action: action,
        onEditProfile: () => editTapped = true,
      ),
    );

    expect(find.byType(ZapGoalFields), findsNothing);
    expect(find.text(t.zapGoalWalletRequired), findsNothing);

    await tester.tap(find.text(t.addZapGoal));
    await tester.pumpAndSettle();

    expect(find.text(t.zapGoalWalletRequired), findsOneWidget);
    expect(find.text(t.editProfile.capitalizeFirst()), findsOneWidget);
    expect(find.byType(ZapGoalFields), findsNothing);
    expect(action.value, ArticleGoalAction.keep);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text(t.editProfile.capitalizeFirst()));
    await tester.pump();
    expect(editTapped, isTrue);
  });

  testWidgets('opens ZapGoalFields when wallet is compatible', (tester) async {
    final action = ValueNotifier(ArticleGoalAction.keep);

    await tester.pumpWidget(
      buildEditor(
        owner: Metadata.empty(pubkey: pubkey)
            .copyWith(lud16: 'maya@wallet.yakihonne.com'),
        action: action,
        checkWallet: (_) async => true,
      ),
    );

    await tester.tap(find.text(t.addZapGoal));
    await tester.pumpAndSettle();

    expect(find.byType(ZapGoalFields), findsOneWidget);
    expect(find.text(t.zapGoalWalletRequired), findsNothing);
    expect(action.value, ArticleGoalAction.create);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'reverts to keep and shows warning when LNURL wallet lacks Nostr support',
      (tester) async {
    final action = ValueNotifier(ArticleGoalAction.keep);
    var checkCalls = 0;

    await tester.pumpWidget(
      buildEditor(
        owner: Metadata.empty(pubkey: pubkey)
            .copyWith(lud16: 'maya@unsupported.example'),
        action: action,
        checkWallet: (_) async {
          checkCalls++;
          return false;
        },
      ),
    );

    await tester.tap(find.text(t.addZapGoal));
    await tester.pumpAndSettle();

    expect(checkCalls, 1);
    expect(find.text(t.zapGoalWalletRequired), findsOneWidget);
    expect(find.byType(ZapGoalFields), findsNothing);
    expect(action.value, ArticleGoalAction.keep);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'existing goal can still be removed without wallet, while Replace warns',
      (tester) async {
    final action = ValueNotifier(ArticleGoalAction.keep);

    await tester.pumpWidget(
      buildEditor(
        owner: Metadata.empty(pubkey: pubkey),
        action: action,
        goalTag: const ['goal', 'existing-goal-id'],
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(PublishToggleRow));
    await tester.pumpAndSettle();
    expect(action.value, ArticleGoalAction.remove);
    expect(find.text(t.zapGoalWillRemove), findsOneWidget);

    await tester.tap(find.byType(PublishToggleRow));
    await tester.pumpAndSettle();
    expect(action.value, ArticleGoalAction.keep);

    await tester.tap(find.text(t.replaceZapGoal));
    await tester.pumpAndSettle();
    expect(find.text(t.zapGoalWalletRequired), findsOneWidget);
    expect(find.byType(ZapGoalFields), findsNothing);
    expect(action.value, ArticleGoalAction.keep);
    expect(tester.takeException(), isNull);
  });
}

class _EmptyRelay extends Fake implements NostrCore {
  @override
  final NostrDB db = _EmptyDb();

  @override
  List<String> activeRelays() => [];

  @override
  List<String> missingRelays(List<String> currentRelays) => [];

  @override
  Future<String> doQuery(
    List<Filter> filters,
    List<String> relays, {
    int timeOut = 5,
    bool includeExpired = true,
    EventsSource source = EventsSource.cacheFirst,
    void Function()? onFinished,
    void Function(Event, String)? eventCallBack,
    void Function(String, OKEvent, String, List<String>)? eoseCallBack,
    int? startingTimeout,
    Duration? connectTimeout,
  }) async =>
      'test-sub';
}

class _EmptyDb extends Fake implements NostrDB {
  @override
  Future<Event?> loadEventById(String id, bool r) async => null;

  @override
  Future<UserRelayList?> loadUserRelayList(String pubkey) async => null;
}
