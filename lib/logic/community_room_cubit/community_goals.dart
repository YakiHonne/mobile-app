import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:nostr_core_enhanced/models/models.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';

import '../../common/nostr_features/event_queries.dart';
import '../../common/nostr_features/zap_goals.dart';

typedef CommunityGoalSource = Stream<ZapGoalProgress?> Function(
  ZapGoal goal,
  Metadata owner,
);

typedef CommunityGoalProgress = ({bool isLoading, ZapGoalProgress? progress});

class CommunityGoals {
  CommunityGoals({
    required this.groupId,
    this.source = ZapGoals.progress,
  });

  static const int _maxRelays = 8;

  final GroupId groupId;
  final CommunityGoalSource source;

  final Map<String, ZapGoal?> _goals = {};
  final Map<String, ValueNotifier<CommunityGoalProgress>> _progress = {};
  final List<StreamSubscription<ZapGoalProgress?>> _subscriptions = [];

  static List<String> publicRelays(
    Iterable<String> relays, {
    required Set<String> except,
  }) =>
      relays
          .where((relay) => Uri.tryParse(relay)?.scheme == 'wss')
          .map(GroupId.normalizeRelay)
          .where((relay) => !except.contains(relay))
          .toSet()
          .take(_maxRelays)
          .toList();

  static List<String> relaysForNewGoal(Set<String> communityRelays) =>
      publicRelays(
        featureWriteRelays().reversed,
        except: communityRelays,
      );

  ZapGoal? goalOf(Event event) => _goals.putIfAbsent(event.id, () {
        final goal = ZapGoal.parse(event);
        return goal == null
            ? null
            : ZapGoal(
                goal.event,
                goal.millisats,
                publicRelays(goal.relays, except: {groupId.relay}),
                goal.closedAt,
              );
      });

  ValueListenable<CommunityGoalProgress> watch(ZapGoal goal, Metadata owner) =>
      _progress.putIfAbsent(
        '${goal.event.id} ${owner.lud16} ${owner.lud06}',
        () {
          final hasAddress = ZapGoals.hasLightningAddress(owner);
          final value = ValueNotifier<CommunityGoalProgress>(
            (isLoading: hasAddress, progress: null),
          );
          if (hasAddress) {
            _subscriptions.add(
              source(goal, owner).listen(
                (progress) =>
                    value.value = (isLoading: false, progress: progress),
              ),
            );
          }
          return value;
        },
      );

  void dispose() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
  }
}
