import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:pull_down_button/pull_down_button.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/globals.dart';
import 'package:yakihonne/i18n/translations/translations.g.dart';
import 'package:yakihonne/logic/add_media_cubit/add_media_cubit.dart';
import 'package:yakihonne/logic/profile_cubit/profile_cubit.dart';
import 'package:yakihonne/logic/theme_cubit/theme_cubit.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';
import 'package:yakihonne/views/add_content_view/widgets/add_media_bottom_navigation_bar.dart';
import 'package:yakihonne/views/profile_view/profile_view.dart';
import 'package:yakihonne/views/widgets/premium_mark.dart';

const _previews = String.fromEnvironment('previews');

class _AddMedia extends AddMediaCubit {
  void show(List<String> relays) =>
      emit(AddMediaState(premiumRelays: relays));
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    localDatabaseRepository = LocalDatabaseRepository();
    themeCubit = ThemeCubit();
    final keys = Keychain.generate();
    currentSigner = Bip340EventSigner(keys.private, keys.public);
  });

  tearDown(() => currentSigner = null);

  Future<_AddMedia> pump(
    WidgetTester tester, {
    required List<String> relays,
    bool isVideo = false,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(375, 260);
    addTearDown(tester.view.reset);
    final cubit = _AddMedia()..show(relays);
    addTearDown(cubit.close);
    var isPremium = false;
    await tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          theme: themeCubit.state.theme,
          home: BlocProvider<AddMediaCubit>.value(
            value: cubit,
            child: RepaintBoundary(
              child: Scaffold(
                body: StatefulBuilder(
                  builder: (context, setState) => Column(
                    children: [
                      Expanded(
                        child: Center(
                          child: SizedBox.square(
                            dimension: 80,
                            child: PremiumMarkedTile(
                              isPremium: true,
                              child: ColoredBox(
                                color: Theme.of(context).cardColor,
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (isPremium) const PremiumPostNotice(),
                      AddMediaBottomNavigationBar(
                        media: ValueNotifier(File('a.jpg')),
                        isVideo: ValueNotifier(isVideo),
                        description: ValueNotifier(''),
                        thumbnail: ValueNotifier(''),
                        isSensitive: ValueNotifier(false),
                        onMediaSelected: (_, __) {},
                        isPremium: isPremium,
                        onPremiumChanged: (value) =>
                            setState(() => isPremium = value),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return cubit;
  }

  Finder toggle() => find.descendant(
        of: find.byType(AddMediaBottomNavigationBar),
        matching: find.byIcon(LucideIcons.crown),
      );

  testWidgets('the premium button shows once a premium relay is found',
      (tester) async {
    final cubit = await pump(tester, relays: const []);
    expect(toggle(), findsNothing);

    cubit.show(const ['wss://premium.test']);
    await tester.pumpAndSettle();
    expect(toggle(), findsOneWidget);
    expect(find.byType(PremiumPostNotice), findsNothing);

    await tester.tap(toggle());
    await tester.pumpAndSettle();
    expect(find.text(t.premiumPostNotice), findsOneWidget);
    await tester.tap(toggle());
    await tester.pumpAndSettle();
    expect(find.byType(PremiumPostNotice), findsNothing);
  });

  testWidgets('the video buttons still fit with the premium one',
      (tester) async {
    await pump(tester, relays: const ['wss://premium.test'], isVideo: true);
    expect(toggle(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the premium tab offers notes, articles and media',
      (tester) async {
    PremiumContentType? picked;
    await tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          theme: themeCubit.state.theme,
          home: Scaffold(
            body: Center(
              child: PremiumContentFilter(
                selected: PremiumContentType.notes,
                onChanged: (type) => picked = type,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byIcon(LucideIcons.chevronDown));
    await tester.pumpAndSettle();
    final items =
        tester.widgetList<PullDownMenuItem>(find.byType(PullDownMenuItem));
    expect(items.map((i) => i.title), ['Notes', 'Articles', 'Media']);
    expect(items.map((i) => i.selected), [true, false, false]);
    items.last.onTap!();
    expect(picked, PremiumContentType.media);
  });

  testWidgets('previews', skip: _previews.isEmpty, (tester) async {
    await tester.runAsync(() async {
      for (final (family, path) in [
        ('DMSans', 'assets/fonts/DMSans-Medium.ttf'),
        (
          'packages/lucide_icons_flutter/Lucide',
          Platform.environment['LUCIDE']!,
        ),
      ]) {
        final bytes = await File(path).readAsBytes();
        await (FontLoader(family)
              ..addFont(Future.value(ByteData.sublistView(bytes))))
            .load();
      }
    });
    for (final mode in [AppThemeMode.graphite, AppThemeMode.ivory]) {
      themeCubit.setTheme(
        mode: mode,
        primaryColor: themeCubit.state.primaryColor,
      );
      await pump(tester, relays: const ['wss://p.test'], isVideo: true);
      for (final isOn in [false, true]) {
        if (isOn) {
          await tester.tap(toggle());
          await tester.pumpAndSettle();
        }
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byType(RepaintBoundary).first,
        );
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 2);
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          await File('$_previews/${mode.name}-$isOn.png')
              .writeAsBytes(data!.buffer.asUint8List());
        });
      }
    }
  });
}
