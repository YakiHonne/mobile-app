// ignore_for_file: depend_on_referenced_packages
import 'dart:async';
import 'dart:convert';

import 'package:bech32/bech32.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/nostr_core.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:yakihonne/common/nostr_features/zap_goals.dart';
import 'package:yakihonne/globals.dart';
import 'package:yakihonne/logic/community_room_cubit/community_goals.dart';
import 'package:yakihonne/logic/community_room_cubit/community_timeline.dart';
import 'package:yakihonne/models/community_models.dart';
import 'package:yakihonne/models/community_posts.dart';

final _alice = 'a' * 64;
final _bob = 'b' * 64;
int _lastId = 0;

Event _event(
  int kind, {
  String? pubkey,
  int at = 100,
  String content = '',
  List<List<String>> tags = const [],
}) =>
    Event(
      id: (++_lastId).toRadixString(16).padLeft(64, '0'),
      pubkey: pubkey ?? _alice,
      createdAt: at,
      kind: kind,
      content: content,
      tags: tags,
      sig: '',
    );

Event _poll({bool isMultiple = false, int? endsAt}) => _event(
      EventKind.NIP88_POLL,
      content: 'Which one?',
      tags: [
        ['option', 'x', 'First'],
        ['option', 'y', 'Second'],
        ['polltype', if (isMultiple) 'multiplechoice' else 'singlechoice'],
        if (endsAt != null) ['endsAt', '$endsAt'],
      ],
    );

Event _vote(Event poll, String pubkey, List<String> options, int at) => _event(
      EventKind.NIP88_POLL_RESPONSE,
      pubkey: pubkey,
      at: at,
      tags: CommunityTimeline.voteTags(poll, options),
    );

Bip340EventSigner _signer(int n) {
  final key = n.toRadixString(16).padLeft(64, '0');
  return Bip340EventSigner(key, Keychain.getPublicKey(key));
}

String _invoice(String description, {int filler = 0}) {
  final hash = sha256.convert(utf8.encode(description));
  final words = convertBits(hash.bytes, 8, 5, true);
  return Bech32Encoder().convert(
    Bech32('lnbc210n', [
      ...List<int>.filled(7, 0),
      23,
      words.length >> 5,
      words.length & 31,
      ...words,
      ...List<int>.filled(104, filler),
    ]),
    1024,
  );
}

class _PublicCore extends Fake implements NostrCore {
  final List<String> asked = [];
  final List<Filter> filters = [];
  final List<Event> receipts = [];

  @override
  List<String> activeRelays() => [];

  @override
  List<String> missingRelays(List<String> currentRelays) => [];

  @override
  Future<void> connectRelays(
    List<String> relays, {
    bool? fromIdleState,
    bool? waitForAuth,
    Duration? connectTimeout,
  }) async {}

  @override
  String addSubscription(
    List<Filter> filters,
    List<String> relays, {
    EventCallBack? eventCallBack,
    EOSECallBack? eoseCallBack,
    Function(bool)? onConnectionStatus,
    bool removeRemoteSignerRelay = true,
  }) {
    asked.addAll(relays);
    this.filters.addAll(filters);
    scheduleMicrotask(() {
      for (final receipt in receipts) {
        eventCallBack?.call(receipt, relays.first);
      }
    });
    return 'sub';
  }

  @override
  Future<void> closeRequests(List<String> requestsIds) async {}
}

