// ignore_for_file: public_member_api_docs, sort_constructors_first
part of 'dashboard_content_cubit.dart';

class DashboardContentState extends Equatable {
  final List<BaseEventModel> content;
  final bool isLoading;
  final UpdatingState updatingState;

  const DashboardContentState({
    this.content = const [],
    this.isLoading = true,
    this.updatingState = UpdatingState.success,
  });

  @override
  List<Object> get props => [
        content,
        isLoading,
        updatingState,
      ];

  DashboardContentState copyWith({
    List<BaseEventModel>? content,
    bool? isLoading,
    UpdatingState? updatingState,
  }) {
    return DashboardContentState(
      content: content ?? this.content,
      isLoading: isLoading ?? this.isLoading,
      updatingState: updatingState ?? this.updatingState,
    );
  }
}
