part of 'subscriber_community_cubit.dart';

enum SubscriberStage {
  checking,
  notForSubscribers,
  noPrices,
  notSubscribed,
  subscribed,
  joining,
  waiting,
  member,
  ended,
}

enum SubscriberConnection {
  unknown,
  loggedOut,
  notConnected,
  unavailable,
  connected,
}

enum SubscriberJoinStep { subscription, invite, community }

enum SubscriberJoinResult {
  joined,
  waiting,
  notSubscribed,
  notConnected,
  signInNeeded,
  tryAgain,
  stopped,
}

class SubscriberCommunityState extends Equatable {
  const SubscriberCommunityState({
    this.stage = SubscriberStage.checking,
    this.plans,
    this.connection = SubscriberConnection.unknown,
    this.joinStep = SubscriberJoinStep.subscription,
    this.endedAt,
    this.isCheckingPayment = false,
  });

  final SubscriberStage stage;
  final CreatorPlans? plans;
  final SubscriberConnection connection;
  final SubscriberJoinStep joinStep;
  final DateTime? endedAt;
  final bool isCheckingPayment;

  String get creator => plans?.creator ?? '';

  bool get isForSubscribers => plans != null;

  bool get isJoining => stage == SubscriberStage.joining;

  SubscriberCommunityState copyWith({
    SubscriberStage? stage,
    CreatorPlans? plans,
    SubscriberConnection? connection,
    SubscriberJoinStep? joinStep,
    bool? isCheckingPayment,
  }) =>
      SubscriberCommunityState(
        stage: stage ?? this.stage,
        plans: plans ?? this.plans,
        connection: connection ?? this.connection,
        joinStep: joinStep ?? this.joinStep,
        endedAt: endedAt,
        isCheckingPayment: isCheckingPayment ?? this.isCheckingPayment,
      );

  SubscriberCommunityState withEndedAt(DateTime? endedAt) =>
      SubscriberCommunityState(
        stage: stage,
        plans: plans,
        connection: connection,
        joinStep: joinStep,
        endedAt: endedAt,
        isCheckingPayment: isCheckingPayment,
      );

  @override
  List<Object?> get props =>
      [stage, plans, connection, joinStep, endedAt, isCheckingPayment];
}
