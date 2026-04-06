import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/network/dio_factory.dart';
import '../../../../core/network/frappe_api_client.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../domain/entities/territory_entity.dart';

final territoryRemoteDataSourceProvider = Provider<TerritoryRemoteDataSource>((
  Ref ref,
) {
  final FrappeApiClient apiClient = FrappeApiClient(
    storageService: ref.watch(secureStorageServiceProvider),
    dioFactory: DioFactory(ref.watch(appLoggerProvider)),
  );
  return TerritoryRemoteDataSource(apiClient: apiClient);
});

class TerritoryRemoteDataSource {
  const TerritoryRemoteDataSource({required FrappeApiClient apiClient})
    : _apiClient = apiClient;

  final FrappeApiClient _apiClient;

  Future<List<TerritoryEntity>> fetchTerritories({required String search}) async {
    final Map<String, dynamic> params = <String, dynamic>{
      'fields': jsonEncode(ApiConstants.territoryFields),
      'order_by': 'modified desc',
      'limit_page_length': 200,
    };

    if (search.isNotEmpty) {
      params['or_filters'] = jsonEncode(<List<dynamic>>[
        <dynamic>['name', 'like', '%$search%'],
        <dynamic>['territory_name', 'like', '%$search%'],
        <dynamic>['parent_territory', 'like', '%$search%'],
      ]);
    }

    final Map<String, dynamic> json = await _apiClient.get(
      ApiConstants.territoryPath,
      queryParameters: params,
    );

    final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(_mapTerritory)
        .toList(growable: false);
  }

  Future<TerritoryEntity> fetchTerritoryDetail(String id) async {
    final Map<String, dynamic> json = await _apiClient.get(
      '${ApiConstants.territoryPath}/${Uri.encodeComponent(id)}',
      queryParameters: <String, dynamic>{
        'fields': jsonEncode(ApiConstants.territoryFields),
      },
    );
    final Map<String, dynamic> data =
        (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    return _mapTerritory(data);
  }

  Future<List<String>> fetchParentTerritories() async {
    return _fetchAllNameOptions(
      ApiConstants.territoryPath,
      filters: <List<dynamic>>[
        <dynamic>['Territory', 'is_group', '=', 1],
      ],
    );
  }

  Future<void> createTerritory({
    required String territoryName,
    String? parentTerritory,
    required bool isGroup,
  }) async {
    final String normalizedParent = (parentTerritory ?? '').trim();
    final Map<String, dynamic> payload = <String, dynamic>{
      'territory_name': territoryName.trim(),
      'is_group': isGroup ? 1 : 0,
      if (normalizedParent.isNotEmpty) 'parent_territory': normalizedParent,
    };
    await _apiClient.post(ApiConstants.territoryPath, data: payload);
  }

  Future<void> updateTerritory({
    required String id,
    required String territoryName,
    String? parentTerritory,
    required bool isGroup,
  }) async {
    final String normalizedName = territoryName.trim();
    final String normalizedParent = (parentTerritory ?? '').trim();
    String effectiveId = id.trim();

    if (normalizedName.isNotEmpty && normalizedName != effectiveId) {
      final Map<String, dynamic> renameJson = await _apiClient.post(
        '/api/method/frappe.client.rename_doc',
        data: <String, dynamic>{
          'doctype': 'Territory',
          'old_name': effectiveId,
          'new_name': normalizedName,
          'merge': false,
        },
      );
      final dynamic renamed = renameJson['message'];
      if (renamed is String && renamed.trim().isNotEmpty) {
        effectiveId = renamed.trim();
      } else {
        effectiveId = normalizedName;
      }
    }

    final Map<String, dynamic> values = <String, dynamic>{
      'territory_name': normalizedName,
      'parent_territory': normalizedParent,
      'is_group': isGroup ? 1 : 0,
    };

    await _apiClient.post(
      '/api/method/frappe.client.set_value',
      data: <String, dynamic>{
        'doctype': 'Territory',
        'name': effectiveId,
        'fieldname': values,
      },
    );
  }

  Future<void> deleteTerritory(String id) async {
    await _apiClient.delete(
      '${ApiConstants.territoryPath}/${Uri.encodeComponent(id)}',
    );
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

  TerritoryEntity _mapTerritory(Map<String, dynamic> data) {
    return TerritoryEntity(
      id: (data['name'] as String? ?? '').trim(),
      territoryName: (data['territory_name'] as String? ?? '').trim(),
      parentTerritory: (data['parent_territory'] as String? ?? '').trim(),
      isGroup: _toBool(data['is_group']),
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
