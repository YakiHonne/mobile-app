import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/logic/communities_cubit/communities_cubit.dart';
import 'package:yakihonne/logic/metadata_cubit/metadata_cubit.dart';
import 'package:yakihonne/logic/theme_cubit/theme_cubit.dart';
import 'package:yakihonne/main.dart';
import 'package:yakihonne/models/community_models.dart';
import 'package:yakihonne/repositories/communities_repository.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
import 'package:yakihonne/utils/utils.dart';
import 'package:yakihonne/views/communities_view/communities_view.dart';
import 'package:yakihonne/views/communities_view/widgets/community_common.dart';
import 'package:yakihonne/views/widgets/adaptive_smart_refresher.dart';

class _Communities extends Cubit<CommunitiesState>
    implements CommunitiesCubit {
  _Communities()
      : super(
          CommunitiesState(
            isLoading: false,
            isListLoaded: true,
            communities: [
              CommunityEntry(
                groupId: GroupId('g', 'wss://groups.example'),
                savedName: 'A community with a rather long name to fit',
              ),
            ],
          ),
        );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    localDatabaseRepository = LocalDatabaseRepository();
    themeCubit = ThemeCubit();
    nostrRepository = NostrDataRepository();
    metadataCubit = MetadataCubit();
    communitiesRepository = CommunitiesRepository(followed: () => []);
    communitiesCubit = _Communities();
    final keys = Keychain.generate();
    currentSigner = Bip340EventSigner(keys.private, keys.public);
    addTearDown(() => currentSigner = null);
  });

  testWidgets('the list uses the pane width with its tabs on top',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final isFluid in [false, true]) {
      themeCubit.setFluidMode(isFluid);
      for (final width in [400.0, 700.0, 1000.0]) {
        tester.view.physicalSize = Size(width, 800);
        await tester.pumpWidget(
          TranslationProvider(
            child: MultiBlocProvider(
              key: UniqueKey(),
              providers: [
                BlocProvider<MetadataCubit>.value(value: metadataCubit),
                BlocProvider<ThemeCubit>.value(value: themeCubit),
              ],
              child: MaterialApp(
                theme: themeCubit.state.theme,
                home: ResponsiveBreakpoints.builder(
                  breakpoints: AppConstants.responsiveBreakpoints,
                  child: Scaffold(
                    body: CommunitiesView(
                      scrollController: ScrollController(),
                      barsVisible: ValueNotifier(true),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));
        final reason = 'fluid: $isFluid, width: $width';
        expect(tester.takeException(), isNull, reason: reason);
        expect(find.byType(DesktopRefreshButton), findsOneWidget);
        expect(
          tester.getTopLeft(find.byType(CommunityTabs)).dy,
          lessThan(40),
          reason: reason,
        );
        final name = find.text('A community with a rather long name to fit');
        expect(name, findsOneWidget);
        expect(
          tester.getTopLeft(find.byType(CommunityAvatar)).dx,
          lessThanOrEqualTo(width == 1000 ? 140 : 20),
          reason: reason,
        );
      }
    }
  });
}
