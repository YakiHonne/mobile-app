import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/common/nostr_features/custom_emojis.dart';
import 'package:yakihonne/globals.dart';
import 'package:yakihonne/i18n/translations/translations.g.dart';
import 'package:yakihonne/logic/theme_cubit/theme_cubit.dart';
import 'package:yakihonne/logic/write_note_cubit/write_note_cubit.dart';
import 'package:yakihonne/models/detailed_note_model.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
import 'package:yakihonne/views/widgets/content_published_modal.dart';
import 'package:yakihonne/views/widgets/custom_emoji_text.dart';
import 'package:yakihonne/views/widgets/parsed_content_display.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final signer = _signer(42);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    localDatabaseRepository = LocalDatabaseRepository();
    themeCubit = ThemeCubit();
    nostrRepository = NostrDataRepository();
  });

  test('WriteNoteCubit.previewEmojis resolves picked and typed shortcodes',
      () async {
    final pubkey = signer.getPublicKey();
    final address = '30030:$pubkey:pack';
    final pack = (await Event.genEvent(
      signer: signer,
      kind: 30030,
      content: '',
      tags: [
        ['d', 'pack'],
        ['title', 'Pack'],
        ['emoji', 'cat', 'https://example.org/cat.gif'],
        ['emoji', 'party', 'https://example.org/pack-party.png'],
        ['emoji', 'unused', 'https://example.org/unused.png'],
      ],
    ))!;

    await prefs.setString(
      'custom_emoji_library_v1_$pubkey',
      jsonEncode({
        'syncAfter': DateTime.now()
            .add(const Duration(minutes: 30))
            .millisecondsSinceEpoch,
        'saved': [address],
        'singles': [],
        'packs': [pack.toJson()],
      }),
    );

    final cubit = WriteNoteCubit(null, isMention: false, isQuote: false);
    addTearDown(cubit.close);

    cubit.addCustomEmoji(
      const CustomEmoji('party', 'https://example.org/picked-party.gif'),
    );

    final emojis = await cubit.previewEmojis(
      'Hello :party: and :cat: and :missing:',
      signer,
    );

    expect(emojis, {
      'party': 'https://example.org/picked-party.gif',
      'cat': 'https://example.org/cat.gif',
    });
  });

  testWidgets('NotePublishedPreview renders custom emoji images from note tags',
      (tester) async {
    final event = (await Event.genEvent(
      signer: signer,
      kind: EventKind.TEXT_NOTE,
      content: 'Live note :cat-dance:',
      tags: [
        ['emoji', 'cat-dance', 'https://example.org/cat.gif'],
      ],
    ))!;
    final note = DetailedNoteModel.fromEvent(event);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NotePublishedPreview(note: note),
        ),
      ),
    );

    expect(find.byType(CustomEmojiText), findsOneWidget);
    final emojiImage = tester.widget<CustomEmojiImage>(
      find.descendant(
        of: find.byType(CustomEmojiText),
        matching: find.byType(CustomEmojiImage),
      ),
    );
    expect(emojiImage.emoji.shortcode, 'cat-dance');
    expect(emojiImage.emoji.image, 'https://example.org/cat.gif');
  });

  testWidgets('NotePublishedPreview falls back to plain Text when no emojis',
      (tester) async {
    final event = (await Event.genEvent(
      signer: signer,
      kind: EventKind.TEXT_NOTE,
      content: 'Plain note without custom emojis',
      tags: const [],
    ))!;
    final note = DetailedNoteModel.fromEvent(event);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NotePublishedPreview(note: note),
        ),
      ),
    );

    expect(find.byType(CustomEmojiText), findsNothing);
    expect(find.text('Plain note without custom emojis'), findsOneWidget);
  });

  testWidgets('ParsedContentDisplay renders custom emojis in preview modal',
      (tester) async {
    await tester.pumpWidget(
      TranslationProvider(
        child: const MaterialApp(
          home: Scaffold(
            body: ParsedContentDisplay(
              content: 'Preview :cat-dance: here',
              emojis: {'cat-dance': 'https://example.org/cat.gif'},
            ),
          ),
        ),
      ),
    );

    final emojiImage = tester.widget<CustomEmojiImage>(
      find.byType(CustomEmojiImage),
    );
    expect(emojiImage.emoji.shortcode, 'cat-dance');
    expect(emojiImage.emoji.image, 'https://example.org/cat.gif');
  });
}

Bip340EventSigner _signer(int n) {
  final privateKey = n.toRadixString(16).padLeft(64, '0');
  return Bip340EventSigner(privateKey, Keychain.getPublicKey(privateKey));
}
