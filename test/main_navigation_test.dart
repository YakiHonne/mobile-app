import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:yakihonne/logic/main_cubit/main_cubit.dart';
import 'package:yakihonne/utils/enums.dart';
import 'package:yakihonne/views/main_view/main_view.dart';
import 'package:yakihonne/views/main_view/widgets/bottom_navigation_bar.dart';
import 'package:yakihonne/views/main_view/widgets/drawer_view.dart';

void main() {
  test('every main view has one index and one scroll key', () {
    expect(
      indexMap.values.toList()..sort(),
      List.generate(mainScrollStorageKeys.length, (i) => i),
    );
    for (final entry in indexMap.entries) {
      expect(mainScrollStorageKeys[entry.value], entry.key.name);
    }
  });

  test('indexes hard-coded in the app bar stay in place', () {
    expect(indexMap[MainViews.media], 1);
    expect(indexMap[MainViews.dms], 3);
  });

  test('the glass bar has four tabs without media', () {
    expect(kGlassNavigationViews, [
      MainViews.leading,
      MainViews.communities,
      MainViews.wallet,
      MainViews.dms,
    ]);
  });

  test('every main view can be restored, unknown names open home', () {
    for (final view in indexMap.keys) {
      expect(mainViewFromName(view.name), view);
    }
    expect(mainViewFromName(null), MainViews.leading);
    expect(mainViewFromName('removed'), MainViews.leading);
  });

  group('create menu', () {
    Future<List<String>> pump(
      WidgetTester tester,
      double width, {
      TextDirection direction = TextDirection.ltr,
    }) async {
      final tapped = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: direction,
            child: Center(
              child: SizedBox(
                width: width,
                child: CreateMenuRow(
                  items: [
                    for (final title in ['N', 'A', 'M', 'C', 'W'])
                      (
                        icon: LucideIcons.usersRound,
                        title: title,
                        subtitle: title,
                        onTap: () => tapped.add(title),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      return tapped;
    }

    testWidgets('scrolls to the last item when narrow', (tester) async {
      final tapped = await pump(tester, 300);
      final row = tester.getRect(find.byType(CreateMenuRow));

      final last = tester.getRect(find.byType(GestureDetector).last);
      expect(last.left, lessThan(row.right));
      expect(last.right, greaterThan(row.right));
      expect(
        tester.state<ScrollableState>(find.byType(Scrollable)).position
            .maxScrollExtent,
        greaterThan(0),
      );

      await tester.drag(find.byType(CreateMenuRow), const Offset(-200, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('W').first);
      expect(tapped, ['W']);
    });

    testWidgets('starts on the right in RTL', (tester) async {
      await pump(tester, 330, direction: TextDirection.rtl);
      expect(
        tester.getCenter(find.text('N').first).dx,
        greaterThan(tester.getCenter(find.text('W').first).dx),
      );
    });

    testWidgets('fills a wide bar without scrolling', (tester) async {
      await pump(tester, 600);
      expect(
        tester.state<ScrollableState>(find.byType(Scrollable)).position
            .maxScrollExtent,
        0,
      );
      final row = tester.getRect(find.byType(CreateMenuRow));
      expect(
        row.right - tester.getCenter(find.text('W').first).dx,
        closeTo(tester.getCenter(find.text('N').first).dx - row.left, 1),
      );
    });
  });

  testWidgets('drawer item shows its subtitle', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: DrawerItem(
            isSelected: false,
            onClicked: () {},
            icon: LucideIcons.compass,
            selectedIcon: LucideIcons.compass,
            title: 'Explore',
            subtitle: 'Packs',
          ),
        ),
      ),
    );
    expect(find.text('Packs'), findsOneWidget);
  });
}
