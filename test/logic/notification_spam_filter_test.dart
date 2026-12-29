import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/db/nostr_cache_manager.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/nostr_core.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/logic/contact_list_cubit/contact_list_cubit.dart';
import 'package:yakihonne/logic/notifications_cubit/notifications_cubit.dart';
import 'package:yakihonne/logic/spam_filter/nspam_feature_extractor.dart';
import 'package:yakihonne/logic/spam_filter/nspam_model_worker.dart';
import 'package:yakihonne/logic/spam_filter/nspam_safety_service.dart';
import 'package:yakihonne/logic/spam_filter/nspam_trust.dart';
import 'package:yakihonne/models/detailed_note_model.dart';
import 'package:yakihonne/models/wot_configuration.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
import 'package:yakihonne/utils/utils.dart';

class _Db implements NostrDB {
  final lists = <String, List<String>>{};
  final saved = <Event>[];

  @override
  Future<ContactList?> loadContactList(String pubkey) async {
    final contacts = lists[pubkey];
    return contacts == null
        ? null
        : ContactList(
            pubkey: pubkey,
            contacts: contacts,
          );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #loadEvents) {
      final filter = invocation.namedArguments[#f] as Filter;
      return Future.value(
        saved.where((e) => filter.authors!.contains(e.pubkey)).toList(),
      );
    }
    return super.noSuchMethod(invocation);
  }
}

class _Core implements NostrCore {
  final saved = _Db();

  @override
  late NostrDB db = saved;

  int networkLoads = 0;
  List<String>? networkList;
  final queries = <Filter>[];
  List<Event> relayEvents = [];
  var isRelayAnswering = true;
  List<String> slowRelays = const [];

  @override
  List<String> missingRelays(List<String> relays) => const [];

  @override
  Future<String> doQuery(
    List<Filter> filters,
    List<String> relays, {
    int timeOut = 5,
    bool includeExpired = true,
    EventsSource source = EventsSource.cacheFirst,
    void Function()? onFinished,
    void Function(Event, String)? eventCallBack,
    void Function(String, OKEvent, String, List<String>)? eoseCallBack,
    int? startingTimeout,
    Duration? connectTimeout,
  }) async {
    queries.addAll(filters);
    for (final event in relayEvents) {
      eventCallBack?.call(event, 'r');
    }
    if (isRelayAnswering) {
      for (final relay in relays.where((r) => !slowRelays.contains(r))) {
        eoseCallBack?.call('q', OKEvent('q', true, ''), relay, const []);
      }
    }
    return 'q';
  }

