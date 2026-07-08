import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/frappe_error_message.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/network/dio_factory.dart';
import '../../../../core/network/frappe_api_client.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../domain/entities/warehouse_entity.dart';
import '../state/warehouses_state.dart';

final warehousesApiClientProvider = Provider<FrappeApiClient>((Ref ref) {
  return FrappeApiClient(
    storageService: ref.watch(secureStorageServiceProvider),
    dioFactory: DioFactory(ref.watch(appLoggerProvider)),
  );
});

final warehousesControllerProvider =
    StateNotifierProvider<WarehousesController, WarehousesState>((Ref ref) {
      return WarehousesController(ref.watch(warehousesApiClientProvider));
    });

final warehouseDetailProvider = FutureProvider.family<WarehouseEntity, String>((
  Ref ref,
  String id,
) async {
  return ref
      .watch(warehousesControllerProvider.notifier)
      .getWarehouseDetail(id);
});

class WarehousesController extends StateNotifier<WarehousesState> {
  WarehousesController(this._apiClient)
    : super(const WarehousesState.initial());

  final FrappeApiClient _apiClient;
  Timer? _searchDebounce;

  Future<void> loadWarehouses({bool resetSearch = true}) async {
    if (resetSearch) {
      _searchDebounce?.cancel();
      state = state.copyWith(searchQuery: '');
    }
    state = state.copyWith(
      status: WarehousesStatus.loading,
      errorMessage: null,
    );

    try {
      final Map<String, dynamic> params = <String, dynamic>{
        'fields': jsonEncode(ApiConstants.warehouseFields),
        'order_by': 'modified desc',
        'limit_page_length': 200,
      };

      final String search = state.searchQuery.trim();
      if (search.isNotEmpty) {
        params['or_filters'] = jsonEncode(<List<dynamic>>[
          <dynamic>['name', 'like', '%$search%'],
          <dynamic>['warehouse_name', 'like', '%$search%'],
          <dynamic>['company', 'like', '%$search%'],
          <dynamic>['parent_warehouse', 'like', '%$search%'],
        ]);
      }

      final Map<String, dynamic> json = await _apiClient.get(
        ApiConstants.warehousePath,
        queryParameters: params,
      );

      final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
      final List<WarehouseEntity> warehouses = raw
          .whereType<Map<String, dynamic>>()
          .map(_mapWarehouse)
          .toList(growable: false);

      state = state.copyWith(
        status: warehouses.isEmpty
            ? WarehousesStatus.empty
            : WarehousesStatus.success,
        warehouses: warehouses,
      );
    } catch (error) {
      state = state.copyWith(
        status: WarehousesStatus.error,
        errorMessage: _toFailure(error).message,
      );
    }
  }

