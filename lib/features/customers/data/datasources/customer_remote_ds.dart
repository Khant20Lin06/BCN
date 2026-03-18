import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/network/dio_factory.dart';
import '../../../../core/network/frappe_api_client.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../domain/entities/customer_entity.dart';

final customerRemoteDataSourceProvider = Provider<CustomerRemoteDataSource>((
  Ref ref,
) {
  final FrappeApiClient apiClient = FrappeApiClient(
    storageService: ref.watch(secureStorageServiceProvider),
    dioFactory: DioFactory(ref.watch(appLoggerProvider)),
  );
  return CustomerRemoteDataSource(apiClient: apiClient);
});

class CustomerRemoteDataSource {
  const CustomerRemoteDataSource({required FrappeApiClient apiClient})
    : _apiClient = apiClient;

  final FrappeApiClient _apiClient;
  static const Duration _optionsCacheTtl = Duration(minutes: 10);
  static List<String>? _cachedCustomerGroups;
  static DateTime? _cachedCustomerGroupsAt;
  static List<String>? _cachedTerritories;
  static DateTime? _cachedTerritoriesAt;

  Future<List<CustomerEntity>> fetchCustomers({required String search}) async {
    final Map<String, dynamic> params = <String, dynamic>{
      'fields': jsonEncode(ApiConstants.customerFields),
      'order_by': 'modified desc',
      'limit_page_length': 100,
    };

    if (search.isNotEmpty) {
      params['or_filters'] = jsonEncode(<List<dynamic>>[
        <dynamic>['name', 'like', '%$search%'],
        <dynamic>['customer_name', 'like', '%$search%'],
        <dynamic>['customer_group', 'like', '%$search%'],
        <dynamic>['territory', 'like', '%$search%'],
      ]);
    }

    final Map<String, dynamic> json = await _apiClient.get(
      ApiConstants.customerPath,
      queryParameters: params,
    );

    final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(_mapCustomer)
        .toList(growable: false);
  }

  Future<CustomerEntity> fetchCustomerDetail(String id) async {
    final Map<String, dynamic> json = await _apiClient.get(
      '${ApiConstants.customerPath}/${Uri.encodeComponent(id)}',
      queryParameters: <String, dynamic>{
        'fields': jsonEncode(ApiConstants.customerFields),
      },
    );
    final Map<String, dynamic> data =
        (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    return _mapCustomer(data);
  }

  Future<List<String>> fetchCustomerGroups() async {
    final List<String>? cached = _freshOptions(
      _cachedCustomerGroups,
      _cachedCustomerGroupsAt,
    );
    if (cached != null) {
      return cached;
    }

    final List<String> values = await _fetchAllNameOptions(
      ApiConstants.customerGroupPath,
    );
    _cachedCustomerGroups = List<String>.unmodifiable(values);
    _cachedCustomerGroupsAt = DateTime.now();
    return values;
  }

  Future<List<String>> fetchTerritories() async {
    final List<String>? cached = _freshOptions(
      _cachedTerritories,
      _cachedTerritoriesAt,
    );
    if (cached != null) {
      return cached;
    }

    final List<String> values = await _fetchAllNameOptions(
      ApiConstants.territoryPath,
    );
    _cachedTerritories = List<String>.unmodifiable(values);
    _cachedTerritoriesAt = DateTime.now();
    return values;
  }

  Future<void> createCustomer({
    String? customerId,
    required String customerName,
    required String customerType,
    String? customerGroup,
    String? territory,
  }) async {
    final String id = (customerId ?? '').trim();
    final String normalizedGroup = (customerGroup ?? '').trim();
    final String normalizedTerritory = (territory ?? '').trim();
    final Map<String, dynamic> payload = <String, dynamic>{
      if (id.isNotEmpty) 'name': id,
      'customer_name': customerName.trim(),
      'customer_type': customerType.trim(),
      if (normalizedGroup.isNotEmpty) 'customer_group': normalizedGroup,
      if (normalizedTerritory.isNotEmpty) 'territory': normalizedTerritory,
    };
    await _apiClient.post(ApiConstants.customerPath, data: payload);
  }

  Future<void> updateCustomer({
    required String id,
    required String customerName,
    required String customerType,
    String? customerGroup,
    String? territory,
  }) async {
    final String normalizedGroup = (customerGroup ?? '').trim();
    final String normalizedTerritory = (territory ?? '').trim();
    final Map<String, dynamic> payload = <String, dynamic>{
      'customer_name': customerName.trim(),
      'customer_type': customerType.trim(),
      if (normalizedGroup.isNotEmpty) 'customer_group': normalizedGroup,
      if (normalizedTerritory.isNotEmpty) 'territory': normalizedTerritory,
    };
    await _apiClient.put(
      '${ApiConstants.customerPath}/${Uri.encodeComponent(id)}',
      data: payload,
    );
  }

  Future<void> deleteCustomer(String id) async {
    await _apiClient.delete(
      '${ApiConstants.customerPath}/${Uri.encodeComponent(id)}',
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

  CustomerEntity _mapCustomer(Map<String, dynamic> data) {
    return CustomerEntity(
      id: (data['name'] as String?) ?? '',
      customerName: (data['customer_name'] as String?) ?? '',
      customerType: (data['customer_type'] as String?) ?? '',
      customerGroup: (data['customer_group'] as String?) ?? '',
      territory: (data['territory'] as String?) ?? '',
      creation: _toDate(data['creation']),
      modified: _toDate(data['modified']),
    );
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
