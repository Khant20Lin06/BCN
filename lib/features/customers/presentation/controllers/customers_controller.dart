import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/paginated.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/frappe_error_message.dart';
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
  static const int _pageSize = 20;
  int _nextOffset = 0;

  Future<void> loadCustomers({bool resetSearch = true}) async {
    if (resetSearch) {
      _searchDebounce?.cancel();
      state = state.copyWith(searchQuery: '');
    }
    _nextOffset = 0;
    state = state.copyWith(
      status: CustomersStatus.loading,
      hasMore: true,
      isLoadingMore: false,
      errorMessage: null,
    );

    try {
      final String search = state.searchQuery.trim();
      final Paginated<CustomerEntity> page = await _remoteDataSource
          .fetchCustomersPage(
            search: search,
            limitStart: 0,
            limitPageLength: _pageSize,
          );
      _nextOffset = page.nextOffset;

      state = state.copyWith(
        status: page.items.isEmpty
            ? CustomersStatus.empty
            : CustomersStatus.success,
        customers: page.items,
        hasMore: page.hasMore,
        isLoadingMore: false,
        errorMessage: null,
      );
    } catch (error) {
      state = state.copyWith(
        status: CustomersStatus.error,
        hasMore: false,
        isLoadingMore: false,
        errorMessage: _toFailure(error).message,
      );
    }
  }

  Future<void> loadMoreCustomers() async {
    if (state.status == CustomersStatus.loading ||
        state.isLoadingMore ||
        !state.hasMore) {
      return;
    }

    state = state.copyWith(isLoadingMore: true, errorMessage: null);

    try {
      final Paginated<CustomerEntity> page = await _remoteDataSource
          .fetchCustomersPage(
            search: state.searchQuery.trim(),
            limitStart: _nextOffset,
            limitPageLength: _pageSize,
          );
      _nextOffset = page.nextOffset;

      state = state.copyWith(
        status: state.customers.isEmpty && page.items.isEmpty
            ? CustomersStatus.empty
            : CustomersStatus.success,
        customers: <CustomerEntity>[...state.customers, ...page.items],
        hasMore: page.hasMore,
        isLoadingMore: false,
        errorMessage: null,
      );
    } catch (error) {
      state = state.copyWith(
        status: state.customers.isEmpty
            ? CustomersStatus.error
            : CustomersStatus.success,
        isLoadingMore: false,
        errorMessage: _toFailure(error).message,
      );
    }
  }

  void onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      final String normalized = value.trim();
      state = state.copyWith(searchQuery: normalized);
      unawaited(loadCustomers(resetSearch: false));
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

  Future<List<String>> fetchPriceLists() async {
    return _remoteDataSource.fetchPriceLists();
  }

  Future<Failure?> createCustomer({
    String? customerId,
    required String customerName,
    required String customerType,
    String? customerGroup,
    String? territory,
    String? defaultPriceList,
    String? email,
    String? phoneNumber,
  }) async {
    try {
      await _remoteDataSource.createCustomer(
        customerId: customerId,
        customerName: customerName,
        customerType: customerType,
        customerGroup: customerGroup,
        territory: territory,
        defaultPriceList: defaultPriceList,
        email: email,
        phoneNumber: phoneNumber,
      );
      await loadCustomers(resetSearch: false);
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
    String? defaultPriceList,
    String? email,
    String? phoneNumber,
  }) async {
    try {
      await _remoteDataSource.updateCustomer(
        id: id,
        customerName: customerName,
        customerType: customerType,
        customerGroup: customerGroup,
        territory: territory,
        defaultPriceList: defaultPriceList,
        email: email,
        phoneNumber: phoneNumber,
      );
      await loadCustomers(resetSearch: false);
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Future<Failure?> deleteCustomer(String id) async {
    try {
      await _remoteDataSource.deleteCustomer(id);
      await loadCustomers(resetSearch: false);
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
