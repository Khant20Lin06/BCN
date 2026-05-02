import '../../domain/entities/sale_order_entity.dart';

enum SaleOrdersStatus { idle, loading, success, empty, error }

class SaleOrdersState {
  const SaleOrdersState({
    required this.status,
    required this.saleOrders,
    required this.searchQuery,
    required this.hasMore,
    required this.isLoadingMore,
    this.errorMessage,
  });

  const SaleOrdersState.initial()
    : this(
        status: SaleOrdersStatus.idle,
        saleOrders: const <SaleOrderEntity>[],
        searchQuery: '',
        hasMore: true,
        isLoadingMore: false,
      );

  final SaleOrdersStatus status;
  final List<SaleOrderEntity> saleOrders;
  final String searchQuery;
  final bool hasMore;
  final bool isLoadingMore;
  final String? errorMessage;

  SaleOrdersState copyWith({
    SaleOrdersStatus? status,
    List<SaleOrderEntity>? saleOrders,
    String? searchQuery,
    bool? hasMore,
    bool? isLoadingMore,
    String? errorMessage,
  }) {
    return SaleOrdersState(
      status: status ?? this.status,
      saleOrders: saleOrders ?? this.saleOrders,
      searchQuery: searchQuery ?? this.searchQuery,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: errorMessage,
    );
  }
}
