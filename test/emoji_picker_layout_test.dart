import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/common/functions/functions_set.dart';
import 'package:yakihonne/i18n/translations/translations.g.dart';
import 'package:yakihonne/views/widgets/custom_emoji_picker.dart';
import 'package:yakihonne/views/widgets/reactions_box.dart';

void main() {
  testWidgets(
      'reaction popup opens above a bottom-right anchor and fits above the keyboard',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(340, 580);
    tester.view.viewPadding =
        const FakeViewPadding(left: 12, top: 22, right: 16, bottom: 18);
    addTearDown(tester.view.reset);
    final anchor = GlobalKey();
    await tester.pumpWidget(TranslationProvider(
        child: MaterialApp(
      home: Scaffold(
          body: Align(
        alignment: Alignment.bottomRight,
        child: Builder(
            builder: (context) => TextButton(
                  key: anchor,
                  onPressed: () => showReactionPopup(context, anchor, (_) {}),
                  child: const Text('React'),
                )),
      )),
    )));
    await tester.tap(find.text('React'));
    await tester.pumpAndSettle();
    final popup = find
        .descendant(
            of: find.byType(ReactionsBox), matching: find.byType(Material))
        .first;
    final topOfAnchor = tester.getTopLeft(find.byKey(anchor)).dy;
    expect(tester.getRect(popup).bottom, lessThan(topOfAnchor));
    expect(tester.getRect(popup).right, lessThanOrEqualTo(314));
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    expect(tester.getRect(popup).bottom, lessThan(topOfAnchor));

    final search = find.byType(TextField);
    await tester.showKeyboard(search);
    tester.view.viewInsets = const FakeViewPadding(bottom: 425);
    await tester.pumpAndSettle();
    expect(tester.getRect(popup).top, greaterThanOrEqualTo(32));
    expect(tester.getRect(popup).bottom, lessThanOrEqualTo(145));
    expect(tester.getRect(search).overlaps(tester.getRect(popup)), isTrue);
    await tester.enterText(search, 'zzknownemptyzz');
    await tester.pumpAndSettle();
    expect(find.text('No matching emojis.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'composer sheet keeps search focused and results scrollable in short landscape',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(660, 330);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(TranslationProvider(
        child: MaterialApp(
      home: Scaffold(
          body: Builder(
              builder: (context) => TextButton(
                    onPressed: () => showEmojiPicker(context),
                    child: const Text('Open'),
                  ))),
    )));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final search = find.byType(TextField);
    await tester.showKeyboard(search);
    tester.view.viewInsets = const FakeViewPadding(bottom: 225);
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(EmojiPickerPanel)).bottom,
        lessThanOrEqualTo(105));
    expect(
        tester
            .widget<EditableText>(find.byType(EditableText))
            .focusNode
            .hasFocus,
        isTrue);
    final results = find.byType(CustomScrollView);
    final resultsScrollable = find
        .descendant(
          of: results,
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.drag(results, const Offset(0, -100));
    await tester.pumpAndSettle();
    expect(tester.state<ScrollableState>(resultsScrollable).position.pixels,
        greaterThan(0));
    await tester.enterText(search, 'zzknownemptyzz');
    await tester.pumpAndSettle();
    expect(find.text('No matching emojis.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
