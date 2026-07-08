import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/paginated.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/frappe_error_message.dart';
import '../../data/datasources/supplier_remote_ds.dart';
import '../../domain/entities/supplier_entity.dart';
import '../state/suppliers_state.dart';

final suppliersControllerProvider =
    StateNotifierProvider<SuppliersController, SuppliersState>((Ref ref) {
      return SuppliersController(ref.watch(supplierRemoteDataSourceProvider));
    });

final supplierDetailProvider = FutureProvider.family<SupplierEntity, String>((
  Ref ref,
  String id,
) async {
  return ref.watch(suppliersControllerProvider.notifier).getSupplierDetail(id);
});

class SuppliersController extends StateNotifier<SuppliersState> {
  SuppliersController(this._remoteDataSource)
    : super(const SuppliersState.initial());

  final SupplierRemoteDataSource _remoteDataSource;
  Timer? _searchDebounce;
  static const int _pageSize = 20;
  int _nextOffset = 0;

  Future<void> loadSuppliers({bool refreshGroups = false, bool resetSearch = true}) async {
    if (resetSearch) {
      _searchDebounce?.cancel();
      state = state.copyWith(searchQuery: '');
    }
    _nextOffset = 0;
    state = state.copyWith(
      status: SuppliersStatus.loading,
      hasMore: true,
      isLoadingMore: false,
      errorMessage: null,
    );

    try {
      List<String> supplierGroups = state.supplierGroups;
      if (supplierGroups.isEmpty || refreshGroups) {
        try {
          supplierGroups = await fetchSupplierGroups();
        } catch (_) {
          supplierGroups = state.supplierGroups;
        }
      }

      final String search = state.searchQuery.trim();
      final String? selectedStatus = state.selectedStatus;
      final String? selectedGroup = state.selectedSupplierGroup?.trim();
      final Paginated<SupplierEntity> page = await _remoteDataSource
          .fetchSuppliersPage(
            search: search,
            selectedStatus: selectedStatus,
            selectedGroup: selectedGroup,
            limitStart: 0,
            limitPageLength: _pageSize,
          );
      _nextOffset = page.nextOffset;

      supplierGroups = _mergeSupplierGroups(
        baseGroups: supplierGroups,
        suppliers: page.items,
        selectedGroup: selectedGroup,
      );

      state = state.copyWith(
        status: page.items.isEmpty
            ? SuppliersStatus.empty
            : SuppliersStatus.success,
        suppliers: page.items,
        supplierGroups: supplierGroups,
        hasMore: page.hasMore,
        isLoadingMore: false,
        errorMessage: null,
      );
    } catch (error) {
      state = state.copyWith(
        status: SuppliersStatus.error,
        hasMore: false,
        isLoadingMore: false,
        errorMessage: _toFailure(error).message,
      );
    }
  }

  Future<void> loadMoreSuppliers() async {
    if (state.status == SuppliersStatus.loading ||
        state.isLoadingMore ||
        !state.hasMore) {
      return;
    }

    state = state.copyWith(isLoadingMore: true, errorMessage: null);

    try {
      final Paginated<SupplierEntity> page = await _remoteDataSource
          .fetchSuppliersPage(
            search: state.searchQuery.trim(),
            selectedStatus: state.selectedStatus,
            selectedGroup: state.selectedSupplierGroup?.trim(),
            limitStart: _nextOffset,
            limitPageLength: _pageSize,
          );
      _nextOffset = page.nextOffset;

      state = state.copyWith(
        status: state.suppliers.isEmpty && page.items.isEmpty
            ? SuppliersStatus.empty
            : SuppliersStatus.success,
        suppliers: <SupplierEntity>[...state.suppliers, ...page.items],
        supplierGroups: _mergeSupplierGroups(
          baseGroups: state.supplierGroups,
          suppliers: page.items,
          selectedGroup: state.selectedSupplierGroup?.trim(),
        ),
        hasMore: page.hasMore,
        isLoadingMore: false,
        errorMessage: null,
      );
    } catch (error) {
      state = state.copyWith(
        status: state.suppliers.isEmpty
            ? SuppliersStatus.error
            : SuppliersStatus.success,
        isLoadingMore: false,
        errorMessage: _toFailure(error).message,
      );
    }
  }

  void onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      state = state.copyWith(searchQuery: value.trim());
      unawaited(loadSuppliers(resetSearch: false));
    });
  }

  void onStatusChanged(String? value) {
    final String? normalized = (value?.trim().isEmpty ?? true)
        ? null
        : value!.trim();
    state = state.copyWith(selectedStatus: normalized);
    unawaited(loadSuppliers(resetSearch: false));
  }

  void onSupplierGroupChanged(String? value) {
    final String? normalized = (value?.trim().isEmpty ?? true)
        ? null
        : value!.trim();
    state = state.copyWith(selectedSupplierGroup: normalized);
    unawaited(loadSuppliers(resetSearch: false));
  }

  Future<SupplierEntity> getSupplierDetail(String id) async {
    return _remoteDataSource.fetchSupplierDetail(id);
  }

  Future<List<String>> fetchSupplierGroups() async {
    return _remoteDataSource.fetchSupplierGroups();
  }

  Future<Failure?> createSupplier({
    String? supplierId,
    required String supplierName,
    required String supplierGroup,
  }) async {
    try {
      await _remoteDataSource.createSupplier(
        supplierId: supplierId,
        supplierName: supplierName,
        supplierGroup: supplierGroup,
      );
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
      await _remoteDataSource.updateSupplier(
        id: id,
        supplierName: supplierName,
        supplierGroup: supplierGroup,
      );
      await loadSuppliers(resetSearch: false);
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Future<Failure?> deleteSupplier(String id) async {
    try {
      await _remoteDataSource.deleteSupplier(id);
      await loadSuppliers(resetSearch: false);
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
