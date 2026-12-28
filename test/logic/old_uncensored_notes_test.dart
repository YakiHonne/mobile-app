import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:nostr_core_enhanced/utils/utils.dart';
import 'package:yakihonne/models/app_models/extended_model.dart';
import 'package:yakihonne/models/mute_model.dart';
import 'package:yakihonne/repositories/nostr_data_repository.dart';
import 'package:yakihonne/repositories/nostr_functions_repository.dart';
import 'package:yakihonne/utils/utils.dart';

const _user =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _author =
    'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

class _FakeNostrRepository extends Fake implements NostrDataRepository {
  @override
  MuteModel muteModel = MuteModel.empty();
}

Event _event(List<List<String>> tags, {int kind = EventKind.TEXT_NOTE}) =>
    Event.partial(
      pubkey: _author,
      kind: kind,
      content: 'text',
      tags: [
        ['e', 'parent'],
        ['p', _user],
        ...tags,
      ],
    );

bool _notifies(Event event) =>
    NostrFunctionsRepository.canNotificationBeAdded(event, {}, _user, null);

void main() {
  setUpAll(() => nostrRepository = _FakeNostrRepository());

  test('old uncensored and sealed notes do not notify', () {
    for (final label in ['UNCENSORED NOTE', 'SEALED UNCENSORED NOTE']) {
      final event = _event([
        ['l', label],
      ]);

      expect(_notifies(event), isFalse, reason: label);
      expect(ExtendedEvent.fromEv(event).isReply(), isFalse, reason: label);
    }
  });

  test('normal replies still notify', () {
    final reply = _event([
      ['l', 'smart-widget'],
      ['l'],
    ]);

    expect(_notifies(reply), isTrue);
    expect(ExtendedEvent.fromEv(reply).isReply(), isTrue);
  });

  test('paid notes still notify', () {
    final paid = _event([
      ['l', 'FLASH NEWS'],
      ['yaki_flash_news', 'value'],
    ]);

    expect(_notifies(paid), isTrue);
  });

  test('old ratings do not notify, normal reactions do', () {
    final rating = _event([
      ['yaki_flash_news', 'value'],
    ], kind: EventKind.REACTION);

    expect(_notifies(rating), isFalse);
    expect(_notifies(_event([], kind: EventKind.REACTION)), isTrue);
  });
}
