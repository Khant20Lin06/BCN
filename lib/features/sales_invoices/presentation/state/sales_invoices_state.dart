import '../../domain/entities/sales_invoice_entity.dart';

enum SalesInvoicesStatus { idle, loading, success, empty, error }

class SalesInvoicesState {
  const SalesInvoicesState({
    required this.status,
    required this.salesInvoices,
    required this.searchQuery,
    required this.hasMore,
    required this.isLoadingMore,
    this.errorMessage,
  });

  const SalesInvoicesState.initial()
    : this(
        status: SalesInvoicesStatus.idle,
        salesInvoices: const <SalesInvoiceEntity>[],
        searchQuery: '',
        hasMore: true,
        isLoadingMore: false,
      );

  final SalesInvoicesStatus status;
  final List<SalesInvoiceEntity> salesInvoices;
  final String searchQuery;
  final bool hasMore;
  final bool isLoadingMore;
  final String? errorMessage;

  SalesInvoicesState copyWith({
    SalesInvoicesStatus? status,
    List<SalesInvoiceEntity>? salesInvoices,
    String? searchQuery,
    bool? hasMore,
    bool? isLoadingMore,
    String? errorMessage,
  }) {
    return SalesInvoicesState(
      status: status ?? this.status,
      salesInvoices: salesInvoices ?? this.salesInvoices,
      searchQuery: searchQuery ?? this.searchQuery,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: errorMessage,
    );
  }
}
