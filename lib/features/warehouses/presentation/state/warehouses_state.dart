import '../../domain/entities/warehouse_entity.dart';

enum WarehousesStatus { idle, loading, success, empty, error }

class WarehousesState {
  const WarehousesState({
    required this.status,
    required this.warehouses,
    required this.searchQuery,
    this.errorMessage,
  });

  const WarehousesState.initial()
    : this(
        status: WarehousesStatus.idle,
        warehouses: const <WarehouseEntity>[],
        searchQuery: '',
      );

  static const Object _unset = Object();

  final WarehousesStatus status;
  final List<WarehouseEntity> warehouses;
  final String searchQuery;
  final String? errorMessage;

  bool get hasActiveFilters => searchQuery.trim().isNotEmpty;

  WarehousesState copyWith({
    WarehousesStatus? status,
    List<WarehouseEntity>? warehouses,
    String? searchQuery,
    Object? errorMessage = _unset,
  }) {
    return WarehousesState(
      status: status ?? this.status,
      warehouses: warehouses ?? this.warehouses,
      searchQuery: searchQuery ?? this.searchQuery,
      errorMessage: errorMessage == _unset
          ? this.errorMessage
          : errorMessage as String?,
    );
  }
}
