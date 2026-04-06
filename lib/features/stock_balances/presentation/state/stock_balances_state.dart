import '../../domain/entities/stock_balance_entity.dart';

enum StockBalancesStatus { idle, loading, success, empty, error }

class StockBalancesState {
  const StockBalancesState({
    required this.status,
    required this.stockBalances,
    required this.searchQuery,
    required this.exactMatchedItemCodes,
    required this.hasMore,
    required this.isLoadingMore,
    this.errorMessage,
  });

  const StockBalancesState.initial()
    : this(
        status: StockBalancesStatus.idle,
        stockBalances: const <StockBalanceEntity>[],
        searchQuery: '',
        exactMatchedItemCodes: const <String>[],
        hasMore: true,
        isLoadingMore: false,
      );

  final StockBalancesStatus status;
  final List<StockBalanceEntity> stockBalances;
  final String searchQuery;
  final List<String> exactMatchedItemCodes;
  final bool hasMore;
  final bool isLoadingMore;
  final String? errorMessage;

  List<StockBalanceEntity> get filteredStockBalances {
    final String normalizedSearch = searchQuery.trim().toLowerCase();

    if (normalizedSearch.isEmpty) {
      return stockBalances;
    }

    if (exactMatchedItemCodes.isNotEmpty) {
      final Set<String> exactCodes = exactMatchedItemCodes
          .map((String value) => value.trim().toLowerCase())
          .where((String value) => value.isNotEmpty)
          .toSet();
      return stockBalances.where((StockBalanceEntity item) {
        return exactCodes.contains(item.itemCode.trim().toLowerCase());
      }).toList(growable: false);
    }

    return stockBalances.where((StockBalanceEntity item) {
      return item.itemCode.trim().toLowerCase().contains(normalizedSearch) ||
          item.itemName.trim().toLowerCase().contains(normalizedSearch) ||
          item.warehouse.trim().toLowerCase().contains(normalizedSearch);
    }).toList(growable: false);
  }

  StockBalancesState copyWith({
    StockBalancesStatus? status,
    List<StockBalanceEntity>? stockBalances,
    String? searchQuery,
    List<String>? exactMatchedItemCodes,
    bool? hasMore,
    bool? isLoadingMore,
    String? errorMessage,
  }) {
    return StockBalancesState(
      status: status ?? this.status,
      stockBalances: stockBalances ?? this.stockBalances,
      searchQuery: searchQuery ?? this.searchQuery,
      exactMatchedItemCodes:
          exactMatchedItemCodes ?? this.exactMatchedItemCodes,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: errorMessage,
    );
  }
}
