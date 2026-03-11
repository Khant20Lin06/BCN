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
import '../../domain/entities/brand_entity.dart';
import '../state/brands_state.dart';

final brandsApiClientProvider = Provider<FrappeApiClient>((Ref ref) {
  return FrappeApiClient(
    storageService: ref.watch(secureStorageServiceProvider),
    dioFactory: DioFactory(ref.watch(appLoggerProvider)),
  );
});

final brandsControllerProvider =
    StateNotifierProvider<BrandsController, BrandsState>((Ref ref) {
      return BrandsController(ref.watch(brandsApiClientProvider));
    });

final brandDetailProvider = FutureProvider.family<BrandEntity, String>((
  Ref ref,
  String id,
) async {
  return ref.watch(brandsControllerProvider.notifier).getBrandDetail(id);
});

class BrandsController extends StateNotifier<BrandsState> {
  BrandsController(this._apiClient) : super(const BrandsState.initial());

  final FrappeApiClient _apiClient;
  Timer? _searchDebounce;

  Future<void> loadBrands() async {
    state = state.copyWith(status: BrandsStatus.loading, errorMessage: null);

    try {
      final Map<String, dynamic> params = <String, dynamic>{
        'fields': jsonEncode(ApiConstants.brandFields),
        'order_by': 'modified desc',
        'limit_page_length': 200,
      };

      final String search = state.searchQuery.trim();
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
      final List<BrandEntity> brands = raw
          .whereType<Map<String, dynamic>>()
          .map(_mapBrand)
          .toList(growable: false);

      state = state.copyWith(
        status: brands.isEmpty ? BrandsStatus.empty : BrandsStatus.success,
        brands: brands,
      );
    } catch (error) {
      state = state.copyWith(
        status: BrandsStatus.error,
        errorMessage: _toFailure(error).message,
      );
    }
  }

  void onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      state = state.copyWith(searchQuery: value.trim());
      unawaited(loadBrands());
    });
  }

  Future<BrandEntity> getBrandDetail(String id) async {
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

  Future<Failure?> createBrand({
    required String brandName,
    String? description,
  }) async {
    try {
      final String normalizedDescription = (description ?? '').trim();
      final Map<String, dynamic> payload = <String, dynamic>{
        'brand': brandName.trim(),
        if (normalizedDescription.isNotEmpty)
          'description': normalizedDescription,
      };
      await _apiClient.post(ApiConstants.brandPath, data: payload);
      await loadBrands();
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Future<Failure?> updateBrand({
    required String id,
    required String brandName,
    String? description,
  }) async {
    try {
      final String normalizedDescription = (description ?? '').trim();
      final Map<String, dynamic> payload = <String, dynamic>{
        'brand': brandName.trim(),
        'description': normalizedDescription,
      };
      await _apiClient.put(
        '${ApiConstants.brandPath}/${Uri.encodeComponent(id)}',
        data: payload,
      );
      await loadBrands();
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Future<Failure?> deleteBrand(String id) async {
    try {
      await _apiClient.delete(
        '${ApiConstants.brandPath}/${Uri.encodeComponent(id)}',
      );
      await loadBrands();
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
