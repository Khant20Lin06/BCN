import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/network/dio_factory.dart';
import '../../../../core/network/frappe_api_client.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../../core/utils/paginated.dart';
import '../../domain/entities/supplier_entity.dart';

final supplierRemoteDataSourceProvider = Provider<SupplierRemoteDataSource>((
  Ref ref,
) {
  final FrappeApiClient apiClient = FrappeApiClient(
    storageService: ref.watch(secureStorageServiceProvider),
    dioFactory: DioFactory(ref.watch(appLoggerProvider)),
  );
  return SupplierRemoteDataSource(apiClient: apiClient);
});

class SupplierRemoteDataSource {
  const SupplierRemoteDataSource({required FrappeApiClient apiClient})
    : _apiClient = apiClient;

  final FrappeApiClient _apiClient;
  static const Duration _optionsCacheTtl = Duration(minutes: 10);
  static List<String>? _cachedSupplierGroups;
  static DateTime? _cachedSupplierGroupsAt;

  static void clearRuntimeCache() {
    _cachedSupplierGroups = null;
    _cachedSupplierGroupsAt = null;
  }

  Future<Paginated<SupplierEntity>> fetchSuppliersPage({
    required String search,
    required String? selectedStatus,
    required String? selectedGroup,
    required int limitStart,
    required int limitPageLength,
  }) async {
    final Map<String, dynamic> params = <String, dynamic>{
      'fields': jsonEncode(ApiConstants.supplierFields),
      'order_by': 'modified desc',
      'limit_start': limitStart,
      'limit_page_length': limitPageLength,
    };

    if (search.isNotEmpty) {
      params['or_filters'] = jsonEncode(<List<dynamic>>[
        <dynamic>['name', 'like', '%$search%'],
        <dynamic>['supplier_name', 'like', '%$search%'],
        <dynamic>['supplier_group', 'like', '%$search%'],
      ]);
    }

    final List<List<dynamic>> filters = <List<dynamic>>[];
    if (selectedStatus == 'Enabled') {
      filters.add(<dynamic>['disabled', '=', 0]);
    } else if (selectedStatus == 'Disabled') {
      filters.add(<dynamic>['disabled', '=', 1]);
    }

    final String normalizedGroup = (selectedGroup ?? '').trim();
    if (normalizedGroup.isNotEmpty) {
      filters.add(<dynamic>['supplier_group', '=', normalizedGroup]);
    }

    if (filters.isNotEmpty) {
      params['filters'] = jsonEncode(filters);
    }

    final Map<String, dynamic> json = await _apiClient.get(
      ApiConstants.supplierPath,
      queryParameters: params,
    );

    final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
    final List<SupplierEntity> items = raw
        .whereType<Map<String, dynamic>>()
        .map(_mapSupplier)
        .toList(growable: false);
    return Paginated<SupplierEntity>(
      items: items,
      hasMore: items.length == limitPageLength,
      nextOffset: limitStart + items.length,
    );
  }

  Future<SupplierEntity> fetchSupplierDetail(String id) async {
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
    final List<String>? cached = _freshOptions(
      _cachedSupplierGroups,
      _cachedSupplierGroupsAt,
    );
    if (cached != null) {
      return cached;
    }

    final List<String> values = await _fetchAllNameOptions(
      ApiConstants.supplierGroupPath,
    );
    _cachedSupplierGroups = List<String>.unmodifiable(values);
    _cachedSupplierGroupsAt = DateTime.now();
    return values;
  }

  Future<void> createSupplier({
    String? supplierId,
    required String supplierName,
    required String supplierGroup,
  }) async {
    final String normalizedId = (supplierId ?? '').trim();
    final String normalizedGroup = supplierGroup.trim();
    final Map<String, dynamic> payload = <String, dynamic>{
      if (normalizedId.isNotEmpty) 'name': normalizedId,
      'supplier_name': supplierName.trim(),
      if (normalizedGroup.isNotEmpty) 'supplier_group': normalizedGroup,
    };
    await _apiClient.post(ApiConstants.supplierPath, data: payload);
  }

  Future<void> updateSupplier({
    required String id,
    required String supplierName,
    required String supplierGroup,
  }) async {
    final String normalizedGroup = supplierGroup.trim();
    final Map<String, dynamic> payload = <String, dynamic>{
      'supplier_name': supplierName.trim(),
      if (normalizedGroup.isNotEmpty) 'supplier_group': normalizedGroup,
    };
    await _apiClient.put(
      '${ApiConstants.supplierPath}/${Uri.encodeComponent(id)}',
      data: payload,
    );
  }

  Future<void> deleteSupplier(String id) async {
    await _apiClient.delete(
      '${ApiConstants.supplierPath}/${Uri.encodeComponent(id)}',
    );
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

  List<String>? _freshOptions(List<String>? values, DateTime? cachedAt) {
    if (values == null || cachedAt == null) {
      return null;
    }
    if (DateTime.now().difference(cachedAt) > _optionsCacheTtl) {
      return null;
    }
    return List<String>.from(values, growable: false);
  }
}
