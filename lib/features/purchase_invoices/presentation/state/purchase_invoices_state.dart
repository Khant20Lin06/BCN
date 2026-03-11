import '../../domain/entities/purchase_invoice_entity.dart';

enum PurchaseInvoicesStatus { idle, loading, success, empty, error }

class PurchaseInvoicesState {
  const PurchaseInvoicesState({
    required this.status,
    required this.purchaseInvoices,
    required this.searchQuery,
    this.errorMessage,
  });

  const PurchaseInvoicesState.initial()
    : this(
        status: PurchaseInvoicesStatus.idle,
        purchaseInvoices: const <PurchaseInvoiceEntity>[],
        searchQuery: '',
      );

  static const Object _unset = Object();

  final PurchaseInvoicesStatus status;
  final List<PurchaseInvoiceEntity> purchaseInvoices;
  final String searchQuery;
  final String? errorMessage;

  bool get hasActiveFilters => searchQuery.trim().isNotEmpty;

  PurchaseInvoicesState copyWith({
    PurchaseInvoicesStatus? status,
    List<PurchaseInvoiceEntity>? purchaseInvoices,
    String? searchQuery,
    Object? errorMessage = _unset,
  }) {
    return PurchaseInvoicesState(
      status: status ?? this.status,
      purchaseInvoices: purchaseInvoices ?? this.purchaseInvoices,
      searchQuery: searchQuery ?? this.searchQuery,
      errorMessage: errorMessage == _unset
          ? this.errorMessage
          : errorMessage as String?,
    );
  }
}
