import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';

import '../../repositories/nostr_functions_repository.dart';
import '../../utils/utils.dart';

List<String> featureRelays([Iterable<String> hints = const []]) => {
      ...hints,
      ...currentUserRelayList.urls,
      ...nc.activeRelays(),
      ...mandatoryRelays,
    }.toList();

List<String> featureWriteRelays([Iterable<String> hints = const []]) => {
      ...hints,
      ...currentUserRelayList.writes,
      ...mandatoryRelays,
    }.toList();

bool isNewerEvent(Event event, Event? previous) =>
    previous == null ||
    event.createdAt > previous.createdAt ||
    (event.createdAt == previous.createdAt &&
        event.id.compareTo(previous.id) < 0);

bool isSignedEvent(Event event) {
  try {
    final expectedId = Event.partial(
      pubkey: event.pubkey,
      createdAt: event.createdAt,
      kind: event.kind,
      tags: event.tags,
      content: event.content,
    ).id;
    return event.id == expectedId &&
        Keychain.verify(event.pubkey, event.id, event.sig);
  } catch (_) {
    return false;
  }
}

String? eventTag(Event event, String name) {
  for (final tag in event.tags) {
    if (tag.length >= 2 && tag.first == name) {
      return tag[1];
    }
  }
  return null;
}

Uri? webUri(String? value) {
  final uri = value == null ? null : Uri.tryParse(value);
  return uri != null &&
          (uri.scheme == 'http' || uri.scheme == 'https') &&
          uri.host.isNotEmpty
      ? uri
      : null;
}

Future<({Event? event, bool answered})> loadLatestEvent({
  required int kind,
  required String pubkey,
  String? identifier,
  List<String>? relays,
}) async {
  Event? newest;
  var answered = false;
  await NostrFunctionsRepository.queryEvents(
    [
      Filter(
        kinds: [kind],
        authors: [pubkey],
        d: identifier == null ? null : [identifier],
      ),
    ],
    relays ?? featureRelays(),
    source: EventsSource.relays,
    connectTimeout: const Duration(seconds: 3),
    eventCallBack: (event, _) {
      if (event.kind == kind &&
          event.pubkey == pubkey &&
          (identifier == null || event.dTag == identifier) &&
          isNewerEvent(event, newest) &&
          isSignedEvent(event)) {
        newest = event;
      }
    },
    eoseCallBack: (requestId, ok, relay, remaining) => answered |= ok.status,
  );
  return (event: newest, answered: answered);
}

int nextEventTimestamp(Event? previous) {
  final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  return previous != null && previous.createdAt >= now
      ? previous.createdAt + 1
      : now;
}

Future<Event?> signMetadataUpdate({
  required String content,
  required EventSigner? signer,
}) async {
  if (signer == null) {
    return null;
  }
  final result = await loadLatestEvent(
    kind: EventKind.METADATA,
    pubkey: signer.getPublicKey(),
  );
  if (result.event == null && !result.answered) {
    return null;
  }
  return Event.genEvent(
    kind: EventKind.METADATA,
    content: content,
    signer: signer,
    tags: result.event?.tags ?? const [],
    createdAt: nextEventTimestamp(result.event),
  );
}
