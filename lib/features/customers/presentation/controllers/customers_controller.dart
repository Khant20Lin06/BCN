import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/exception_mapper.dart';
import '../../../../core/error/failure.dart';
import '../../data/datasources/customer_remote_ds.dart';
import '../../domain/entities/customer_entity.dart';
import '../state/customers_state.dart';

final customersControllerProvider =
    StateNotifierProvider<CustomersController, CustomersState>((Ref ref) {
      return CustomersController(ref.watch(customerRemoteDataSourceProvider));
    });

final customerDetailProvider = FutureProvider.family<CustomerEntity, String>((
  Ref ref,
  String id,
) async {
  return ref.watch(customersControllerProvider.notifier).getCustomerDetail(id);
});

class CustomersController extends StateNotifier<CustomersState> {
  CustomersController(this._remoteDataSource)
    : super(const CustomersState.initial());

  final CustomerRemoteDataSource _remoteDataSource;
  Timer? _searchDebounce;

  Future<void> loadCustomers() async {
    state = state.copyWith(status: CustomersStatus.loading, errorMessage: null);

    try {
      final String search = state.searchQuery.trim();
      final List<CustomerEntity> customers = await _remoteDataSource
          .fetchCustomers(search: search);

      state = state.copyWith(
        status: customers.isEmpty
            ? CustomersStatus.empty
            : CustomersStatus.success,
        customers: customers,
      );
    } catch (error) {
      state = state.copyWith(
        status: CustomersStatus.error,
        errorMessage: _toFailure(error).message,
      );
    }
  }

  void onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      final String normalized = value.trim();
      state = state.copyWith(searchQuery: normalized);
      unawaited(loadCustomers());
    });
  }

  Future<CustomerEntity> getCustomerDetail(String id) async {
    return _remoteDataSource.fetchCustomerDetail(id);
  }

  Future<List<String>> fetchCustomerGroups() async {
    return _remoteDataSource.fetchCustomerGroups();
  }

  Future<List<String>> fetchTerritories() async {
    return _remoteDataSource.fetchTerritories();
  }

  Future<Failure?> createCustomer({
    String? customerId,
    required String customerName,
    required String customerType,
    String? customerGroup,
    String? territory,
  }) async {
    try {
      await _remoteDataSource.createCustomer(
        customerId: customerId,
        customerName: customerName,
        customerType: customerType,
        customerGroup: customerGroup,
        territory: territory,
      );
      await loadCustomers();
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Future<Failure?> updateCustomer({
    required String id,
    required String customerName,
    required String customerType,
    String? customerGroup,
    String? territory,
  }) async {
    try {
      await _remoteDataSource.updateCustomer(
        id: id,
        customerName: customerName,
        customerType: customerType,
        customerGroup: customerGroup,
        territory: territory,
      );
      await loadCustomers();
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Future<Failure?> deleteCustomer(String id) async {
    try {
      await _remoteDataSource.deleteCustomer(id);
      await loadCustomers();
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
