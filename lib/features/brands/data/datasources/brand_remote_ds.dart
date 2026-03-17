import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/network/dio_factory.dart';
import '../../../../core/network/frappe_api_client.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../domain/entities/brand_entity.dart';

final brandRemoteDataSourceProvider = Provider<BrandRemoteDataSource>((
  Ref ref,
) {
  final FrappeApiClient apiClient = FrappeApiClient(
    storageService: ref.watch(secureStorageServiceProvider),
    dioFactory: DioFactory(ref.watch(appLoggerProvider)),
  );
  return BrandRemoteDataSource(apiClient: apiClient);
});

class BrandRemoteDataSource {
  const BrandRemoteDataSource({required FrappeApiClient apiClient})
    : _apiClient = apiClient;

  final FrappeApiClient _apiClient;

  Future<List<BrandEntity>> fetchBrands({required String search}) async {
    final Map<String, dynamic> params = <String, dynamic>{
      'fields': jsonEncode(ApiConstants.brandFields),
      'order_by': 'modified desc',
      'limit_page_length': 200,
    };

    if (search.isNotEmpty) {
      params['or_filters'] = jsonEncode(<List<dynamic>>[
        <dynamic>['name', 'like', '%$search%'],
        <dynamic>['brand', 'like', '%$search%'],
        <dynamic>['description', 'like', '%$search%'],
      ]);
    }

    final Map<String, dynamic> json = await _apiClient.get(
      ApiConstants.brandPath,
      queryParameters: params,
    );

    final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(_mapBrand)
        .toList(growable: false);
  }

  Future<BrandEntity> fetchBrandDetail(String id) async {
    final Map<String, dynamic> json = await _apiClient.get(
      '${ApiConstants.brandPath}/${Uri.encodeComponent(id)}',
      queryParameters: <String, dynamic>{
        'fields': jsonEncode(ApiConstants.brandFields),
      },
    );
    final Map<String, dynamic> data =
        (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    return _mapBrand(data);
  }

  Future<void> createBrand({
    required String brandName,
    String? description,
  }) async {
    final String normalizedDescription = (description ?? '').trim();
    final Map<String, dynamic> payload = <String, dynamic>{
      'brand': brandName.trim(),
      if (normalizedDescription.isNotEmpty)
        'description': normalizedDescription,
    };
    await _apiClient.post(ApiConstants.brandPath, data: payload);
  }

  Future<void> updateBrand({
    required String id,
    required String brandName,
    String? description,
  }) async {
    final String normalizedDescription = (description ?? '').trim();
    final Map<String, dynamic> payload = <String, dynamic>{
      'brand': brandName.trim(),
      'description': normalizedDescription,
    };
    await _apiClient.put(
      '${ApiConstants.brandPath}/${Uri.encodeComponent(id)}',
      data: payload,
    );
  }

  Future<void> deleteBrand(String id) async {
    await _apiClient.delete('${ApiConstants.brandPath}/${Uri.encodeComponent(id)}');
  }

  BrandEntity _mapBrand(Map<String, dynamic> data) {
    return BrandEntity(
      id: (data['name'] as String? ?? '').trim(),
      brandName: (data['brand'] as String? ?? '').trim(),
      description: (data['description'] as String? ?? '').trim(),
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