void main() {
  group('votes', () {
    test('only the latest vote of each person counts', () {
      final poll = _poll();
      final timeline = CommunityTimeline()
        ..add(poll)
        ..add(_vote(poll, _alice, ['y'], 120))
        ..add(_vote(poll, _alice, ['x'], 110))
        ..add(_vote(poll, _bob, ['x', 'y'], 115))
        ..add(_vote(poll, 'c' * 64, ['unknown'], 115));
      expect(timeline.messages().single.votes, {
        _alice: {'y'},
        _bob: {'x'},
      });
    });

    test('a vote after the end does not replace the one before it', () {
      final poll = _poll(endsAt: 200);
      final timeline = CommunityTimeline()
        ..add(poll)
        ..add(_vote(poll, _alice, ['x'], 200))
        ..add(_vote(poll, _alice, ['y'], 201))
        ..add(_vote(poll, _bob, ['y'], 300));
      expect(timeline.messages().single.votes, {
        _alice: {'x'},
      });
    });

    test('several answers, and a deleted vote brings back the earlier one', () {
      final poll = _poll(isMultiple: true);
      final second = _vote(poll, _alice, ['x', 'y'], 120);
      final timeline = CommunityTimeline()
        ..add(_vote(poll, _alice, ['y'], 110))
        ..add(second)
        ..add(poll);
      expect(timeline.messages().single.votes[_alice], {'x', 'y'});
      timeline.delete([second.id]);
      expect(timeline.messages().single.votes[_alice], {'y'});
    });
  });

  group('events', () {
    Event meetup({int at = 100, String start = '2000'}) => _event(
          EventKind.CALENDAR_TIME_EVENT,
          at: at,
          tags: [
            ['d', 'meetup'],
            ['title', 'Meetup'],
            ['start', start],
          ],
        );

    test('the latest answer counts, also after the event was edited', () {
      final first = meetup();
      Event answer(String pubkey, CommunityRsvp value, int at) => _event(
            EventKind.CALENDAR_RSVP,
            pubkey: pubkey,
            at: at,
            tags: CommunityTimeline.answerTags(first, value),
          );
      final edited = meetup(at: 150, start: '3000');
      final timeline = CommunityTimeline()
        ..add(first)
        ..add(answer(_alice, CommunityRsvp.going, 110))
        ..add(answer(_bob, CommunityRsvp.going, 130))
        ..add(answer(_bob, CommunityRsvp.declined, 120))
        ..add(answer(_alice, CommunityRsvp.maybe, 140));
      expect(timeline.add(edited), isTrue);
      expect(timeline.add(first), isFalse);
      final message = timeline.messages().single;
      expect(message.event.id, edited.id);
      expect(message.answers, {
        _alice: CommunityRsvp.maybe,
        _bob: CommunityRsvp.going,
      });
    });

    test('timed and all-day events know when they are over', () {
      final timed = meetup();
      final start = DateTime.fromMillisecondsSinceEpoch(2000 * 1000);
      expect(
        isCommunityEventOver(timed, start.subtract(const Duration(minutes: 1))),
        isFalse,
      );
      expect(isCommunityEventOver(timed, start), isTrue);

      Event day(String? end) => _event(
            EventKind.CALENDAR_DATE_EVENT,
            tags: [
              ['start', '2026-12-24'],
              if (end != null) ['end', end],
            ],
          );
      expect(
        isCommunityEventOver(day(null), DateTime(2026, 12, 24, 23)),
        isFalse,
      );
      expect(isCommunityEventOver(day(null), DateTime(2026, 12, 25)), isTrue);
      expect(
        isCommunityEventOver(day('2026-12-27'), DateTime(2026, 12, 26, 12)),
        isFalse,
      );
    });
  });

  group('zap goals', () {
    final author = _signer(1);
    final provider = _signer(2);
    final sender = _signer(3);
    final other = _signer(4);
    final group = GroupId('g', 'wss://groups.example');
    late Event goal;

    setUp(() async {
      currentUserRelayList = UserRelayList(
        pubkey: author.getPublicKey(),
        relays: {},
        createdAt: 0,
        refreshedTimestamp: 0,
      );
      goal = (await Event.genEvent(
        signer: author,
        kind: EventKind.ZAP_GOAL,
        content: 'Server costs',
        createdAt: 1800000000,
        tags: [
          ['h', 'g'],
          ['amount', '100000'],
          ['relays', 'wss://groups.example/', 'wss://public.example'],
          ['closed_at', '1800000100'],
        ],
      ))!;
    });

    Future<Event> receipt({
      EventSigner? signedBy,
      EventSigner? zapper,
      String? goalId,
      String amount = '21000',
      int at = 1800000050,
      int filler = 0,
    }) async {
      final request = (await Event.genEvent(
        signer: zapper ?? sender,
        kind: EventKind.ZAP_REQUEST,
        content: '',
        createdAt: at,
        tags: [
          ['p', author.getPublicKey()],
          ['e', goalId ?? goal.id],
          ['amount', amount],
        ],
      ))!;
      final description = request.toJsonString();
      return (await Event.genEvent(
        signer: signedBy ?? provider,
        kind: EventKind.ZAP,
        content: '',
        createdAt: at,
        tags: [
          ['p', author.getPublicKey()],
          ['e', goalId ?? goal.id],
          ['description', description],
          ['bolt11', _invoice(description, filler: filler)],
        ],
      ))!;
    }

    test('counts only checked receipts, each invoice once', () async {
      final tally = ZapGoalTally(
        provider: provider.getPublicKey(),
        recipient: author.getPublicKey(),
        goalId: goal.id,
        closedAt: 1800000100,
      );
      final valid = await receipt();
      expect(tally.add(valid), isTrue);
      expect(tally.add(valid), isFalse);

      final sameInvoice = (await Event.genEvent(
        signer: provider,
        kind: EventKind.ZAP,
        content: '',
        createdAt: 1800000060,
        tags: valid.tags,
      ))!;
      expect(tally.add(sameInvoice), isFalse);
      expect(tally.add(await receipt(signedBy: other)), isFalse);
      expect(tally.add(await receipt(goalId: 'f' * 64)), isFalse);
      expect(tally.add(await receipt(amount: '5000')), isFalse);
      expect(tally.add(await receipt(at: 1800000101)), isFalse);

      expect(tally.add(await receipt(zapper: other)), isTrue);
      expect(tally.progress.millisats, 42000);
      expect(tally.progress.zappers, {
        sender.getPublicKey(): 21000,
        other.getPublicKey(): 21000,
      });
    });

    test('progress is read from public relays, not the community relay',
        () async {
      final core = _PublicCore()
        ..receipts.addAll([await receipt(), await receipt(signedBy: other)]);
      nc = core;
      final goals = CommunityGoals(groupId: group);
      addTearDown(goals.dispose);
      final parsed = goals.goalOf(goal)!;
      expect(parsed.relays, ['wss://public.example']);

      await http.runWithClient(
        () async {
          final value = goals.watch(
            parsed,
            Metadata.empty(pubkey: author.getPublicKey())
                .copyWith(lud16: 'author@wallet.example'),
          );
          expect(value.value.isLoading, isTrue);
          final end = DateTime.now().add(const Duration(seconds: 5));
          while (value.value.isLoading && DateTime.now().isBefore(end)) {
            await Future<void>.delayed(const Duration(milliseconds: 20));
          }
          expect(value.value.progress?.millisats, 21000);
        },
        () => MockClient(
          (_) async => http.Response(
            jsonEncode({
              'callback': 'https://wallet.example/cb',
              'allowsNostr': true,
              'nostrPubkey': provider.getPublicKey(),
              'minSendable': 1000,
              'maxSendable': 100000000,
              'tag': 'payRequest',
              'metadata': '[]',
            }),
            200,
          ),
        ),
      );
      expect(core.asked, contains('wss://public.example'));
      expect(core.asked.where((r) => r.contains('groups.example')), isEmpty);
      expect(core.filters.single.e, [goal.id]);
      expect(core.filters.single.kinds, [EventKind.ZAP]);
    });

    test('without a lightning address the progress is not verified', () {
      final goals = CommunityGoals(
        groupId: group,
        source: (_, __) => fail('not expected'),
      );
      final value = goals.watch(
        goals.goalOf(goal)!,
        Metadata.empty(pubkey: author.getPublicKey()),
      );
      expect(value.value, (isLoading: false, progress: null));
    });

    test('new goals list public relays only', () {
      final relays = CommunityGoals.publicRelays(
        [
          'wss://one.example',
          'ws://local.example',
          'wss://Groups.example/',
          'wss://one.example/',
        ],
        except: {group.relay},
      );
      expect(relays, ['wss://one.example']);
    });
  });

  test('the poll keeps its own order and ignores broken options', () {
    final poll = CommunityPoll.of(
      _event(
        EventKind.NIP88_POLL,
        content: ' Where? ',
        tags: [
          ['option', 'b', 'B'],
          ['option', 'broken'],
          ['option', 'a', 'A'],
          ['endsAt', 'soon'],
        ],
      ),
    );
    expect(poll.question, 'Where?');
    expect(poll.options.map((o) => o.label), ['B', 'A']);
    expect(poll.endsAt, isNull);
    expect(poll.isMultiple, isFalse);
  });

  test('messages with new votes are not equal', () {
    final event = _poll();
    expect(
      CommunityMessage(event: event),
      isNot(CommunityMessage(event: event, votes: {
        _alice: const {'x'},
      })),
    );
  });
}
