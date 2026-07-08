import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/frappe_error_message.dart';
import '../../data/datasources/brand_remote_ds.dart';
import '../../domain/entities/brand_entity.dart';
import '../state/brands_state.dart';

final brandsControllerProvider =
    StateNotifierProvider<BrandsController, BrandsState>((Ref ref) {
      return BrandsController(ref.watch(brandRemoteDataSourceProvider));
    });

final brandDetailProvider = FutureProvider.family<BrandEntity, String>((
  Ref ref,
  String id,
) async {
  return ref.watch(brandsControllerProvider.notifier).getBrandDetail(id);
});

class BrandsController extends StateNotifier<BrandsState> {
  BrandsController(this._remoteDataSource) : super(const BrandsState.initial());

  final BrandRemoteDataSource _remoteDataSource;
  Timer? _searchDebounce;

  Future<void> loadBrands({bool resetSearch = true}) async {
    if (resetSearch) {
      _searchDebounce?.cancel();
      state = state.copyWith(searchQuery: '');
    }
    state = state.copyWith(status: BrandsStatus.loading, errorMessage: null);

    try {
      final String search = state.searchQuery.trim();
      final List<BrandEntity> brands = await _remoteDataSource.fetchBrands(
        search: search,
      );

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
      unawaited(loadBrands(resetSearch: false));
    });
  }

  Future<BrandEntity> getBrandDetail(String id) async {
    return _remoteDataSource.fetchBrandDetail(id);
  }

  Future<Failure?> createBrand({
    required String brandName,
    String? description,
  }) async {
    try {
      await _remoteDataSource.createBrand(
        brandName: brandName,
        description: description,
      );
      await loadBrands(resetSearch: false);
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
      await _remoteDataSource.updateBrand(
        id: id,
        brandName: brandName,
        description: description,
      );
      await loadBrands(resetSearch: false);
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Future<Failure?> deleteBrand(String id) async {
    try {
      await _remoteDataSource.deleteBrand(id);
      await loadBrands(resetSearch: false);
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
}
