import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:yakihonne/common/nostr_features/zap_split_amounts.dart';
import 'package:yakihonne/models/article_model.dart';
import 'package:yakihonne/models/curation_model.dart';
import 'package:yakihonne/models/video_model.dart';

List<int> _split(num sats, List<int> shares) => zapSplitAmounts(
      sats,
      [
        for (var i = 0; i < shares.length; i++)
          ZapSplit(pubkey: '$i', percentage: shares[i]),
      ],
    );

void main() {
  test('shares get whole sats that add up to the chosen amount', () {
    expect(_split(100, [50, 50]), [50, 50]);
    expect(_split(21, [50, 50]), [11, 10]);
    expect(_split(100, [1, 1, 1]), [34, 33, 33]);
    expect(_split(100, [1, 1, 1, 1, 1, 1]), [17, 17, 17, 17, 16, 16]);
    expect(_split(1000, [95, 5]), [950, 50]);
    expect(_split(1, [50, 50]), [1, 0]);
  });

  test('negative shares get nothing and never raise the total', () {
    expect(_split(21, [100, -99]), [21, 0]);
    expect(_split(21, [-99, 100]), [0, 21]);
    expect(_split(21, [1000000, -999999, 0]), [21, 0, 0]);
    expect(_split(21, [-5, -5]), [0, 0]);
  });

  test('no valid share or amount means nothing is paid', () {
    expect(_split(21, []), isEmpty);
    expect(_split(21, [0, 0]), [0, 0]);
    for (final sats in [0, 0.5, -21, double.nan, double.infinity]) {
      expect(_split(sats, [50, 50]), [0, 0]);
    }
  });

  test('huge shares do not overflow', () {
    const max = 9223372036854775807;
    expect(_split(21, [max, max, max]), [7, 7, 7]);
    expect(_split(21, [max, -max, 1]), [21, 0, 0]);
  });

  test('random splits always pay exactly the chosen amount', () {
    final random = Random(7);
    for (var run = 0; run < 2000; run++) {
      final sats = 1 + random.nextInt(1000000);
      final shares = List.generate(
        1 + random.nextInt(8),
        (_) => random.nextInt(2001) - 1000,
      );
      final amounts = _split(sats, shares);
      expect(amounts.every((a) => a >= 0), isTrue);
      expect(
        amounts.fold(0, (a, b) => a + b),
        shares.any((s) => s > 0) ? sats : 0,
        reason: '$sats $shares',
      );
    }
  });

  test('incomplete zap tags do not break articles, videos or curations', () {
    Event event(int kind) => Event.partial(
          id: 'a' * 64,
          pubkey: 'b' * 64,
          kind: kind,
          tags: [
            ['d', 'x'],
            ['zap', 'c' * 64],
            ['zap', 'c' * 64, 'wss://relay.example', '10'],
          ],
        );

    final splits = [
      Article.fromEvent(event(EventKind.LONG_FORM)).zapsSplits,
      VideoModel.fromEvent(event(EventKind.LEGACY_VIDEO_HORIZONTAL)).zapsSplits,
      Curation.fromEvent(event(EventKind.CURATION_ARTICLES), '').zapsSplits,
    ];
    for (final split in splits) {
      expect(split, [ZapSplit(pubkey: 'c' * 64, percentage: 10)]);
    }
  });
}
