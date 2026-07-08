import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/sale_order_entity.dart';
import '../state/sale_orders_state.dart';
import 'sales_orders_controller.dart';

final saleOrdersListControllerProvider =
    StateNotifierProvider<SaleOrdersListController, SaleOrdersState>((
      Ref ref,
    ) {
      return SaleOrdersListController(ref.watch(salesOrdersControllerProvider));
    });

class SaleOrdersListController extends StateNotifier<SaleOrdersState> {
  SaleOrdersListController(this._salesOrdersController)
    : super(const SaleOrdersState.initial());

  final SalesOrdersController _salesOrdersController;
  static const int _pageSize = 20;
  Timer? _searchDebounce;
  int _nextOffset = 0;

  Future<void> loadSaleOrders({bool resetSearch = true}) async {
    if (resetSearch) {
      _searchDebounce?.cancel();
      state = state.copyWith(searchQuery: '');
    }
    _nextOffset = 0;
    state = state.copyWith(
      status: SaleOrdersStatus.loading,
      hasMore: true,
      isLoadingMore: false,
      errorMessage: null,
    );

    try {
      final SaleOrderPageResult page = await _salesOrdersController
          .fetchSaleOrdersPage(
            offset: 0,
            limit: _pageSize,
            search: state.searchQuery.trim(),
          );
      _nextOffset = page.nextOffset;
      state = state.copyWith(
        status: page.items.isEmpty
            ? SaleOrdersStatus.empty
            : SaleOrdersStatus.success,
        saleOrders: page.items,
        hasMore: page.hasMore,
        isLoadingMore: false,
        errorMessage: null,
      );
    } catch (error) {
      state = state.copyWith(
        status: SaleOrdersStatus.error,
        hasMore: false,
        isLoadingMore: false,
        errorMessage: _toFailure(error).message,
      );
    }
  }

  Future<void> loadMoreSaleOrders() async {
    if (state.status == SaleOrdersStatus.loading ||
        state.isLoadingMore ||
        !state.hasMore) {
      return;
    }

    state = state.copyWith(isLoadingMore: true, errorMessage: null);

    try {
      final SaleOrderPageResult page = await _salesOrdersController
          .fetchSaleOrdersPage(
            offset: _nextOffset,
            limit: _pageSize,
            search: state.searchQuery.trim(),
          );
      _nextOffset = page.nextOffset;
      state = state.copyWith(
        status: state.saleOrders.isEmpty && page.items.isEmpty
            ? SaleOrdersStatus.empty
            : SaleOrdersStatus.success,
        saleOrders: <SaleOrderEntity>[...state.saleOrders, ...page.items],
        hasMore: page.hasMore,
        isLoadingMore: false,
        errorMessage: null,
      );
    } catch (error) {
      state = state.copyWith(
        status: state.saleOrders.isEmpty
            ? SaleOrdersStatus.error
            : SaleOrdersStatus.success,
        isLoadingMore: false,
        errorMessage: _toFailure(error).message,
      );
    }
  }

  void onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      state = state.copyWith(searchQuery: value.trim());
      unawaited(loadSaleOrders(resetSearch: false));
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }

  Failure _toFailure(Object error) {
    if (error is Failure) {
      return error;
    }
    return const UnknownFailure(message: 'Failed to load sale orders.');
  }
}
