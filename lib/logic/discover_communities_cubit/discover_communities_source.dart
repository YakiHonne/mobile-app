import 'dart:math' as math;

import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/services/group_relay_service.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../repositories/nostr_functions_repository.dart';
import '../../utils/utils.dart';

class DiscoverCommunitiesSource {
  const DiscoverCommunitiesSource();

  static const int _authorsPerRequest = 250;
  static const int _maxFollows = 2000;

  Stream<void> get accountChanges => nostrRepository.currentSignerStream;

  String? get pubkey => currentSigner?.getPublicKey();

  List<String> get cachedFollows => contactListCubit.contacts;

  Future<List<String>> follows() async {
    final owner = pubkey;
    if (owner == null) {
      return const [];
    }
    final cached = cachedFollows;
    final contacts = cached.isNotEmpty
        ? cached
        : (await contactListCubit.loadContactList(owner))?.contacts ??
            const <String>[];
    return contacts.toSet().take(_maxFollows).toList();
  }

  Future<Set<String>> ownRelays() => communitiesRepository.communityRelays();

  Future<List<Event>> listsOf(List<String> authors) async {
    final results = await Future.wait([
      for (var i = 0; i < authors.length; i += _authorsPerRequest)
        _lists(
          authors.sublist(
            i,
            math.min(i + _authorsPerRequest, authors.length),
          ),
        ),
    ]);
    return results.expand((e) => e).toList();
  }

  Future<List<Event>> _lists(List<String> authors) async {
    try {
      return await NostrFunctionsRepository.getEventsAsync(
        kinds: const [EventKind.GROUPS_LIST],
        pubkeys: authors,
        limit: authors.length,
        timeout: 2,
      );
    } catch (e) {
      lg.e('loading communities of follows failed: $e');
      return const [];
    }
  }

  Future<GroupQueryResult> query(String relay, List<Filter> filters) async {
    final result = await communitiesRepository.relays.queryRelay(
      relay,
      filters,
    );
    communitiesRepository.known.addAll(result.events, relay);
    return result;
  }
}
