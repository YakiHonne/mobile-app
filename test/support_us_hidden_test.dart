import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:yakihonne/logic/suggestion_box_cubit/suggestions_box_cubit.dart';
import 'package:yakihonne/logic/theme_cubit/theme_cubit.dart';
import 'package:yakihonne/models/app_models/app_customization.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
import 'package:yakihonne/utils/utils.dart';
import 'package:yakihonne/views/settings_view/widgets/property_version.dart';
import 'package:yakihonne/views/widgets/custom_icon_buttons.dart';
import 'package:yakihonne/views/widgets/suggestions_box/donations.dart';
import 'package:yakihonne/views/widgets/suggestions_box/multi_suggestion_box.dart';

class _ThemeCubit extends Cubit<ThemeState> implements ThemeCubit {
  _ThemeCubit()
      : super(ThemeState(
          textScaleFactor: 1,
          mode: AppThemeMode.graphite,
          isFluid: false,
          fluidCards: false,
          glassQuality: GlassQuality.minimal,
          theme: ThemeData.light(),
          primaryColor: Colors.orange,
        ));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Suggestions extends Cubit<SuggestionsBoxState>
    implements SuggestionsBoxCubit {
  _Suggestions()
      : super(const SuggestionsBoxState(
          trendingUsers24: [],
          notes: [],
          articles: [],
          suggestions: [],
        ));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _app(Widget child) => TranslationProvider(
      child: BlocProvider<ThemeCubit>.value(
        value: themeCubit,
        child: MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: child)),
        ),
      ),
    );

void main() {
  setUp(() {
    themeCubit = _ThemeCubit();
    nostrRepository = NostrDataRepository();
    currentSigner = null;
  });

  testWidgets('donation box stays hidden even when saved as shown',
      (tester) async {
    nostrRepository.currentAppCustomization =
        AppCustomization(pubkey: 'fixture');
    final suggestions = _Suggestions();
    addTearDown(suggestions.close);

    await tester.pumpWidget(_app(
      BlocProvider<SuggestionsBoxCubit>.value(
        value: suggestions,
        child: const MultiSuggestionBox(index: 4, isLeading: true),
      ),
    ));

    expect(find.byType(SuggestedDonations), findsNothing);
    expect(find.text('Donations'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('version section has no zap button', (tester) async {
    await tester.pumpWidget(_app(const PropertyVersion()));

    final icons = tester
        .widgetList<CustomIconButton>(find.byType(CustomIconButton))
        .map((button) => button.icon)
        .toList();

    expect(icons, hasLength(2));
    expect(icons, isNot(contains(FeatureIcons.zap)));
    expect(find.textContaining('Support us'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
