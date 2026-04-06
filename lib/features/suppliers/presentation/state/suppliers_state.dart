import '../../domain/entities/supplier_entity.dart';

enum SuppliersStatus { idle, loading, success, empty, error }

class SuppliersState {
  const SuppliersState({
    required this.status,
    required this.suppliers,
    required this.searchQuery,
    required this.supplierGroups,
    required this.hasMore,
    required this.isLoadingMore,
    this.selectedStatus,
    this.selectedSupplierGroup,
    this.errorMessage,
  });

  const SuppliersState.initial()
    : this(
        status: SuppliersStatus.idle,
        suppliers: const <SupplierEntity>[],
        searchQuery: '',
        supplierGroups: const <String>[],
        hasMore: true,
        isLoadingMore: false,
      );

  static const Object _unset = Object();

  final SuppliersStatus status;
  final List<SupplierEntity> suppliers;
  final String searchQuery;
  final List<String> supplierGroups;
  final bool hasMore;
  final bool isLoadingMore;
  final String? selectedStatus;
  final String? selectedSupplierGroup;
  final String? errorMessage;

  bool get hasActiveFilters {
    return searchQuery.trim().isNotEmpty ||
        selectedStatus != null ||
        selectedSupplierGroup != null;
  }

  SuppliersState copyWith({
    SuppliersStatus? status,
    List<SupplierEntity>? suppliers,
    String? searchQuery,
    List<String>? supplierGroups,
    bool? hasMore,
    bool? isLoadingMore,
    Object? selectedStatus = _unset,
    Object? selectedSupplierGroup = _unset,
    Object? errorMessage = _unset,
  }) {
    return SuppliersState(
      status: status ?? this.status,
      suppliers: suppliers ?? this.suppliers,
      searchQuery: searchQuery ?? this.searchQuery,
      supplierGroups: supplierGroups ?? this.supplierGroups,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      selectedStatus: selectedStatus == _unset
          ? this.selectedStatus
          : selectedStatus as String?,
      selectedSupplierGroup: selectedSupplierGroup == _unset
          ? this.selectedSupplierGroup
          : selectedSupplierGroup as String?,
      errorMessage: errorMessage == _unset
          ? this.errorMessage
          : errorMessage as String?,
    );
  }
}
