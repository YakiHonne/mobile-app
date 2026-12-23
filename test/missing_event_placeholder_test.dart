import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_core_enhanced/core/nostr_core_repository.dart';
import 'package:nostr_core_enhanced/db/nostr_cache_manager.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';
import 'package:yakihonne/logic/single_event_cubit/single_event_cubit.dart';
import 'package:yakihonne/repositories/missing_event_finder.dart';
import 'package:yakihonne/utils/utils.dart';
import 'package:yakihonne/views/widgets/data_providers.dart';

class _EmptyDb extends NostrDB {
  final saved = <Event>[];

  @override
  Future<Event?> loadEventById(String id, bool r) async => null;

  @override
  Future<void> saveEvents(List<Event> events) async => saved.addAll(events);
}

void main() {
  testWidgets('a note found late replaces the not found placeholder',
      (tester) async {
    final id = '1' * 64;
    final db = _EmptyDb();
    final answer = Completer<RelayAnswer>();
    final asked = <List<String>>[];

    nc = NostrCore(db: db, loadRemoteCache: false);
    singleEventCubit = SingleEventCubit(
      finder: MissingEventFinder(
        loadSaved: (_) async => null,
        ask: (_, relays) {
          asked.add(relays);
          return answer.future;
        },
        authorWriteRelays: (_) async => const [],
        searchRelays: () => const [],
        userRelays: () => const [],
        excludedRelays: () async => const [],
      ),
    );

    Widget provider() => SingleEventProvider(
          id: id,
          isReplaceable: false,
          relays: const ['wss://hint.one'],
          child: (event) => Text(event == null ? 'missing' : event.content),
        );

    await tester.pumpWidget(
      BlocProvider.value(
        value: singleEventCubit,
        child: MaterialApp(
          home: Column(children: [provider(), provider()]),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('missing'), findsNWidgets(2));
    expect(asked, [
      ['wss://hint.one'],
    ]);

    answer.complete(
      (
        isReached: true,
        event: Event(
          id: id,
          pubkey: 'a' * 64,
          createdAt: 1,
          kind: 1,
          tags: const [],
          content: 'found',
          sig: '',
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();

    expect(find.text('found'), findsNWidgets(2));
    expect(db.saved.single.id, id);

    await tester.pumpWidget(const SizedBox());
    await singleEventCubit.close();
    await nc.dispose();
    await tester.pump(const Duration(seconds: 5));
  });
}
