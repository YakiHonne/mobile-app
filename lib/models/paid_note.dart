import 'package:nostr_core_enhanced/nostr/nostr.dart';

import 'flash_news_model.dart';

typedef PaidClaim = ({String id, String pubkey});

bool hasPaidLabel(List<List<String>> tags) => tags.any(
      (tag) =>
          tag.length >= 2 &&
          tag[0] == FN_SEARCH_KEY &&
          tag[1] == FN_SEARCH_VALUE,
    );

PaidClaim? paidClaimOf(Event event) =>
    hasPaidLabel(event.tags) ? (id: event.id, pubkey: event.pubkey) : null;
