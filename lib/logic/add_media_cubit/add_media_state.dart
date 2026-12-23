part of 'add_media_cubit.dart';

class AddMediaState extends Equatable {
  const AddMediaState({
    this.status = PublishMediaStatus.idle,
    this.progress = 0,
    this.premiumRelays = const [],
  });

  final PublishMediaStatus status;
  final double progress;
  final List<String> premiumRelays;

  @override
  List<Object> get props => [status, progress, premiumRelays];

  AddMediaState copyWith({
    PublishMediaStatus? status,
    double? progress,
    List<String>? premiumRelays,
  }) {
    return AddMediaState(
      status: status ?? this.status,
      progress: progress ?? this.progress,
      premiumRelays: premiumRelays ?? this.premiumRelays,
    );
  }
}
