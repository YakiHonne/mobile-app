import 'dart:async';
import 'dart:convert';

import 'package:bolt11_decoder/bolt11_decoder.dart';
import 'package:crypto/crypto.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../models/article_model.dart';
import '../../repositories/nostr_functions_repository.dart';
import '../../utils/utils.dart';
import 'event_queries.dart';

const zapGoalKind = 9041;
const freeZapGoalLimit = 1000000;
const _historicalRelays = [
  'wss://relay.ditto.pub',
  'wss://yabu.me',
  'wss://relay.primal.net',
];

class ZapGoalDraft {
  const ZapGoalDraft(this.sats, this.description, this.endDate);

  final BigInt sats;
  final String description;
  final DateTime? endDate;

  int? get closedAt =>
      endDate == null ? null : endDate!.millisecondsSinceEpoch ~/ 1000;
}

class ZapGoal {
  const ZapGoal(this.event, this.millisats, this.relays, this.closedAt);

  final Event event;
  final BigInt millisats;
  final List<String> relays;
  final int? closedAt;

  bool get closed =>
      closedAt != null &&
      DateTime.now().millisecondsSinceEpoch ~/ 1000 >= closedAt!;

  String get satsText => (millisats ~/ BigInt.from(1000)).toString();

  static ZapGoal? parse(Event event) {
    final amount = BigInt.tryParse(eventTag(event, 'amount') ?? '');
    final relays = {
      for (final tag in event.tags)
        if (tag.isNotEmpty && tag.first == 'relays')
          ...tag.skip(1).where((url) {
            final uri = Uri.tryParse(url);
            return uri != null && uri.scheme == 'wss' && uri.host.isNotEmpty;
          }),
    };
    if (event.kind != zapGoalKind ||
        amount == null ||
        amount <= BigInt.zero ||
        relays.isEmpty ||
        !isSignedEvent(event)) {
      return null;
    }
    final end = int.tryParse(eventTag(event, 'closed_at') ?? '');
    return ZapGoal(event, amount, relays.toList(), end);
  }
}

class ZapGoalProgress {
  const ZapGoalProgress(this.millisats, this.zappers);

  final int millisats;
  final Map<String, int> zappers;
}

class ZapGoalTally {
  ZapGoalTally({
    required this.provider,
    required this.recipient,
    this.goalId,
    this.articleAddress,
    this.closedAt,
  });

  final String provider;
  final String recipient;
  final String? goalId;
  final String? articleAddress;
  final int? closedAt;

  final Set<String> _seen = {};
  final Set<String> _invoices = {};
  final Map<String, int> _zappers = {};
  int _received = 0;

  bool get isEmpty => _received == 0;

  ZapGoalProgress get progress =>
      ZapGoalProgress(_received, Map.unmodifiable({..._zappers}));

  bool add(Event receipt) {
    if (_seen.contains(receipt.id)) {
      return false;
    }
    final zap = ZapGoals.verifiedReceipt(
      receipt,
      provider,
      recipient,
      goalId: goalId,
      articleAddress: articleAddress,
      closedAt: closedAt,
    );
    if (zap == null) {
      return false;
    }
    _seen.add(receipt.id);
    if (!_invoices.add(zap.invoice)) {
      return false;
    }
    _received += zap.millisats;
    _zappers.update(
      zap.sender,
      (value) => value + zap.millisats,
      ifAbsent: () => zap.millisats,
    );
    return true;
  }
}

class ZapGoals {
  static bool canCreate(BigInt sats, String pubkey) {
    if (sats <= BigInt.from(freeZapGoalLimit)) {
      return true;
    }
    final status = subscriptionCubit.state.subscriptionStatus;
    return currentSigner?.getPublicKey() == pubkey &&
        (subscriptionCubit.isPaid || (status?.isTrialing ?? false));
  }

  static Future<LnurlResponse?> lightningProvider(Metadata owner) async {
    try {
      final address = Zap.getLud16LinkFromLud16(owner.lud16) ??
          (owner.lud06.isEmpty ? null : Zap.decodeLud06Link(owner.lud06));
      final uri = webUri(address);
      if (uri != null) {
        return await Zap.getLnurlResponse(uri.toString())
            .timeout(const Duration(seconds: 6));
      }
    } catch (_) {}
    return null;
  }

  static String? providerKey(LnurlResponse? provider) {
    final key = provider?.nostrPubkey?.toLowerCase();
    if (provider?.allowsNostr != true ||
        key == null ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(key)) {
      return null;
    }
    // BIP-340 x-only public keys must be on secp256k1.
    final field = BigInt.parse(
      'fffffffffffffffffffffffffffffffffffffffffffffffffffffffefffffc2f',
      radix: 16,
    );
    final x = BigInt.parse(key, radix: 16);
    final ySquared = (x.modPow(BigInt.from(3), field) + BigInt.from(7)) % field;
    final isPoint = x < field &&
        ySquared.modPow((field - BigInt.one) >> 1, field) == BigInt.one;
    return isPoint ? key : null;
  }