  @override
  Future<ContactList?> loadContactList(
    String pubkey, {
    bool forceRefresh = false,
    int idleTimeout = 0,
  }) async {
    networkLoads++;
    final contacts = networkList;
    return contacts == null
        ? null
        : ContactList(pubkey: pubkey, contacts: contacts);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NostrRepository implements NostrDataRepository {
  @override
  WotConfiguration getWotConfiguration(String pubkey) => WotConfiguration(
        pubkey: pubkey,
        threshold: 5,
        notifications: false,
        privateMessages: false,
        postActions: false,
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const spamText = 'XMAS ETH GIVEAWAY! Collect your ETH prize';
  final stranger = 'b' * 64;
  final friend = 'c' * 64;
  final friend2 = 'd' * 64;
  final other = 'e' * 64;
  final filter = NSpamSafetyService.instance;
  late _Core core;
  late String me;
  var nextId = 0;
  var scored = <Map<String, List<NSpamNoteInput>>>[];
  var savedAsked = <List<String>>[];
  var relayAsked = <List<String>>[];
  var savedCounts = <String, int>{};
  Map<String, int>? relayCounts = {};
  var isComplete = true;

  void login() {
    final keys = Keychain.generate();
    currentSigner = Bip340EventSigner(keys.private, keys.public);
    me = keys.public;
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    localDatabaseRepository = LocalDatabaseRepository();
    nc = core = _Core();
    nostrRepository = _NostrRepository();
    contactListCubit = ContactListCubit();
    login();
    core.saved.lists[me] = [friend, friend2];
    scored = [];
    savedAsked = [];
    relayAsked = [];
    savedCounts = {};
    relayCounts = {};
    isComplete = true;
    filter
      ..scoreAuthors = (histories) async {
        scored.add(histories);
        return {
          for (final entry in histories.entries)
            entry.key: entry.value.any((n) => n.content.contains('GIVEAWAY'))
                ? 0.95
                : 0.1,
        };
      }
      ..savedFollowers = (authors, _) async {
        savedAsked.add(authors);
        return {for (final a in authors) a: savedCounts[a] ?? 0};
      }
      ..relayFollowers = (authors, _) async {
        relayAsked.add(authors);
        final counts = relayCounts;
        return counts == null
            ? null
            : (followers: counts, isComplete: isComplete);
      };
  });

  tearDown(() => filter.onEnabledChanged = null);

  Event note(
    String content, {
    String? from,
    int kind = EventKind.TEXT_NOTE,
    int at = 1000,
  }) =>
      Event.partial(
        pubkey: from ?? stranger,
        kind: kind,
        content: content,
        createdAt: at,
        tags: [
          ['p', me],
        ],
      )..id = (++nextId).toRadixString(16).padLeft(64, '0');

  Future<bool> isSpam(Event event) async =>
      (await filter.findSpamEvents([event])).contains(event.id);

  group('the rule', () {
    test('a new account with one spam note is filtered, also as a comment',
        () async {
      expect(await isSpam(note(spamText)), isTrue);
      expect(
        await isSpam(note(spamText, from: other, kind: EventKind.COMMENT)),
        isTrue,
      );
    });

    test('a normal note from a stranger shows', () async {
      expect(await isSpam(note('Nice photo')), isFalse);
      expect(relayAsked, isEmpty);
    });

    test('the filter off shows everything', () async {
      await filter.setEnabled(false);
      expect(await isSpam(note(spamText)), isFalse);
      expect(scored, isEmpty);
      await filter.setEnabled(true);
      expect(await isSpam(note(spamText)), isTrue);
    });

    test('a followed sender always shows and is not scored', () async {
      expect(await isSpam(note(spamText, from: friend)), isFalse);
      expect(scored.expand((s) => s.keys), isNot(contains(friend)));
    });

    test('my own note shows', () async {
      expect(await isSpam(note(spamText, from: me)), isFalse);
    });

    test('"not spam" shows and can be undone', () async {
      final event = note(spamText);
      expect(await isSpam(event), isTrue);
      await filter.markAuthorNotSpam(stranger);
      expect(await isSpam(event), isFalse);
      await filter.markAuthorSpam(stranger);
      expect(await isSpam(event), isTrue);
    });

    test('two follows who follow the sender make it known', () async {
      savedCounts = {stranger: 2};
      expect(await isSpam(note(spamText)), isFalse);
      expect(relayAsked, isEmpty);
    });

    test('one follow is not enough', () async {
      savedCounts = {stranger: 1};
      relayCounts = {stranger: 1};
      expect(await isSpam(note(spamText)), isTrue);
    });

    test('the relays are asked when the phone does not know', () async {
      relayCounts = {stranger: 2};
      expect(await isSpam(note(spamText)), isFalse);
      expect(relayAsked, [
        [stranger],
      ]);
    });

    test('no relay answer shows the note and asks again next time', () async {
      relayCounts = null;
      final event = note(spamText);
      expect(await isSpam(event), isFalse);
      relayCounts = {};
      expect(await isSpam(event), isTrue);
    });

    test('the trust answer is remembered', () async {
      await isSpam(note(spamText));
      await isSpam(note(spamText));
      expect(relayAsked, hasLength(1));
    });

    test('a model error shows the note', () async {
      filter.scoreAuthors = (_) async => throw StateError('no model');
      expect(await isSpam(note(spamText)), isFalse);
    });

    test('a sender id that is not a key never reaches the database', () async {
      expect(await isSpam(note(spamText, from: "x' OR '1'='1")), isTrue);
      expect(savedAsked, isEmpty);
      expect(relayAsked, isEmpty);
    });

    test('reactions, reposts, zaps and messages are left out', () async {
      for (final kind in [
        EventKind.REACTION,
        EventKind.REPOST,
        EventKind.ZAP,
        EventKind.CASHU_NUTZAP,
        EventKind.DIRECT_MESSAGE,
        EventKind.LONG_FORM,
      ]) {
        expect(await isSpam(note(spamText, kind: kind)), isFalse);
      }
      expect(scored, isEmpty);
    });

    test('a later spam note is scored even right after a normal one', () async {
      expect(await isSpam(note('Hello')), isFalse);
      expect(await isSpam(note(spamText)), isTrue);
    });

    test('at most ten notes per author are scored, newest first', () async {
      core.saved.saved.addAll([
        for (var i = 0; i < 30; i++) note('old $i', at: i),
      ]);
      await isSpam(note(spamText, at: 5000));
      expect(scored.single[stranger], hasLength(10));
      expect(scored.single[stranger]!.first.content, spamText);
    });

    test('a second account has its own follows, switch and list', () async {
      final event = note(spamText);
      await filter.markAuthorNotSpam(stranger);
      await filter.setEnabled(false);
      login();
      core.saved.lists[me] = const [];
      expect(filter.isEnabled, isTrue);
      expect(await isSpam(event), isTrue);
      expect(await isSpam(note(spamText, from: friend)), isTrue);
    });

    test('switching account during the check filters nothing', () async {
      final answer = Completer<NSpamRelayAnswer>();
      filter.relayFollowers = (_, __) => answer.future;
      final event = note(spamText);
      final result = filter.findSpamEvents([event]);
      await pumpEventQueue();
      login();
      answer.complete((followers: const <String, int>{}, isComplete: true));
      expect(await result, isEmpty);
    });

    test('an unknown follow list filters nothing until it arrives', () async {
      core.saved.lists.clear();
      final event = note(spamText);
      expect(await isSpam(event), isFalse);
      expect(await isSpam(note(spamText, from: friend)), isFalse);
      expect(core.networkLoads, 1);
      core.saved.lists[me] = [friend, friend2];
      expect(await isSpam(event), isTrue);
      expect(await isSpam(note(spamText, from: friend)), isFalse);
    });

    test('checks that start together share the first follow list', () async {
      core.saved.lists.clear();
      core.networkList = [friend, friend2];
      final results = await Future.wait([
        isSpam(note(spamText)),
        isSpam(note(spamText, from: other)),
        isSpam(note(spamText, from: friend)),
      ]);
      expect(results, [true, true, false]);
      expect(core.networkLoads, 1);
    });

    test('slow scoring shows the note, then filters it without asking twice',
        () async {
      final answer = Completer<Map<String, double>>();
      var requests = 0;
      filter.scoreAuthors = (_) {
        requests++;
        return answer.future;
      };
      final event = note(spamText);
      var notified = 0;
      void count() => notified++;
      filter.addListener(count);
      addTearDown(() => filter.removeListener(count));
      expect(await isSpam(event), isFalse);
      final second = isSpam(event);
      await pumpEventQueue();
      expect(requests, 1);
      answer.complete({'note:${event.id}': 0.95});
      expect(await second, isTrue);
      expect(notified, 1);
    });

    test('many notes are scored in small requests', () async {
      await filter.findSpamEvents([
        for (var i = 0; i < 100; i++)
          note('Hello', from: '$i'.padLeft(64, 'a')),
      ]);
      expect(scored.map((s) => s.length), [40, 40, 40, 40, 40]);
    });

    test('spam that was confirmed stays filtered while offline', () async {
      final event = note(spamText);
      isComplete = false;
      expect(await isSpam(event), isTrue);
      relayCounts = null;
      expect(await isSpam(event), isTrue);
    });

    test('harmless newer notes do not hide the spam one', () async {
      final spam = note(spamText);
      final events = [
        spam,
        for (var i = 0; i < 12; i++) note('Good morning $i', at: 9000 + i),
      ];
      expect(await filter.findSpamEvents(events), {spam.id});
    });

    test('confirmed spam stays hidden while a new suspect is checked',
        () async {
      final known = note(spamText);
      expect(await isSpam(known), isTrue);
      final fresh = note(spamText, from: other);
      Set<String>? hidden;
      await filter.findSpamEvents(
        [known, fresh],
        onChecking: (ids) => hidden = ids,
      );
      expect(hidden, {known.id, fresh.id});
    });

    test('a wave of new senders is one relay question', () async {
      await Future.wait([
        for (var i = 0; i < 40; i++)
          isSpam(note(spamText, from: '$i'.padLeft(64, 'a'))),
      ]);
      expect(relayAsked, hasLength(1));
      expect(relayAsked.single, hasLength(40));
    });

    test('follows changing during a check drop its old answer', () async {
      final answer = Completer<NSpamRelayAnswer>();
      filter.relayFollowers = (_, __) => answer.future;
      final event = note(spamText);
      final result = filter.findSpamEvents([event]);
      await Future<void>.delayed(const Duration(milliseconds: 600));
      filter.onFollowsChanged();
      answer.complete((followers: {stranger: 5}, isComplete: true));
      await result;
      filter.relayFollowers =
          (_, __) async => (followers: const <String, int>{}, isComplete: true);
      expect(await isSpam(event), isTrue);
    });

    test('replies follow the same rule', () async {
      final replies = [
        note(spamText),
        note(spamText, from: friend),
        note(spamText, from: other),
        note('Hello', from: 'f' * 64),
      ].map(DetailedNoteModel.fromEvent).toList();
      relayCounts = {other: 3};
      List<DetailedNoteModel>? early;
      final parts = await filter.partitionReplies(
        replies,
        onChecking: (visible) => early = visible,
      );
      expect(early!.map((r) => r.pubkey), [friend, 'f' * 64]);
      expect(parts.potentialSpamReplies.map((r) => r.pubkey), [stranger]);
      expect(parts.visibleReplies, hasLength(3));
    });
  });

  group('asking the relays who follows a sender', () {
    late Keychain first;
    late Keychain second;

    setUp(() {
      first = Keychain.generate();
      second = Keychain.generate();
      currentUserRelayList = UserRelayList(
        pubkey: me,
        relays: {
          'wss://r.example': ReadWriteMarker.readWrite,
          'wss://slow.example': ReadWriteMarker.readWrite,
        },
        createdAt: 1,
        refreshedTimestamp: 1,
      );
    });

    Future<Event> list(Keychain keys, List<String> follows) async =>
        (await Event.genEvent(
          kind: EventKind.CONTACT_LIST,
          tags: [
            for (final pubkey in follows) ['p', pubkey],
          ],
          content: '',
          signer: Bip340EventSigner(keys.private, keys.public),
        ))!;

    Future<NSpamRelayAnswer?> ask() =>
        NSpamTrust.relayFollowers([stranger], [first.public, second.public]);

    test('counts signed lists of follows, each person once', () async {
      core.relayEvents = [
        await list(first, [stranger, stranger]),
        await list(first, [stranger]),
        await list(second, [stranger]),
      ];
      final answer = await ask();
      expect(answer!.followers, {stranger: 2});
      expect(answer.isComplete, isTrue);
    });

    test('ignores forged lists and people I do not follow', () async {
      final forged = await list(first, [stranger])
        ..sig = '0' * 128;
      core.relayEvents = [
        forged,
        await list(second, [stranger]),
        await list(Keychain.generate(), [stranger]),
      ];
      expect((await ask())!.followers, {stranger: 1});
    });

    test('tells apart no answer and a partial answer', () async {
      core.slowRelays = ['wss://slow.example'];
      expect((await ask())!.isComplete, isFalse);
      core.isRelayAnswering = false;
      expect(await ask(), isNull);
    });

    test('splits a long follow list', () async {
      await NSpamTrust.relayFollowers(
        [stranger],
        [for (var i = 0; i < 1200; i++) '$i'.padLeft(64, '0')],
      );
      expect(core.queries.map((q) => q.authors!.length), [500, 500, 200]);
    });
  });

  group('the notifications', () {
    late NotificationsCubit cubit;

    setUp(() {
      cubit = NotificationsCubit()..loadNotifications();
      filter.addListener(cubit.refreshFiltered);
    });

    tearDown(() async {
      filter.removeListener(cubit.refreshFiltered);
      await cubit.close();
    });

    Future<void> receive(Event event) async {
      await cubit.addCommunityEvent(event, me);
      await Future<void>.delayed(const Duration(milliseconds: 320));
    }

    List<String> shown() =>
        cubit.state.shownEvents.map((e) => e.content).toList();

    test('spam is set aside and does not light the dot', () async {
      final event = note(spamText);
      await receive(event);
      expect(cubit.state.filteredIds, {event.id});
      expect(shown(), isEmpty);
      expect(cubit.state.isRead, isTrue);
      expect(cubit.newEventsNumber(), 0);

      await receive(note('Hello', from: other));
      expect(shown(), ['Hello']);
      expect(cubit.state.isRead, isFalse);
      expect(cubit.newEventsNumber(), 1);
    });

    test('"not spam" brings it back without lighting the dot', () async {
      await receive(note(spamText));
      await filter.markAuthorNotSpam(stranger);
      await Future<void>.delayed(const Duration(milliseconds: 650));
      expect(shown(), [spamText]);
      expect(cubit.state.isRead, isTrue);
      await filter.markAuthorSpam(stranger);
      await Future<void>.delayed(const Duration(milliseconds: 650));
      expect(shown(), isEmpty);
    });

    test('the switch moves spam in and out at once', () async {
      await receive(note(spamText));
      await filter.setEnabled(false);
      await Future<void>.delayed(const Duration(milliseconds: 650));
      expect(shown(), [spamText]);
      await filter.setEnabled(true);
      await Future<void>.delayed(const Duration(milliseconds: 650));
      expect(shown(), isEmpty);
    });

    test('following the sender brings the note back', () async {
      await receive(note(spamText));
      core.saved.lists[me] = [friend, stranger];
      filter.onFollowsChanged();
      await Future<void>.delayed(const Duration(milliseconds: 650));
      expect(shown(), [spamText]);
    });

    test('a suspect shows nowhere until its check ends', () async {
      final answer = Completer<NSpamRelayAnswer>();
      filter.relayFollowers = (_, __) => answer.future;
      cubit.communityEvents = (_) => [
            note(spamText),
            note('Hello', from: other),
          ];
      unawaited(cubit.loadHistory(restoreSnapshot: true));
      await Future<void>.delayed(const Duration(milliseconds: 320));
      expect(cubit.state.events.map((e) => e.content), ['Hello']);
      await Future<void>.delayed(const Duration(milliseconds: 600));
      answer.complete((followers: const <String, int>{}, isComplete: true));
      await Future<void>.delayed(const Duration(milliseconds: 650));
      expect(shown(), ['Hello']);
      expect(cubit.state.filteredIds, hasLength(1));
    });

    test('a flood of spam does not push real notifications out', () async {
      cubit.communityEvents = (_) => [
            note('Hello', from: other),
            for (var i = 0; i < 700; i++) note(spamText, at: 2000 + i),
          ];
      await cubit.loadHistory(restoreSnapshot: true);
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      expect(shown(), ['Hello']);
      expect(cubit.state.filteredIds, hasLength(200));
    });

    test('spam found late no longer lights the dot', () async {
      relayCounts = null;
      await receive(note(spamText));
      expect(shown(), [spamText]);
      expect(cubit.state.isRead, isFalse);
      relayCounts = {};
      await cubit.refreshFiltered();
      expect(shown(), isEmpty);
      expect(cubit.state.isRead, isTrue);
      expect(cubit.newEventsNumber(), 0);
    });

    test('logging out clears the filtered list', () async {
      await receive(note(spamText));
      await cubit.clear();
      expect(cubit.state.filteredIds, isEmpty);
    });
  });

  testWidgets('the real model catches the giveaway and survives a broken note',
      (tester) async {
    await tester.runAsync(() async {
      NSpamNoteInput input(String content) =>
          NSpamNoteInput(content: content, tags: const [], createdAt: 1000);
      final watch = Stopwatch()..start();
      final scores = await NSpamModelWorker.instance.scoreAuthors({
        'giveaway': [
          input(
            '🎄💸 XMAS ETH GIVEAWAY! 💸🎄\n'
            '🎮 Wallet played — collect your ETH prize! 🏆\n'
            '👉 https://xmas.example/?ref=4c1vmf\n'
            '❄️ Holiday pool. Hurry! 🎅',
          ),
        ],
        'broken': [input('bad \ud800 text \udfff')],
        'empty': [input('')],
        for (var i = 0; i < 100; i++)
          'person$i': [input('Good morning, the garden looks great today $i')],
      });
      watch.stop();
      expect(scores['giveaway'], greaterThanOrEqualTo(0.7));
      expect(scores['person1'], lessThan(0.7));
      expect(watch.elapsed, lessThan(const Duration(seconds: 20)));
      printOnFailure('$scores ${watch.elapsed}');
    });
  });
}
