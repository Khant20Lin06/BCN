import '../../domain/entities/stock_taking_entity.dart';

enum StockTakingsStatus { idle, loading, success, empty, error }

class StockTakingsState {
  const StockTakingsState({
    required this.status,
    required this.stockTakings,
    required this.searchQuery,
    this.errorMessage,
  });

  const StockTakingsState.initial()
    : this(
        status: StockTakingsStatus.idle,
        stockTakings: const <StockTakingEntity>[],
        searchQuery: '',
      );

  static const Object _unset = Object();

  final StockTakingsStatus status;
  final List<StockTakingEntity> stockTakings;
  final String searchQuery;
  final String? errorMessage;

  bool get hasActiveFilters => searchQuery.trim().isNotEmpty;

  StockTakingsState copyWith({
    StockTakingsStatus? status,
    List<StockTakingEntity>? stockTakings,
    String? searchQuery,
    Object? errorMessage = _unset,
  }) {
    return StockTakingsState(
      status: status ?? this.status,
      stockTakings: stockTakings ?? this.stockTakings,
      searchQuery: searchQuery ?? this.searchQuery,
      errorMessage: errorMessage == _unset
          ? this.errorMessage
          : errorMessage as String?,
    );
  }
}
