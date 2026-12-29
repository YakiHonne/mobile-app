import 'dart:math';

import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/enums.dart';
import 'package:nostr_core_enhanced/utils/static_properties.dart';

import '../../common/nostr_features/event_queries.dart';
import '../../globals.dart';
import '../../repositories/nostr_functions_repository.dart';

typedef NSpamFollowersLookup = Future<Map<String, int>?> Function(
  List<String> authors,
  List<String> follows,
);

typedef NSpamRelayAnswer = ({Map<String, int> followers, bool isComplete});

typedef NSpamRelayLookup = Future<NSpamRelayAnswer?> Function(
  List<String> authors,
  List<String> follows,
);

class NSpamTrust {
  NSpamTrust._();

  static const int minFollowers = 2;
  static const int _followsPerFilter = 500;

  static final RegExp _pubkey = RegExp(r'^[0-9a-f]{64}$');

  static bool isPubkey(String value) => _pubkey.hasMatch(value);

  static Future<Map<String, int>?> savedFollowers(
    List<String> authors,
    List<String> follows,
  ) async {
    final counts = await nc.db.getWotAvailabilityBatch(
      originPubkeyList: follows,
      peerPubkeys: authors,
    );
    return {
      for (final author in authors) author: counts[author]?['following'] ?? 0,
    };
  }

  static Future<NSpamRelayAnswer?> relayFollowers(
    List<String> authors,
    List<String> follows,
  ) async {
    final followsSet = follows.toSet();
    final followers = {for (final author in authors) author: <String>{}};
    var isAnswered = false;
    final relays = currentUserRelayList.urls.toSet().toList();
    final answers = <int, Set<String>>{};

    void addList(Event event) {
      if (event.kind != EventKind.CONTACT_LIST ||
          !followsSet.contains(event.pubkey)) {
        return;
      }
      final undecided = {
        for (final tag in event.tags)
          if (tag.length > 1 && tag.first == 'p') tag[1],
      }.where((author) {
        final found = followers[author];
        return found != null &&
            found.length < minFollowers &&
            !found.contains(event.pubkey);
      }).toList();
      if (undecided.isNotEmpty && isSignedEvent(event)) {
        for (final author in undecided) {
          followers[author]!.add(event.pubkey);
        }
      }
    }

    final starts = [
      for (var i = 0; i < follows.length; i += _followsPerFilter) i,
    ];
    await Future.wait(
      starts.map((start) {
        return NostrFunctionsRepository.queryEvents(
          [
            Filter(
              kinds: [EventKind.CONTACT_LIST],
              authors: follows.sublist(
                start,
                min(start + _followsPerFilter, follows.length),
              ),
              p: authors,
            ),
          ],
          relays,
          source: EventsSource.relays,
          timeOut: 3,
          connectTimeout: const Duration(seconds: 2),
          closeRelaysOnFinish: false,
          eoseCallBack: (_, ok, relay, __) {
            if (ok.status) {
              isAnswered = true;
              (answers[start] ??= <String>{}).add(relay);
            }
          },
          eventCallBack: (event, _) => addList(event),
        );
      }),
    );

    if (!isAnswered && followers.values.every((found) => found.isEmpty)) {
      return null;
    }
    return (
      followers: {
        for (final entry in followers.entries) entry.key: entry.value.length,
      },
      isComplete: starts.every(
        (start) => (answers[start]?.length ?? 0) >= relays.length,
      ),
    );
  }
}
