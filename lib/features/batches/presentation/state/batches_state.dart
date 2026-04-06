import '../../domain/entities/batch_entity.dart';

enum BatchesStatus { idle, loading, success, empty, error }

class BatchesState {
  const BatchesState({
    required this.status,
    required this.batches,
    required this.searchQuery,
    this.errorMessage,
  });

  const BatchesState.initial()
    : this(
        status: BatchesStatus.idle,
        batches: const <BatchEntity>[],
        searchQuery: '',
      );

  static const Object _unset = Object();

  final BatchesStatus status;
  final List<BatchEntity> batches;
  final String searchQuery;
  final String? errorMessage;

  bool get hasActiveFilters => searchQuery.trim().isNotEmpty;

  BatchesState copyWith({
    BatchesStatus? status,
    List<BatchEntity>? batches,
    String? searchQuery,
    Object? errorMessage = _unset,
  }) {
    return BatchesState(
      status: status ?? this.status,
      batches: batches ?? this.batches,
      searchQuery: searchQuery ?? this.searchQuery,
      errorMessage: errorMessage == _unset
          ? this.errorMessage
          : errorMessage as String?,
    );
  }
}