  static bool hasLightningAddress(Metadata owner) {
    final address = Zap.getLud16LinkFromLud16(owner.lud16);
    if (webUri(address) != null) {
      return true;
    }
    if (owner.lud06.isEmpty) {
      return false;
    }
    try {
      return webUri(Zap.decodeLud06Link(owner.lud06)) != null;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> hasCompatibleWallet(Metadata owner) async {
    if (!hasLightningAddress(owner)) {
      return false;
    }
    final provider = await lightningProvider(owner);
    return provider == null || providerKey(provider) != null;
  }

  static Future<Event?> sign(
    ZapGoalDraft draft,
    EventSigner signer,
    List<String> relays, {
    required String articleAddress,
  }) {
    return Event.genEvent(
      kind: zapGoalKind,
      signer: signer,
      content: draft.description,
      tags: [
        ...tagsOf(draft, relays),
        ['a', articleAddress],
      ],
    );
  }

  static List<List<String>> tagsOf(ZapGoalDraft draft, List<String> relays) => [
        ['amount', (draft.sats * BigInt.from(1000)).toString()],
        ['relays', ...relays],
        if (draft.closedAt != null) ['closed_at', draft.closedAt.toString()],
      ];

  static Future<bool> delete(
    String id,
    EventSigner signer,
    Iterable<String> relayHints,
  ) async {
    final deletion = await Event.genEvent(
      kind: EventKind.EVENT_DELETION,
      signer: signer,
      content: '',
      tags: [
        ['e', id],
        ['k', zapGoalKind.toString()],
      ],
    );
    return deletion != null &&
        await NostrFunctionsRepository.sendEvent(
          event: deletion,
          relays: featureWriteRelays(relayHints),
          setProgress: false,
          relyOnUnsentEvents: false,
        );
  }

  static final _lookups = <(String, String, String?), Future<ZapGoal?>>{};

  static Future<ZapGoal?> find(
    String pubkey, {
    required String id,
    String? relay,
  }) {
    final key = (pubkey, id, relay);
    return _lookups.putIfAbsent(
      key,
      () => _find(pubkey, id: id, relay: relay).whenComplete(() {
        _lookups.remove(key);
      }),
    );
  }

  static Future<ZapGoal?> _find(
    String pubkey, {
    required String id,
    String? relay,
  }) async {
    final hints = [
      if (relay != null) relay,
      ..._historicalRelays,
    ];
    try {
      final cached = await nc.db.loadEventById(id, false);
      if (cached != null && cached.id == id && cached.pubkey == pubkey) {
        final goal = ZapGoal.parse(cached);
        if (goal != null) {
          return goal;
        }
      }

      final authorRelays = await nc.db.loadUserRelayList(pubkey);
      if (authorRelays != null) {
        hints.addAll(authorRelays.writes);
      }
    } catch (error) {
      lg.w('Could not load cached zap goal data: $error');
    }

    ZapGoal? goal;
    await NostrFunctionsRepository.queryEvents(
      [
        Filter(kinds: [zapGoalKind], authors: [pubkey], ids: [id]),
      ],
      featureRelays(hints),
      source: EventsSource.relays,
      connectTimeout: const Duration(seconds: 3),
      eventCallBack: (event, _) {
        if (goal == null && event.pubkey == pubkey && event.id == id) {
          goal = ZapGoal.parse(event);
        }
      },
    );
    return goal;
  }

  static final _articleLookups = <String, Future<ZapGoal?>>{};

  static Future<ZapGoal?> forArticle(Article article) {
    return _articleLookups.putIfAbsent(
      article.id,
      () => _findArticleGoal(article).whenComplete(() {
        _articleLookups.remove(article.id);
      }),
    );
  }

  static Future<ZapGoal?> _findArticleGoal(Article article) async {
    if (article.isDraft) {
      return null;
    }
    Event? publishedVersion;
    try {
      final result = await loadLatestEvent(
        kind: EventKind.LONG_FORM,
        pubkey: article.pubkey,
        identifier: article.identifier,
        relays: featureRelays(article.relays),
      );
      publishedVersion = result.event;
    } catch (error) {
      lg.w('Could not refresh the article zap goal reference: $error');
    }
    final tag = article.goalTagForVersion(publishedVersion);
    if (tag == null) {
      return null;
    }
    final goal = await find(
      article.pubkey,
      id: tag[1],
      relay: tag.length > 2 ? tag[2] : null,
    );
    if (goal == null ||
        (goal.event.aTags.isNotEmpty &&
            !goal.event.aTags.contains(article.address))) {
      return null;
    }
    return goal;
  }

  static Stream<ZapGoalProgress?> articleProgress(
    Metadata owner,
    Article article,
  ) async* {
    ZapGoal? goal;
    try {
      goal = await forArticle(article);
    } catch (_) {}
    yield* progress(
      goal,
      owner,
      articleAddress: article.address,
      articleTotal: true,
    );
  }

  static Stream<ZapGoalProgress?> progress(
    ZapGoal? goal,
    Metadata owner, {
    String? articleAddress,
    bool articleTotal = false,
  }) {
    final client = nc;
    String? subscription;
    Timer? settleTimer;
    var cancelled = false;
    late final StreamController<ZapGoalProgress?> controller;

    Future<void> start() async {
      final provider = providerKey(await lightningProvider(owner));
      if (cancelled) {
        return;
      }
      if (provider == null ||
          (goal != null && goal.event.pubkey != owner.pubkey)) {
        controller.add(null);
        return;
      }
      final belongsToOwner = articleAddress?.startsWith(
            '${EventKind.LONG_FORM}:${owner.pubkey}:',
          ) ??
          false;
      final coordinate = belongsToOwner ? articleAddress : null;
      final filters = [
        if (goal != null && !articleTotal)
          Filter(kinds: [EventKind.ZAP], e: [goal.event.id]),
        if (coordinate != null) Filter(kinds: [EventKind.ZAP], a: [coordinate]),
      ];
      if (filters.isEmpty) {
        controller.add(null);
        return;
      }
      final relays = featureRelays([...?goal?.relays, ..._historicalRelays])
          .map((url) => Relay.clean(url) ?? url)
          .toSet()
          .toList();
      try {
        await client.connectRelays(
          client.missingRelays(relays),
          connectTimeout: const Duration(seconds: 3),
        );
      } catch (_) {}
      if (cancelled) {
        return;
      }
      var relayAnswered = false;
      final tally = ZapGoalTally(
        provider: provider,
        recipient: owner.pubkey,
        goalId: articleTotal ? null : goal?.event.id,
        articleAddress: coordinate,
        closedAt: articleTotal ? null : goal?.closedAt,
      );
      void emit() => controller.add(tally.progress);

      subscription = client.addSubscription(
        filters,
        relays,
        eoseCallBack: (requestId, ok, relay, remaining) {
          relayAnswered |= ok.status;
          if (!cancelled &&
              relayAnswered &&
              tally.isEmpty &&
              remaining.isEmpty) {
            settleTimer?.cancel();
            emit();
          }
        },
        eventCallBack: (receipt, _) {
          if (!cancelled && tally.add(receipt)) {
            settleTimer?.cancel();
            emit();
          }
        },
      );
      // Keep the subscription open through EOSE for slow and live receipts.
      settleTimer = Timer(const Duration(seconds: 5), () {
        if (relayAnswered) {
          emit();
        } else {
          controller.add(null);
        }
      });
    }

    controller = StreamController(
      onListen: () => unawaited(start()),
      onCancel: () async {
        cancelled = true;
        settleTimer?.cancel();
        if (subscription != null) {
          await client.closeRequests([subscription!]);
        }
      },
    );
    return controller.stream;
  }

  static ({String invoice, String sender, int millisats})? verifiedReceipt(
    Event receipt,
    String provider,
    String recipient, {
    String? goalId,
    String? articleAddress,
    int? closedAt,
  }) {
    if (receipt.kind != EventKind.ZAP ||
        receipt.pubkey != provider ||
        (closedAt != null && receipt.createdAt > closedAt) ||
        eventTag(receipt, 'p') != recipient ||
        !isSignedEvent(receipt)) {
      return null;
    }
    try {
      final description = eventTag(receipt, 'description')!;
      final request =
          Event.fromJson(jsonDecode(description) as Map<String, dynamic>);
      final goalMatch = goalId != null &&
          request.eTags.contains(goalId) &&
          receipt.eTags.contains(goalId);
      final articleMatch = articleAddress != null &&
          articleAddress.startsWith('${EventKind.LONG_FORM}:$recipient:') &&
          request.aTags.contains(articleAddress) &&
          receipt.aTags.contains(articleAddress);
      if (request.kind != EventKind.ZAP_REQUEST ||
          eventTag(request, 'p') != recipient ||
          (!goalMatch && !articleMatch) ||
          !isSignedEvent(request)) {
        return null;
      }
      final invoice = eventTag(receipt, 'bolt11')!.toLowerCase();
      final payment = Bolt11PaymentRequest(invoice);
      final exactAmount = payment.amount.shift(11);
      final amount = int.tryParse(exactAmount.toString());
      final requested = eventTag(request, 'amount');
      final descriptionHash =
          sha256.convert(utf8.encode(description)).toString();
      final invoiceHash = payment.tags
          .where((tag) => tag.type == 'purpose_hash')
          .firstOrNull
          ?.data;
      if (amount == null ||
          amount <= 0 ||
          (requested != null && int.tryParse(requested) != amount) ||
          invoiceHash != descriptionHash) {
        return null;
      }
      return (invoice: invoice, sender: request.pubkey, millisats: amount);
    } catch (_) {
      return null;
    }
  }
}
