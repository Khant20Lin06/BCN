import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/exception_mapper.dart';
import '../../../../core/error/failure.dart';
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

      final String search = state.searchQuery.trim();
      final String? selectedStatus = state.selectedStatus;
      final String? selectedGroup = state.selectedSupplierGroup?.trim();
      final List<SupplierEntity> suppliers = await _remoteDataSource
          .fetchSuppliers(
            search: search,
            selectedStatus: selectedStatus,
            selectedGroup: selectedGroup,
          );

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
      await loadSuppliers();
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Future<Failure?> deleteSupplier(String id) async {
    try {
      await _remoteDataSource.deleteSupplier(id);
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
