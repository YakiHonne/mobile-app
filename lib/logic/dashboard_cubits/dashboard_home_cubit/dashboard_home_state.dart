// ignore_for_file: public_member_api_docs, sort_constructors_first
part of 'dashboard_home_cubit.dart';

class DashboardHomeState extends Equatable {
  final Map<String, num> stats;
  final List<DetailedNoteModel> popular;
  final List<Article> drafts;
  final List<BaseEventModel> latest;
  final bool isLoading;
  final bool isLoadingDrafts;

  const DashboardHomeState({
    this.stats = const {},
    this.popular = const [],
    this.drafts = const [],
    this.latest = const [],
    this.isLoading = true,
    this.isLoadingDrafts = true,
  });

  @override
  List<Object> get props => [
        stats,
        popular,
        drafts,
        latest,
        isLoading,
        isLoadingDrafts,
      ];

  DashboardHomeState copyWith({
    Map<String, num>? stats,
    List<DetailedNoteModel>? popular,
    List<Article>? drafts,
    List<BaseEventModel>? latest,
    bool? isLoading,
    bool? isLoadingDrafts,
  }) {
    return DashboardHomeState(
      stats: stats ?? this.stats,
      popular: popular ?? this.popular,
      drafts: drafts ?? this.drafts,
      latest: latest ?? this.latest,
      isLoading: isLoading ?? this.isLoading,
      isLoadingDrafts: isLoadingDrafts ?? this.isLoadingDrafts,
    );
  }
}
