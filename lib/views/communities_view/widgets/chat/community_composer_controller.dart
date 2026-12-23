import 'package:flutter/material.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';

import '../../../../common/nostr_features/custom_emojis.dart';

typedef CommunityDraft = ({
  String text,
  Map<String, String> mentions,
  List<CustomEmoji> emojis,
});

class CommunityComposerController extends TextEditingController {
  CommunityComposerController([CommunityDraft? draft])
      : _mentions = {...?draft?.mentions},
        _emojis = [...?draft?.emojis],
        super(text: draft?.text);

  static final _query = RegExp(r'(?:^|\s)@([^\s@]*)$');

  final Map<String, String> _mentions;
  final List<CustomEmoji> _emojis;
  Color? mentionColor;

  CommunityDraft get draft => (
        text: text,
        mentions: {..._mentions},
        emojis: [..._emojis],
      );

  String? get mentionQuery {
    if (!selection.isValid || !selection.isCollapsed) {
      return null;
    }
    return _query
        .firstMatch(text.substring(0, selection.baseOffset))
        ?.group(1);
  }

  RegExp? get _mentionPattern {
    if (_mentions.isEmpty) {
      return null;
    }
    final names = _mentions.keys.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    return RegExp(
      r'(?<![\p{L}\p{N}_])@('
      '${names.map(RegExp.escape).join('|')}'
      r')(?![\p{L}\p{N}_])',
      unicode: true,
    );
  }

  String get rawText {
    final pattern = _mentionPattern;
    return pattern == null
        ? text
        : text.replaceAllMapped(
            pattern,
            (match) =>
                'nostr:${Nip19.encodePubkey(_mentions[match.group(1)]!)}',
          );
  }

  List<List<String>> emojiTags([Iterable<CustomEmoji> known = const []]) =>
      CustomEmoji.usedTags(text, [...known, ..._emojis]).toList();

  void addMention({required String name, required String pubkey}) {
    final query = mentionQuery;
    if (query == null) {
      return;
    }
    final clean = name.replaceAll(RegExp(r'\s+'), ' ').trim();
    var label = clean;
    var suffix = 2;
    while (_mentions.containsKey(label) && _mentions[label] != pubkey) {
      label = '$clean ${suffix++}';
    }
    _mentions[label] = pubkey;
    final end = selection.baseOffset;
    final start = end - query.length;
    value = TextEditingValue(
      text: text.replaceRange(start, end, '$label '),
      selection: TextSelection.collapsed(offset: start + label.length + 1),
    );
  }

  void addEmoji(CustomEmoji emoji) => _emojis
    ..removeWhere((e) => e.shortcode == emoji.shortcode)
    ..add(emoji);

  void reset() {
    _mentions.clear();
    _emojis.clear();
    clear();
  }

  void restore(CommunityDraft draft) {
    _mentions.addAll(draft.mentions);
    _emojis.addAll(draft.emojis);
    final merged = text.isEmpty ? draft.text : '${draft.text}\n$text';
    value = TextEditingValue(
      text: merged,
      selection: TextSelection.collapsed(offset: merged.length),
    );
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final pattern = _mentionPattern;
    if (pattern == null) {
      return super.buildTextSpan(
        context: context,
        style: style,
        withComposing: withComposing,
      );
    }
    final spans = <InlineSpan>[];
    var offset = 0;
    for (final match in pattern.allMatches(text)) {
      spans
        ..add(TextSpan(text: text.substring(offset, match.start)))
        ..add(
          TextSpan(
            text: match.group(0),
            style: TextStyle(color: mentionColor),
          ),
        );
      offset = match.end;
    }
    spans.add(TextSpan(text: text.substring(offset)));
    return TextSpan(style: style, children: spans);
  }
}
