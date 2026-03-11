import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exception_mapper.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/network/dio_factory.dart';
import '../../../../core/network/frappe_api_client.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../domain/entities/supplier_entity.dart';
import '../state/suppliers_state.dart';

final suppliersApiClientProvider = Provider<FrappeApiClient>((Ref ref) {
  return FrappeApiClient(
    storageService: ref.watch(secureStorageServiceProvider),
    dioFactory: DioFactory(ref.watch(appLoggerProvider)),
  );
});

final suppliersControllerProvider =
    StateNotifierProvider<SuppliersController, SuppliersState>((Ref ref) {
      return SuppliersController(ref.watch(suppliersApiClientProvider));
    });

final supplierDetailProvider = FutureProvider.family<SupplierEntity, String>((
  Ref ref,
  String id,
) async {
  return ref.watch(suppliersControllerProvider.notifier).getSupplierDetail(id);
});

class SuppliersController extends StateNotifier<SuppliersState> {
  SuppliersController(this._apiClient) : super(const SuppliersState.initial());

  final FrappeApiClient _apiClient;
  Timer? _searchDebounce;

  Future<void> loadSuppliers({bool refreshGroups = false}) async {
    state = state.copyWith(status: SuppliersStatus.loading, errorMessage: null);

    try {
      List<String> supplierGroups = state.supplierGroups;
      if (supplierGroups.isEmpty || refreshGroups) {
        try {
          supplierGroups = await fetchSupplierGroups();
        } catch (_) {
          supplierGroups = state.supplierGroups;
        }
      }

      final Map<String, dynamic> params = <String, dynamic>{
        'fields': jsonEncode(ApiConstants.supplierFields),
        'order_by': 'modified desc',
        'limit_page_length': 200,
      };

      final String search = state.searchQuery.trim();
      if (search.isNotEmpty) {
        params['or_filters'] = jsonEncode(<List<dynamic>>[
          <dynamic>['name', 'like', '%$search%'],
          <dynamic>['supplier_name', 'like', '%$search%'],
          <dynamic>['supplier_group', 'like', '%$search%'],
        ]);
      }

      final List<List<dynamic>> filters = <List<dynamic>>[];
      final String? selectedStatus = state.selectedStatus;
      if (selectedStatus == 'Enabled') {
        filters.add(<dynamic>['disabled', '=', 0]);
      } else if (selectedStatus == 'Disabled') {
        filters.add(<dynamic>['disabled', '=', 1]);
      }

      final String? selectedGroup = state.selectedSupplierGroup?.trim();
      if (selectedGroup != null && selectedGroup.isNotEmpty) {
        filters.add(<dynamic>['supplier_group', '=', selectedGroup]);
      }

      if (filters.isNotEmpty) {
        params['filters'] = jsonEncode(filters);
      }

      final Map<String, dynamic> json = await _apiClient.get(
        ApiConstants.supplierPath,
        queryParameters: params,
      );

      final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
      final List<SupplierEntity> suppliers = raw
          .whereType<Map<String, dynamic>>()
          .map(_mapSupplier)
          .toList(growable: false);

      supplierGroups = _mergeSupplierGroups(
        baseGroups: supplierGroups,
        suppliers: suppliers,
        selectedGroup: selectedGroup,
      );

      state = state.copyWith(
        status: suppliers.isEmpty
            ? SuppliersStatus.empty
            : SuppliersStatus.success,
        suppliers: suppliers,
        supplierGroups: supplierGroups,
      );
    } catch (error) {
      state = state.copyWith(
        status: SuppliersStatus.error,
        errorMessage: _toFailure(error).message,
      );
    }
  }

  void onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      state = state.copyWith(searchQuery: value.trim());
      unawaited(loadSuppliers());
    });
  }

  void onStatusChanged(String? value) {
    final String? normalized = (value?.trim().isEmpty ?? true)
        ? null
        : value!.trim();
    state = state.copyWith(selectedStatus: normalized);
    unawaited(loadSuppliers());
  }

  void onSupplierGroupChanged(String? value) {
    final String? normalized = (value?.trim().isEmpty ?? true)
        ? null
        : value!.trim();
    state = state.copyWith(selectedSupplierGroup: normalized);
    unawaited(loadSuppliers());
  }

  Future<SupplierEntity> getSupplierDetail(String id) async {
    final Map<String, dynamic> json = await _apiClient.get(
      '${ApiConstants.supplierPath}/${Uri.encodeComponent(id)}',
      queryParameters: <String, dynamic>{
        'fields': jsonEncode(ApiConstants.supplierFields),
      },
    );
    final Map<String, dynamic> data =
        (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    return _mapSupplier(data);
  }

  Future<List<String>> fetchSupplierGroups() async {
    return _fetchAllNameOptions(ApiConstants.supplierGroupPath);
  }

  Future<Failure?> createSupplier({
    String? supplierId,
    required String supplierName,
    required String supplierGroup,
  }) async {
    try {
      final String normalizedId = (supplierId ?? '').trim();
      final String normalizedGroup = supplierGroup.trim();
      final Map<String, dynamic> payload = <String, dynamic>{
        if (normalizedId.isNotEmpty) 'name': normalizedId,
        'supplier_name': supplierName.trim(),
        if (normalizedGroup.isNotEmpty) 'supplier_group': normalizedGroup,
      };
      await _apiClient.post(ApiConstants.supplierPath, data: payload);
      await loadSuppliers(refreshGroups: true);
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Future<Failure?> updateSupplier({
    required String id,
    required String supplierName,
    required String supplierGroup,
  }) async {
    try {
      final String normalizedGroup = supplierGroup.trim();
      final Map<String, dynamic> payload = <String, dynamic>{
        'supplier_name': supplierName.trim(),
        if (normalizedGroup.isNotEmpty) 'supplier_group': normalizedGroup,
      };
      await _apiClient.put(
        '${ApiConstants.supplierPath}/${Uri.encodeComponent(id)}',
        data: payload,
      );
      await loadSuppliers();
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Future<Failure?> deleteSupplier(String id) async {
    try {
      await _apiClient.delete(
        '${ApiConstants.supplierPath}/${Uri.encodeComponent(id)}',
      );
      await loadSuppliers();
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Failure _toFailure(Object error) {
    if (error is Failure) {
      return error;
    }
    return mapExceptionToFailure(error);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }

  Future<List<String>> _fetchAllNameOptions(String endpoint) async {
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

  List<String> _mergeSupplierGroups({
    required List<String> baseGroups,
    required List<SupplierEntity> suppliers,
    required String? selectedGroup,
  }) {
    final Set<String> values = <String>{...baseGroups};
    for (final SupplierEntity supplier in suppliers) {
      final String group = supplier.supplierGroup.trim();
      if (group.isNotEmpty) {
        values.add(group);
      }
    }
    if (selectedGroup != null && selectedGroup.isNotEmpty) {
      values.add(selectedGroup);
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

SupplierEntity _mapSupplier(Map<String, dynamic> data) {
  return SupplierEntity(
    id: (data['name'] as String?) ?? '',
    supplierName: (data['supplier_name'] as String?) ?? '',
    supplierGroup: (data['supplier_group'] as String?) ?? '',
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
