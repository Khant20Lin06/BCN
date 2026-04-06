import '../../domain/entities/territory_entity.dart';

enum TerritoriesStatus { idle, loading, success, empty, error }

class TerritoriesState {
  const TerritoriesState({
    required this.status,
    required this.territories,
    required this.searchQuery,
    this.errorMessage,
  });

  const TerritoriesState.initial()
    : this(
        status: TerritoriesStatus.idle,
        territories: const <TerritoryEntity>[],
        searchQuery: '',
      );

  static const Object _unset = Object();

  final TerritoriesStatus status;
  final List<TerritoryEntity> territories;
  final String searchQuery;
  final String? errorMessage;

  bool get hasActiveFilters => searchQuery.trim().isNotEmpty;

  TerritoriesState copyWith({
    TerritoriesStatus? status,
    List<TerritoryEntity>? territories,
    String? searchQuery,
    Object? errorMessage = _unset,
  }) {
    return TerritoriesState(
      status: status ?? this.status,
      territories: territories ?? this.territories,
      searchQuery: searchQuery ?? this.searchQuery,
      errorMessage: errorMessage == _unset
          ? this.errorMessage
          : errorMessage as String?,
    );
  }
}
