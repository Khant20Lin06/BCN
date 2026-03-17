import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/network/dio_factory.dart';
import '../../../../core/network/frappe_api_client.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../domain/entities/item_group_entity.dart';

final itemGroupRemoteDataSourceProvider = Provider<ItemGroupRemoteDataSource>((
  Ref ref,
) {
  final FrappeApiClient apiClient = FrappeApiClient(
    storageService: ref.watch(secureStorageServiceProvider),
    dioFactory: DioFactory(ref.watch(appLoggerProvider)),
  );
  return ItemGroupRemoteDataSource(apiClient: apiClient);
});

class ItemGroupRemoteDataSource {
  const ItemGroupRemoteDataSource({required FrappeApiClient apiClient})
    : _apiClient = apiClient;

  final FrappeApiClient _apiClient;

  Future<List<ItemGroupEntity>> fetchItemGroups({required String search}) async {
    final Map<String, dynamic> params = <String, dynamic>{
      'fields': jsonEncode(ApiConstants.itemGroupFields),
      'order_by': 'modified desc',
      'limit_page_length': 200,
    };

    if (search.isNotEmpty) {
      params['or_filters'] = jsonEncode(<List<dynamic>>[
        <dynamic>['name', 'like', '%$search%'],
        <dynamic>['item_group_name', 'like', '%$search%'],
        <dynamic>['parent_item_group', 'like', '%$search%'],
      ]);
    }

    final Map<String, dynamic> json = await _apiClient.get(
      ApiConstants.itemGroupPath,
      queryParameters: params,
    );

    final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(_mapItemGroup)
        .toList(growable: false);
  }

  Future<ItemGroupEntity> fetchItemGroupDetail(String id) async {
    final Map<String, dynamic> json = await _apiClient.get(
      '${ApiConstants.itemGroupPath}/${Uri.encodeComponent(id)}',
      queryParameters: <String, dynamic>{
        'fields': jsonEncode(ApiConstants.itemGroupFields),
      },
    );
    final Map<String, dynamic> data =
        (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    return _mapItemGroup(data);
  }

  Future<List<String>> fetchParentItemGroups() async {
    return _fetchAllNameOptions(ApiConstants.itemGroupPath);
  }

  Future<void> createItemGroup({
    required String itemGroupName,
    String? parentItemGroup,
    required bool isGroup,
  }) async {
    final String normalizedParent = (parentItemGroup ?? '').trim();
    final Map<String, dynamic> payload = <String, dynamic>{
      'item_group_name': itemGroupName.trim(),
      'is_group': isGroup ? 1 : 0,
      if (normalizedParent.isNotEmpty) 'parent_item_group': normalizedParent,
    };
    await _apiClient.post(ApiConstants.itemGroupPath, data: payload);
  }

  Future<void> updateItemGroup({
    required String id,
    required String itemGroupName,
    String? parentItemGroup,
    required bool isGroup,
  }) async {
    final String normalizedParent = (parentItemGroup ?? '').trim();
    final Map<String, dynamic> payload = <String, dynamic>{
      'item_group_name': itemGroupName.trim(),
      'is_group': isGroup ? 1 : 0,
      if (normalizedParent.isNotEmpty) 'parent_item_group': normalizedParent,
    };
    await _apiClient.put(
      '${ApiConstants.itemGroupPath}/${Uri.encodeComponent(id)}',
      data: payload,
    );
  }

  Future<void> deleteItemGroup(String id) async {
    await _apiClient.delete(
      '${ApiConstants.itemGroupPath}/${Uri.encodeComponent(id)}',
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

  ItemGroupEntity _mapItemGroup(Map<String, dynamic> data) {
    return ItemGroupEntity(
      id: (data['name'] as String?) ?? '',
      itemGroupName: (data['item_group_name'] as String?) ?? '',
      parentItemGroup: (data['parent_item_group'] as String?) ?? '',
      isGroup: _toBool(data['is_group']),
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
}