  void onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      state = state.copyWith(searchQuery: value.trim());
      unawaited(loadWarehouses(resetSearch: false));
    });
  }

  Future<WarehouseEntity> getWarehouseDetail(String id) async {
    final Map<String, dynamic> json = await _apiClient.get(
      '${ApiConstants.warehousePath}/${Uri.encodeComponent(id)}',
      queryParameters: <String, dynamic>{
        'fields': jsonEncode(ApiConstants.warehouseFields),
      },
    );
    final Map<String, dynamic> data =
        (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    return _mapWarehouse(data);
  }

  Future<List<String>> fetchCompanies() async {
    return _fetchAllNameOptions(ApiConstants.companyPath);
  }

  Future<List<String>> fetchParentWarehouses() async {
    return _fetchAllNameOptions(
      ApiConstants.warehousePath,
      filters: <List<dynamic>>[
        <dynamic>['Warehouse', 'is_group', '=', 1],
      ],
    );
  }

  Future<Failure?> createWarehouse({
    required String warehouseName,
    required String company,
    String? parentWarehouse,
    required bool isGroup,
    required bool disabled,
  }) async {
    try {
      final String normalizedParent = (parentWarehouse ?? '').trim();
      final Map<String, dynamic> payload = <String, dynamic>{
        'warehouse_name': warehouseName.trim(),
        'company': company.trim(),
        'is_group': isGroup ? 1 : 0,
        'disabled': disabled ? 1 : 0,
        if (normalizedParent.isNotEmpty) 'parent_warehouse': normalizedParent,
      };
      await _apiClient.post(ApiConstants.warehousePath, data: payload);
      await loadWarehouses(resetSearch: false);
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Future<Failure?> updateWarehouse({
    required String id,
    required String warehouseName,
    String? parentWarehouse,
    required bool isGroup,
    required bool disabled,
  }) async {
    try {
      final String normalizedParent = (parentWarehouse ?? '').trim();
      final Map<String, dynamic> payload = <String, dynamic>{
        'warehouse_name': warehouseName.trim(),
        'parent_warehouse': normalizedParent,
        'is_group': isGroup ? 1 : 0,
        'disabled': disabled ? 1 : 0,
      };
      await _apiClient.put(
        '${ApiConstants.warehousePath}/${Uri.encodeComponent(id)}',
        data: payload,
      );
      await loadWarehouses(resetSearch: false);
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Future<Failure?> deleteWarehouse(String id) async {
    try {
      await _apiClient.delete(
        '${ApiConstants.warehousePath}/${Uri.encodeComponent(id)}',
      );
      await loadWarehouses(resetSearch: false);
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Failure _toFailure(Object error) {
    return toUserVisibleFailure(error);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }

  Future<List<String>> _fetchAllNameOptions(
    String endpoint, {
    List<List<dynamic>> filters = const <List<dynamic>>[],
  }) async {
    const int pageSize = 200;
    int offset = 0;
    final Set<String> values = <String>{};

    while (true) {
      final Map<String, dynamic> json = await _apiClient.get(
        endpoint,
        queryParameters: <String, dynamic>{
          'fields': jsonEncode(<String>['name']),
          'order_by': 'name asc',
          'limit_start': offset,
          'limit_page_length': pageSize,
          if (filters.isNotEmpty) 'filters': jsonEncode(filters),
        },
      );

      final List<String> batch = _extractNameList(json);
      values.addAll(batch);
      if (batch.length < pageSize) {
        break;
      }
      offset += pageSize;
    }

    final List<String> sorted = values.toList(growable: false);
    sorted.sort(
      (String a, String b) => a.toLowerCase().compareTo(b.toLowerCase()),
    );
    return sorted;
  }
}

List<String> _extractNameList(Map<String, dynamic> json) {
  final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
  final List<String> values = raw
      .whereType<Map<String, dynamic>>()
      .map((Map<String, dynamic> row) => (row['name'] as String? ?? '').trim())
      .where((String value) => value.isNotEmpty)
      .toSet()
      .toList(growable: false);
  values.sort(
    (String a, String b) => a.toLowerCase().compareTo(b.toLowerCase()),
  );
  return values;
}

WarehouseEntity _mapWarehouse(Map<String, dynamic> data) {
  return WarehouseEntity(
    id: (data['name'] as String?) ?? '',
    warehouseName: (data['warehouse_name'] as String?) ?? '',
    company: (data['company'] as String?) ?? '',
    parentWarehouse: (data['parent_warehouse'] as String?) ?? '',
    isGroup: _toBool(data['is_group']),
    disabled: _toBool(data['disabled']),
    creation: _toDate(data['creation']),
    modified: _toDate(data['modified']),
  );
}

bool _toBool(dynamic value) {
  if (value is bool) {
    return value;
  }
  if (value is num) {
    return value != 0;
  }
  if (value is String) {
    final String normalized = value.trim().toLowerCase();
    return normalized == '1' || normalized == 'true' || normalized == 'yes';
  }
  return false;
}

DateTime? _toDate(dynamic value) {
  if (value is DateTime) {
    return value;
  }
  if (value is! String) {
    return null;
  }
  final String normalized = value.trim();
  if (normalized.isEmpty) {
    return null;
  }
  return DateTime.tryParse(normalized) ??
      DateTime.tryParse(normalized.replaceFirst(' ', 'T'));
}
