import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/frappe_error_message.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/network/dio_factory.dart';
import '../../../../core/network/frappe_api_client.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../../core/utils/paginated.dart';
import '../../domain/entities/stock_balance_entity.dart';
import '../state/stock_balances_state.dart';

final stockBalancesApiClientProvider = Provider<FrappeApiClient>((Ref ref) {
  return FrappeApiClient(
    storageService: ref.watch(secureStorageServiceProvider),
    dioFactory: DioFactory(ref.watch(appLoggerProvider)),
  );
});

final stockBalancesControllerProvider =
    StateNotifierProvider<StockBalancesController, StockBalancesState>((
      Ref ref,
    ) {
      return StockBalancesController(ref.watch(stockBalancesApiClientProvider));
    });

final stockBalanceDetailProvider =
    FutureProvider.family<StockBalanceEntity, String>((Ref ref, String id) {
      return ref
          .watch(stockBalancesControllerProvider.notifier)
          .getStockBalanceDetail(id);
    });

class StockBalancesController extends StateNotifier<StockBalancesState> {
  StockBalancesController(this._apiClient)
    : super(const StockBalancesState.initial());

  final FrappeApiClient _apiClient;
  Timer? _searchDebounce;
  static const int _pageSize = 20;
  static const int _searchScanBatchSize = 100;
  static const String _searchLinkPath =
      '/api/method/frappe.desk.search.search_link';
  int _nextOffset = 0;

  Future<void> loadStockBalances({bool resetSearch = true}) async {
    if (resetSearch) {
      _searchDebounce?.cancel();
      state = state.copyWith(searchQuery: '');
    }
    _nextOffset = 0;
    state = state.copyWith(
      status: StockBalancesStatus.loading,
      hasMore: true,
      isLoadingMore: false,
      errorMessage: null,
    );

    try {
      final _ResolvedStockPage resolved = await _fetchVisibleStockPage(
        search: state.searchQuery.trim(),
        startOffset: 0,
      );
      final Paginated<StockBalanceEntity> page = resolved.page;
      _nextOffset = page.nextOffset;

      state = state.copyWith(
        status: page.items.isEmpty
            ? StockBalancesStatus.empty
            : StockBalancesStatus.success,
        stockBalances: page.items,
        exactMatchedItemCodes: resolved.exactMatchedItemCodes,
        hasMore: page.hasMore,
        isLoadingMore: false,
        errorMessage: null,
      );
    } catch (error) {
      state = state.copyWith(
        status: StockBalancesStatus.error,
        hasMore: false,
        isLoadingMore: false,
        errorMessage: _toFailure(error).message,
      );
    }
  }

  void onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      state = state.copyWith(searchQuery: value.trim());
      unawaited(loadStockBalances(resetSearch: false));
    });
  }

  Future<void> loadMoreStockBalances() async {
    if (state.status == StockBalancesStatus.loading ||
        state.isLoadingMore ||
        !state.hasMore) {
      return;
    }

    state = state.copyWith(isLoadingMore: true, errorMessage: null);

    try {
      final _ResolvedStockPage resolved = await _fetchVisibleStockPage(
        search: state.searchQuery.trim(),
        startOffset: _nextOffset,
      );
      final Paginated<StockBalanceEntity> page = resolved.page;
      _nextOffset = page.nextOffset;
      final List<StockBalanceEntity> merged = <StockBalanceEntity>[
        ...state.stockBalances,
        ...page.items,
      ];
      state = state.copyWith(
        status: merged.isEmpty
            ? StockBalancesStatus.empty
            : StockBalancesStatus.success,
        stockBalances: merged,
        exactMatchedItemCodes: resolved.exactMatchedItemCodes,
        hasMore: page.hasMore,
        isLoadingMore: false,
        errorMessage: null,
      );
    } catch (error) {
      state = state.copyWith(
        status: state.stockBalances.isEmpty
            ? StockBalancesStatus.error
            : StockBalancesStatus.success,
        isLoadingMore: false,
        errorMessage: _toFailure(error).message,
      );
    }
  }

  Future<StockBalanceEntity> getStockBalanceDetail(String id) async {
    final Map<String, dynamic> json = await _getWithFieldFallback(
      path: '${ApiConstants.stockBalancePath}/${Uri.encodeComponent(id)}',
      fields: ApiConstants.stockBalanceFields,
    );

    final Map<String, dynamic> data =
        (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final Map<String, String> itemNameMap = await _fetchItemNameMap(
      <Map<String, dynamic>>[data],
    );
    return _mapStockBalance(data, itemNameMap);
  }

  Future<StockBalanceEntity?> findFirstStockBalanceForItem({
    required Iterable<String> itemCodes,
  }) async {
    final List<String> candidates = itemCodes
        .map((String value) => value.trim())
        .where((String value) => value.isNotEmpty)
        .toSet()
        .toList(growable: false);
    if (candidates.isEmpty) {
      return null;
    }

    List<Map<String, dynamic>> rows = await _fetchFirstStockRowsByItemCodes(
      candidates,
    );
    if (rows.isEmpty) {
      final Set<String> resolvedItemCodes = await _fetchItemCodeCandidatesForIds(
        candidates.toSet(),
      );
      if (resolvedItemCodes.isNotEmpty) {
        rows = await _fetchFirstStockRowsByItemCodes(
          resolvedItemCodes.toList(growable: false),
        );
      }
    }
    if (rows.isEmpty) {
      return null;
    }

    final Map<String, String> itemNameMap = await _fetchItemNameMap(rows);
    return _mapStockBalance(rows.first, itemNameMap);
  }

  Future<StockBalanceEntity?> findFirstStockBalanceForBarcodeOrItem(
    String query,
  ) async {
    final String normalized = query.trim();
    if (normalized.isEmpty) {
      return null;
    }

    final Set<String> codes = await _findExactItemCodes(normalized);
    if (codes.isEmpty) {
      codes.add(normalized);
    }
    return findFirstStockBalanceForItem(itemCodes: codes);
  }

  Future<StockBalanceEntity?> findFirstStockBalanceForBarcodeOrItemInWarehouse(
    String query, {
    required String warehouse,
  }) async {
    final String normalized = query.trim();
    final String normalizedWarehouse = warehouse.trim();
    if (normalized.isEmpty || normalizedWarehouse.isEmpty) {
      return null;
    }

    final Set<String> codes = await _findExactItemCodes(normalized);
    if (codes.isEmpty) {
      codes.add(normalized);
    }

    List<Map<String, dynamic>> rows =
        await _fetchFirstStockRowsByItemCodesInWarehouse(
          codes.toList(growable: false),
          warehouse: normalizedWarehouse,
        );
    if (rows.isEmpty) {
      final Set<String> resolvedItemCodes = await _fetchItemCodeCandidatesForIds(
        codes,
      );
      if (resolvedItemCodes.isNotEmpty) {
        rows = await _fetchFirstStockRowsByItemCodesInWarehouse(
          resolvedItemCodes.toList(growable: false),
          warehouse: normalizedWarehouse,
        );
      }
    }
    if (rows.isEmpty) {
      return null;
    }

    final Map<String, String> itemNameMap = await _fetchItemNameMap(rows);
    return _mapStockBalance(rows.first, itemNameMap);
  }

  Future<List<StockBalanceEntity>> searchStockBalancesInWarehouse(
    String query, {
    required String warehouse,
    int limit = _pageSize,
  }) async {
    final String normalizedWarehouse = warehouse.trim();
    final String normalizedQuery = query.trim();
    if (normalizedWarehouse.isEmpty) {
      return const <StockBalanceEntity>[];
    }

    if (normalizedQuery.isEmpty) {
      final Paginated<StockBalanceEntity> page =
          await _fetchStockBalancePageForWarehouse(
            warehouse: normalizedWarehouse,
            offset: 0,
            limit: limit,
          );
      return page.items;
    }

    if (_shouldTryExactIdentifierSearch(normalizedQuery)) {
      final Set<String> exactCodes = await _findExactItemCodes(normalizedQuery);
      if (exactCodes.isNotEmpty) {
        final Paginated<StockBalanceEntity> page =
            await _fetchStockBalancePageForItemCodesInWarehouse(
              itemCodes: exactCodes,
              warehouse: normalizedWarehouse,
              offset: 0,
              limit: limit,
            );
        if (page.items.isNotEmpty) {
          return page.items;
        }
      }
    }

    int offset = 0;
    bool hasMore = true;
    final String needle = normalizedQuery.toLowerCase();
    final List<StockBalanceEntity> matches = <StockBalanceEntity>[];

    while (hasMore && matches.length < limit) {
      final Paginated<StockBalanceEntity> page =
          await _fetchStockBalancePageForWarehouse(
            warehouse: normalizedWarehouse,
            offset: offset,
            limit: _searchScanBatchSize,
          );
      matches.addAll(
        page.items.where((StockBalanceEntity stock) {
          return stock.itemCode.trim().toLowerCase().contains(needle) ||
              stock.itemName.trim().toLowerCase().contains(needle);
        }),
      );
      offset = page.nextOffset;
      hasMore = page.hasMore;
      if (page.items.isEmpty) {
        break;
      }
    }

    return matches.take(limit).toList(growable: false);
  }

  Future<List<StockItemOption>> fetchItemOptions() async {
    const int pageSize = 200;
    int offset = 0;
    final Map<String, StockItemOption> byCode = <String, StockItemOption>{};

    while (true) {
      final Map<String, dynamic> json = await _getWithFieldFallback(
        path: ApiConstants.itemPath,
        fields: const <String>[
          'name',
          'item_code',
          'item_name',
          'stock_uom',
          'valuation_rate',
        ],
        queryParameters: <String, dynamic>{
          'order_by': 'item_name asc',
          'limit_start': offset,
          'limit_page_length': pageSize,
        },
      );

      final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
      final List<Map<String, dynamic>> rows = raw
          .whereType<Map<String, dynamic>>()
          .toList(growable: false);

      for (final Map<String, dynamic> row in rows) {
        final String itemCode = (row['item_code'] as String? ?? '').trim();
        final String fallbackName = (row['name'] as String? ?? '').trim();
        final String itemName = (row['item_name'] as String? ?? '').trim();
        final String uom = (row['stock_uom'] as String? ?? '').trim();
        final double? valuationRate = _toDouble(row['valuation_rate']);
        final String value = itemCode.isNotEmpty ? itemCode : fallbackName;
        if (value.isEmpty) {
          continue;
        }

        final String lead = itemCode.isNotEmpty ? itemCode : fallbackName;
        final String label = itemName.isNotEmpty && itemName != lead
            ? '$lead - $itemName'
            : lead;
        byCode[value] = StockItemOption(
          value: value,
          label: label,
          uom: uom,
          valuationRate: valuationRate,
        );
      }

      if (rows.length < pageSize) {
        break;
      }
      offset += pageSize;
    }

    final List<StockItemOption> options = byCode.values.toList(growable: false);
    options.sort(
      (StockItemOption a, StockItemOption b) =>
          a.label.toLowerCase().compareTo(b.label.toLowerCase()),
    );
    return options;
  }

  Future<_ResolvedStockPage> _fetchVisibleStockPage({
    required String search,
    required int startOffset,
  }) async {
    final String normalizedSearch = search.trim();
    if (normalizedSearch.isEmpty) {
      return _ResolvedStockPage(
        page: await _fetchStockBalancePage(offset: startOffset, limit: _pageSize),
        exactMatchedItemCodes: const <String>[],
      );
    }

    if (_shouldTryExactIdentifierSearch(normalizedSearch)) {
      final Set<String> exactCodes = await _findExactItemCodes(normalizedSearch);
      if (exactCodes.isNotEmpty) {
        return _ResolvedStockPage(
          page: await _fetchStockBalancePageForItemCodes(
            itemCodes: exactCodes,
            offset: startOffset,
            limit: _pageSize,
          ),
          exactMatchedItemCodes: exactCodes.toList(growable: false),
        );
      }
    }

    int offset = startOffset;
    bool hasMore = true;
    final List<StockBalanceEntity> matches = <StockBalanceEntity>[];

    while (hasMore && matches.length < _pageSize) {
      final Paginated<StockBalanceEntity> page = await _fetchStockBalancePage(
        offset: offset,
        limit: _searchScanBatchSize,
      );
      matches.addAll(
        page.items.where((StockBalanceEntity item) {
          final String needle = normalizedSearch.toLowerCase();
          return item.itemCode.trim().toLowerCase().contains(needle) ||
              item.itemName.trim().toLowerCase().contains(needle) ||
              item.warehouse.trim().toLowerCase().contains(needle);
        }),
      );
      offset = page.nextOffset;
      hasMore = page.hasMore;
      if (page.items.isEmpty) {
        break;
      }
    }

    return _ResolvedStockPage(
      page: Paginated<StockBalanceEntity>(
        items: matches,
        hasMore: hasMore,
        nextOffset: offset,
      ),
      exactMatchedItemCodes: const <String>[],
    );
  }

  Future<Paginated<StockBalanceEntity>> _fetchStockBalancePage({
    required int offset,
    required int limit,
  }) async {
    final Map<String, dynamic> json = await _getWithFieldFallback(
      path: ApiConstants.stockBalancePath,
      fields: ApiConstants.stockBalanceFields,
      queryParameters: <String, dynamic>{
        'order_by': 'modified desc',
        'limit_start': offset,
        'limit_page_length': limit,
      },
    );

    final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
    final List<Map<String, dynamic>> rows = raw
        .whereType<Map<String, dynamic>>()
        .toList(growable: false);
    final Map<String, String> itemNameMap = await _fetchItemNameMap(rows);

    final List<StockBalanceEntity> items = rows
        .map((Map<String, dynamic> row) => _mapStockBalance(row, itemNameMap))
        .toList(growable: false);

    return Paginated<StockBalanceEntity>(
      items: items,
      hasMore: items.length == limit,
      nextOffset: offset + items.length,
    );
  }

  Future<Paginated<StockBalanceEntity>> _fetchStockBalancePageForItemCodes({
    required Set<String> itemCodes,
    required int offset,
    required int limit,
  }) async {
    final List<String> codes = itemCodes
        .map((String value) => value.trim())
        .where((String value) => value.isNotEmpty)
        .toList(growable: false);
    if (codes.isEmpty) {
      return Paginated<StockBalanceEntity>(
        items: const <StockBalanceEntity>[],
        hasMore: false,
        nextOffset: offset,
      );
    }

    final Map<String, dynamic> json = await _getWithFieldFallback(
      path: ApiConstants.stockBalancePath,
      fields: ApiConstants.stockBalanceFields,
      queryParameters: <String, dynamic>{
        'filters': jsonEncode(<List<dynamic>>[
          <dynamic>['Bin', 'item_code', 'in', codes],
        ]),
        'order_by': 'modified desc',
        'limit_start': offset,
        'limit_page_length': limit,
      },
    );

    final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
    final List<Map<String, dynamic>> rows = raw
        .whereType<Map<String, dynamic>>()
        .toList(growable: false);
    final Map<String, String> itemNameMap = await _fetchItemNameMap(rows);

    final List<StockBalanceEntity> items = rows
        .map((Map<String, dynamic> row) => _mapStockBalance(row, itemNameMap))
        .toList(growable: false);

    return Paginated<StockBalanceEntity>(
      items: items,
      hasMore: items.length == limit,
      nextOffset: offset + items.length,
    );
  }

  Future<Paginated<StockBalanceEntity>> _fetchStockBalancePageForWarehouse({
    required String warehouse,
    required int offset,
    required int limit,
  }) async {
    final String normalizedWarehouse = warehouse.trim();
    if (normalizedWarehouse.isEmpty) {
      return Paginated<StockBalanceEntity>(
        items: const <StockBalanceEntity>[],
        hasMore: false,
        nextOffset: offset,
      );
    }

    final Map<String, dynamic> json = await _getWithFieldFallback(
      path: ApiConstants.stockBalancePath,
      fields: ApiConstants.stockBalanceFields,
      queryParameters: <String, dynamic>{
        'filters': jsonEncode(<List<dynamic>>[
          <dynamic>['Bin', 'warehouse', '=', normalizedWarehouse],
        ]),
        'order_by': 'modified desc',
        'limit_start': offset,
        'limit_page_length': limit,
      },
    );

    final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
    final List<Map<String, dynamic>> rows = raw
        .whereType<Map<String, dynamic>>()
        .toList(growable: false);
    final Map<String, String> itemNameMap = await _fetchItemNameMap(rows);

    final List<StockBalanceEntity> items = rows
        .map((Map<String, dynamic> row) => _mapStockBalance(row, itemNameMap))
        .toList(growable: false);

    return Paginated<StockBalanceEntity>(
      items: items,
      hasMore: items.length == limit,
      nextOffset: offset + items.length,
    );
  }

  Future<Paginated<StockBalanceEntity>>
  _fetchStockBalancePageForItemCodesInWarehouse({
    required Set<String> itemCodes,
    required String warehouse,
    required int offset,
    required int limit,
  }) async {
    final List<String> codes = itemCodes
        .map((String value) => value.trim())
        .where((String value) => value.isNotEmpty)
        .toList(growable: false);
    final String normalizedWarehouse = warehouse.trim();
    if (codes.isEmpty || normalizedWarehouse.isEmpty) {
      return Paginated<StockBalanceEntity>(
        items: const <StockBalanceEntity>[],
        hasMore: false,
        nextOffset: offset,
      );
    }

    final Map<String, dynamic> json = await _getWithFieldFallback(
      path: ApiConstants.stockBalancePath,
      fields: ApiConstants.stockBalanceFields,
      queryParameters: <String, dynamic>{
        'filters': jsonEncode(<List<dynamic>>[
          <dynamic>['Bin', 'item_code', 'in', codes],
          <dynamic>['Bin', 'warehouse', '=', normalizedWarehouse],
        ]),
        'order_by': 'modified desc',
        'limit_start': offset,
        'limit_page_length': limit,
      },
    );

    final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
    final List<Map<String, dynamic>> rows = raw
        .whereType<Map<String, dynamic>>()
        .toList(growable: false);
    final Map<String, String> itemNameMap = await _fetchItemNameMap(rows);

    final List<StockBalanceEntity> items = rows
        .map((Map<String, dynamic> row) => _mapStockBalance(row, itemNameMap))
        .toList(growable: false);

    return Paginated<StockBalanceEntity>(
      items: items,
      hasMore: items.length == limit,
      nextOffset: offset + items.length,
    );
  }

  Future<List<String>> fetchWarehouseOptions() async {
    try {
      final List<String> leafWarehouses = await _fetchAllNameOptions(
        endpoint: ApiConstants.warehousePath,
        filters: const <List<dynamic>>[
          <dynamic>['Warehouse', 'is_group', '=', 0],
        ],
      );
      if (leafWarehouses.isNotEmpty) {
        return leafWarehouses;
      }

      final List<String> all = await _fetchAllNameOptions(
        endpoint: ApiConstants.warehousePath,
      );
      final List<String> filtered = all
          .where(
            (String name) =>
                !name.trim().toLowerCase().startsWith('all warehouses'),
          )
          .toList(growable: false);

      if (filtered.isNotEmpty) {
        return filtered;
      }

      throw const ValidationFailure(
        message:
            'No selectable warehouse found. Please create a leaf Warehouse (is_group = 0).',
      );
    } catch (error) {
      final Failure failure = _toFailure(error);
      if (failure is UnauthorizedFailure || failure is ForbiddenFailure) {
        throw const ForbiddenFailure(
          message:
              'Warehouse dropdown needs Read/Select permission on Warehouse Doctype.',
        );
      }
      throw failure;
    }
  }

  Future<List<String>> fetchUomOptions() async {
    return _fetchAllNameOptions(endpoint: ApiConstants.uomPath);
  }

  Future<Failure?> createStockBalance({
    String? stockBalanceId,
    required String itemCode,
    required String warehouse,
    required double actualQty,
    String? uom,
    double? valuationRate,
  }) async {
    final String normalizedItemCode = itemCode.trim();
    final String normalizedWarehouse = warehouse.trim();
    final String normalizedUom = (uom ?? '').trim();
    final bool isGroupWarehouse = await _isGroupWarehouse(normalizedWarehouse);
    if (isGroupWarehouse) {
      return const ValidationFailure(
        message:
            'Group warehouse is not allowed for transactions. Please choose a leaf warehouse.',
      );
    }
    try {
      final String id = (stockBalanceId ?? '').trim();
      final Map<String, dynamic> payload = <String, dynamic>{
        if (id.isNotEmpty) 'name': id,
        'item_code': normalizedItemCode,
        'warehouse': normalizedWarehouse,
        'actual_qty': actualQty,
        if (normalizedUom.isNotEmpty) 'stock_uom': normalizedUom,
      };

      await _apiClient.post(ApiConstants.stockBalancePath, data: payload);
      await loadStockBalances();
      return null;
    } catch (error) {
      final Failure failure = _toFailure(error);
      if (failure is ForbiddenFailure) {
        try {
          final double? resolvedValuationRate =
              await _resolveValuationRateForFallback(
                itemCode: normalizedItemCode,
                fallbackValuationRate: valuationRate,
              );
          if (resolvedValuationRate == null || resolvedValuationRate <= 0) {
            return const ValidationFailure(
              message: 'Valuation Rate must be greater than 0 for this item.',
            );
          }
          await _setQtyViaStockReconciliation(
            itemCode: normalizedItemCode,
            warehouse: normalizedWarehouse,
            actualQty: actualQty,
            uom: normalizedUom,
            valuationRate: resolvedValuationRate,
          );
          await loadStockBalances();
          return null;
        } catch (fallbackError) {
          return _toFailure(fallbackError);
        }
      }
      return failure;
    }
  }

  Future<Failure?> updateStockBalance({
    required String id,
    required String itemCode,
    required String warehouse,
    required double actualQty,
    String? uom,
    double? valuationRate,
  }) async {
    final String normalizedItemCode = itemCode.trim();
    final String normalizedWarehouse = warehouse.trim();
    final String normalizedUom = (uom ?? '').trim();
    final bool isGroupWarehouse = await _isGroupWarehouse(normalizedWarehouse);
    if (isGroupWarehouse) {
      return const ValidationFailure(
        message:
            'Group warehouse is not allowed for transactions. Please choose a leaf warehouse.',
      );
    }
    try {
      final Map<String, dynamic> payload = <String, dynamic>{
        'actual_qty': actualQty,
        if (normalizedUom.isNotEmpty) 'stock_uom': normalizedUom,
      };

      await _apiClient.put(
        '${ApiConstants.stockBalancePath}/${Uri.encodeComponent(id)}',
        data: payload,
      );
      await loadStockBalances();
      return null;
    } catch (error) {
      final Failure failure = _toFailure(error);
      if (failure is ForbiddenFailure) {
        try {
          final double? resolvedValuationRate =
              await _resolveValuationRateForFallback(
                itemCode: normalizedItemCode,
                fallbackValuationRate: valuationRate,
              );
          if (resolvedValuationRate == null || resolvedValuationRate <= 0) {
            return const ValidationFailure(
              message: 'Valuation Rate must be greater than 0 for this item.',
            );
          }
          await _setQtyViaStockReconciliation(
            itemCode: normalizedItemCode,
            warehouse: normalizedWarehouse,
            actualQty: actualQty,
            uom: normalizedUom,
            valuationRate: resolvedValuationRate,
          );
          await loadStockBalances();
          return null;
        } catch (fallbackError) {
          return _toFailure(fallbackError);
        }
      }
      return failure;
    }
  }

  Future<Failure?> deleteStockBalance({
    required String id,
    required String itemCode,
    required String warehouse,
    String? uom,
    double? valuationRate,
  }) async {
    final String normalizedItemCode = itemCode.trim();
    final String normalizedWarehouse = warehouse.trim();
    final String normalizedUom = (uom ?? '').trim();
    try {
      await _apiClient.delete(
        '${ApiConstants.stockBalancePath}/${Uri.encodeComponent(id)}',
      );
      await loadStockBalances();
      return null;
    } catch (error) {
      final Failure failure = _toFailure(error);
      if (failure is ForbiddenFailure) {
        try {
          final double? resolvedValuationRate =
              await _resolveValuationRateForFallback(
                itemCode: normalizedItemCode,
                fallbackValuationRate: valuationRate,
              );
          if (resolvedValuationRate == null || resolvedValuationRate <= 0) {
            return const ValidationFailure(
              message: 'Valuation Rate must be greater than 0 for this item.',
            );
          }
          await _setQtyViaStockReconciliation(
            itemCode: normalizedItemCode,
            warehouse: normalizedWarehouse,
            actualQty: 0,
            uom: normalizedUom,
            valuationRate: resolvedValuationRate,
          );
          await loadStockBalances();
          return null;
        } catch (fallbackError) {
          return _toFailure(fallbackError);
        }
      }
      return failure;
    }
  }

  Future<Map<String, dynamic>> _getWithFieldFallback({
    required String path,
    required List<String> fields,
    Map<String, dynamic>? queryParameters,
  }) async {
    final List<String> activeFields = List<String>.from(fields);
    String? orderBy = (queryParameters?['order_by'] as String?)?.trim();

    while (true) {
      final Map<String, dynamic> params = <String, dynamic>{
        ...?queryParameters,
        'fields': jsonEncode(activeFields),
        if (orderBy != null && orderBy.isNotEmpty) 'order_by': orderBy,
      };
      try {
        return await _apiClient.get(path, queryParameters: params);
      } on DioException catch (error) {
        final String? blockedField = _extractBlockedField(error);
        if (blockedField == null) {
          rethrow;
        }
        if (activeFields.remove(blockedField)) {
          continue;
        }
        if (orderBy != null &&
            orderBy.isNotEmpty &&
            orderBy.toLowerCase().contains(blockedField.toLowerCase())) {
          orderBy = 'modified desc';
          continue;
        }
        rethrow;
      }
    }
  }

  Future<Map<String, String>> _fetchItemNameMap(
    List<Map<String, dynamic>> rows,
  ) async {
    final Set<String> codes = rows
        .map(
          (Map<String, dynamic> row) =>
              (row['item_code'] as String? ?? '').trim(),
        )
        .where((String value) => value.isNotEmpty)
        .toSet();
    if (codes.isEmpty) {
      return const <String, String>{};
    }

    final Map<String, String> names = <String, String>{};
    final List<String> codeList = codes.toList(growable: false);
    const int chunkSize = 50;
    for (int start = 0; start < codeList.length; start += chunkSize) {
      final int end = (start + chunkSize) > codeList.length
          ? codeList.length
          : (start + chunkSize);
      final List<String> chunk = codeList.sublist(start, end);

      try {
        final Map<String, dynamic> byItemCode = await _getWithFieldFallback(
          path: ApiConstants.itemPath,
          fields: const <String>['name', 'item_code', 'item_name'],
          queryParameters: <String, dynamic>{
            'filters': jsonEncode(<List<dynamic>>[
              <dynamic>['Item', 'item_code', 'in', chunk],
            ]),
            'limit_page_length': chunk.length,
          },
        );
        _collectItemNames(
          source: byItemCode,
          target: names,
          preferKey: 'item_code',
        );
      } catch (_) {
        final Map<String, dynamic> byName = await _getWithFieldFallback(
          path: ApiConstants.itemPath,
          fields: const <String>['name', 'item_name'],
          queryParameters: <String, dynamic>{
            'filters': jsonEncode(<List<dynamic>>[
              <dynamic>['Item', 'name', 'in', chunk],
            ]),
            'limit_page_length': chunk.length,
          },
        );
        _collectItemNames(source: byName, target: names, preferKey: 'name');
      }
    }

    return names;
  }

  void _collectItemNames({
    required Map<String, dynamic> source,
    required Map<String, String> target,
    required String preferKey,
  }) {
    final List<dynamic> raw = (source['data'] as List<dynamic>?) ?? <dynamic>[];
    for (final Map<String, dynamic> row
        in raw.whereType<Map<String, dynamic>>()) {
      final String key = (row[preferKey] as String? ?? '').trim();
      final String fallback = (row['name'] as String? ?? '').trim();
      final String itemName = (row['item_name'] as String? ?? '').trim();
      final String mapped = itemName.isNotEmpty ? itemName : fallback;
      if (key.isNotEmpty && mapped.isNotEmpty) {
        target[key] = mapped;
      }
      if (fallback.isNotEmpty && mapped.isNotEmpty) {
        target[fallback] = mapped;
      }
    }
  }

  Future<List<String>> _fetchAllNameOptions({
    required String endpoint,
    String orderBy = 'name asc',
    List<List<dynamic>>? filters,
  }) async {
    const int pageSize = 200;
    int offset = 0;
    final Set<String> values = <String>{};

    while (true) {
      final Map<String, dynamic> json = await _getWithFieldFallback(
        path: endpoint,
        fields: const <String>['name'],
        queryParameters: <String, dynamic>{
          'order_by': orderBy,
          'limit_start': offset,
          'limit_page_length': pageSize,
          if (filters != null && filters.isNotEmpty)
            'filters': jsonEncode(filters),
        },
      );

      final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
      final List<String> batch = raw
          .whereType<Map<String, dynamic>>()
          .map(
            (Map<String, dynamic> row) => (row['name'] as String? ?? '').trim(),
          )
          .where((String value) => value.isNotEmpty)
          .toList(growable: false);
      values.addAll(batch);

      if (batch.length < pageSize) {
        break;
      }
      offset += pageSize;
    }

    final List<String> result = values.toList(growable: false);
    result.sort(
      (String a, String b) => a.toLowerCase().compareTo(b.toLowerCase()),
    );
    return result;
  }

  Future<Set<String>> _findExactItemCodes(String query) async {
    final String normalized = query.trim();
    if (normalized.isEmpty) {
      return <String>{};
    }

    final String lowered = normalized.toLowerCase();
    final String normalizedKey = _normalizeLooseIdentifier(normalized);
    final Set<String> itemCodes = <String>{};

    for (final StockBalanceEntity item in state.stockBalances) {
      final String itemCode = item.itemCode.trim();
      if (itemCode.isEmpty) {
        continue;
      }
      final String itemCodeLower = itemCode.toLowerCase();
      final String looseItemCode = _normalizeLooseIdentifier(itemCode);
      if (itemCodeLower == lowered ||
          (normalizedKey.isNotEmpty &&
              looseItemCode.isNotEmpty &&
              looseItemCode == normalizedKey)) {
        itemCodes.add(itemCode);
      }
    }
    if (itemCodes.isNotEmpty) {
      return itemCodes;
    }

    final Set<String> searchLinkCodes = await _findExactItemCodesViaSearchLink(
      normalized,
      lowered,
      normalizedKey,
    );
    if (searchLinkCodes.isNotEmpty) {
      return searchLinkCodes;
    }

    return itemCodes;
  }

  Future<Set<String>> _findExactItemCodesViaSearchLink(
    String normalized,
    String lowered,
    String normalizedKey,
  ) async {
    final String? itemId = await _findItemIdViaSearchLink(
      normalized,
      lowered,
      normalizedKey,
    );
    if (itemId == null) {
      return <String>{};
    }
    return _fetchItemCodeCandidatesForIds(<String>{itemId});
  }

  Future<String?> _findItemIdViaSearchLink(
    String normalized,
    String lowered,
    String normalizedKey,
  ) async {
    final List<String> variants = _buildExactLookupVariants(normalized);
    for (final _SearchLinkAttempt attempt in _buildSearchLinkAttempts()) {
      for (final String candidate in variants) {
        try {
          final Map<String, dynamic> json = await _apiClient.get(
            _searchLinkPath,
            queryParameters: <String, dynamic>{
              'doctype': 'Item',
              'txt': candidate,
              'page_length': 10,
              'reference_doctype': attempt.referenceDoctype,
              'ignore_user_permissions': 0,
              if (attempt.query != null) 'query': attempt.query,
            },
          );
          final _SearchLinkItemKeys keys = _parseSearchLinkItemKeys(json);
          final String? itemId = await _resolveSearchLinkItemId(
            keys,
            lowered,
            normalizedKey,
          );
          if (itemId != null) {
            return itemId;
          }
        } catch (_) {
          continue;
        }
      }
    }
    return null;
  }

  Future<String?> _resolveSearchLinkItemId(
    _SearchLinkItemKeys keys,
    String lowered,
    String normalizedKey,
  ) async {
    if (keys.names.isNotEmpty) {
      final String? itemId = await _fetchSingleResolvedItemIdByField(
        fieldName: 'name',
        values: keys.names,
        lowered: lowered,
        normalizedKey: normalizedKey,
      );
      if (itemId != null) {
        return itemId;
      }
    }
    if (keys.itemCodes.isNotEmpty) {
      final String? itemId = await _fetchSingleResolvedItemIdByField(
        fieldName: 'item_code',
        values: keys.itemCodes,
        lowered: lowered,
        normalizedKey: normalizedKey,
      );
      if (itemId != null) {
        return itemId;
      }
    }
    return null;
  }

  Future<String?> _fetchSingleResolvedItemIdByField({
    required String fieldName,
    required Set<String> values,
    required String lowered,
    required String normalizedKey,
  }) async {
    if (values.isEmpty) {
      return null;
    }

    final List<String> valueList = values.toList(growable: false);
    const int chunkSize = 50;
    for (int index = 0; index < valueList.length; index += chunkSize) {
      final List<String> chunk = valueList
          .skip(index)
          .take(chunkSize)
          .toList(growable: false);
      try {
        final Map<String, dynamic> json = await _apiClient.get(
          ApiConstants.itemPath,
          queryParameters: <String, dynamic>{
            'fields': jsonEncode(<String>['name', 'item_code']),
            'filters': jsonEncode(<List<dynamic>>[
              <dynamic>['Item', fieldName, 'in', chunk],
            ]),
            'order_by': 'modified desc',
            'limit_page_length': chunk.length,
          },
        );
        final List<Map<String, dynamic>> rows =
            ((json['data'] as List<dynamic>?) ?? const <dynamic>[])
                .whereType<Map<String, dynamic>>()
                .toList(growable: false);
        if (rows.length == 1) {
          final String id = (rows.first['name'] as String? ?? '').trim();
          if (id.isNotEmpty) {
            return id;
          }
        }
        final String? itemId = _pickExactItemIdFromRows(
          rows,
          lowered,
          normalizedKey,
        );
        if (itemId != null) {
          return itemId;
        }
      } catch (_) {
        continue;
      }
    }
    return null;
  }

  String? _pickExactItemIdFromRows(
    List<Map<String, dynamic>> rows,
    String lowered,
    String normalizedKey,
  ) {
    for (final Map<String, dynamic> row in rows) {
      final String name = (row['name'] as String? ?? '').trim();
      final String itemCode = (row['item_code'] as String? ?? '').trim();
      final String normalizedItemCode = _normalizeLooseIdentifier(itemCode);
      if (name.toLowerCase() == lowered ||
          itemCode.toLowerCase() == lowered ||
          (normalizedKey.isNotEmpty &&
              normalizedItemCode.isNotEmpty &&
              normalizedItemCode == normalizedKey)) {
        if (name.isNotEmpty) {
          return name;
        }
        if (itemCode.isNotEmpty) {
          return itemCode;
        }
      }
    }
    return null;
  }

  Future<Set<String>> _fetchItemCodeCandidatesForIds(Set<String> itemIds) async {
    final Set<String> itemCodes = <String>{};
    if (itemIds.isEmpty) {
      return itemCodes;
    }

    final List<String> idList = itemIds.toList(growable: false);
    const int chunkSize = 50;
    for (int index = 0; index < idList.length; index += chunkSize) {
      final List<String> chunk = idList
          .skip(index)
          .take(chunkSize)
          .toList(growable: false);
      try {
        final Map<String, dynamic> json = await _apiClient.get(
          ApiConstants.itemPath,
          queryParameters: <String, dynamic>{
            'fields': jsonEncode(<String>['name', 'item_code']),
            'filters': jsonEncode(<List<dynamic>>[
              <dynamic>['Item', 'name', 'in', chunk],
            ]),
            'order_by': 'modified desc',
            'limit_page_length': chunk.length,
          },
        );
        final List<Map<String, dynamic>> rows =
            ((json['data'] as List<dynamic>?) ?? const <dynamic>[])
                .whereType<Map<String, dynamic>>()
                .toList(growable: false);
        for (final Map<String, dynamic> row in rows) {
          itemCodes.addAll(_itemCodeCandidatesFromRow(row));
        }
      } catch (_) {
        continue;
      }
    }
    return itemCodes;
  }

  Future<List<Map<String, dynamic>>> _fetchFirstStockRowsByItemCodes(
    List<String> candidates,
  ) async {
    final Map<String, dynamic> json = await _getWithFieldFallback(
      path: ApiConstants.stockBalancePath,
      fields: ApiConstants.stockBalanceFields,
      queryParameters: <String, dynamic>{
        'filters': jsonEncode(<List<dynamic>>[
          <dynamic>['Bin', 'item_code', 'in', candidates],
        ]),
        'order_by': 'modified desc',
        'limit_page_length': 1,
      },
    );
    final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
    return raw.whereType<Map<String, dynamic>>().toList(growable: false);
  }

  Future<List<Map<String, dynamic>>> _fetchFirstStockRowsByItemCodesInWarehouse(
    List<String> candidates, {
    required String warehouse,
  }) async {
    final String normalizedWarehouse = warehouse.trim();
    if (candidates.isEmpty || normalizedWarehouse.isEmpty) {
      return const <Map<String, dynamic>>[];
    }

    final Map<String, dynamic> json = await _getWithFieldFallback(
      path: ApiConstants.stockBalancePath,
      fields: ApiConstants.stockBalanceFields,
      queryParameters: <String, dynamic>{
        'filters': jsonEncode(<List<dynamic>>[
          <dynamic>['Bin', 'item_code', 'in', candidates],
          <dynamic>['Bin', 'warehouse', '=', normalizedWarehouse],
        ]),
        'order_by': 'modified desc',
        'limit_page_length': 1,
      },
    );
    final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
    return raw.whereType<Map<String, dynamic>>().toList(growable: false);
  }

  List<String> _buildExactLookupVariants(String search) {
    final String raw = search.trim();
    final String normalized = _normalizeLooseIdentifier(search);
    if (raw.isEmpty) {
      return const <String>[];
    }
    final List<String> variants = <String>[raw];
    if (normalized.isNotEmpty &&
        normalized.toLowerCase() != raw.toLowerCase()) {
      variants.add(normalized);
    }
    return variants;
  }

  List<_SearchLinkAttempt> _buildSearchLinkAttempts() {
    return const <_SearchLinkAttempt>[
      _SearchLinkAttempt(
        referenceDoctype: 'Item',
        query: 'erpnext.controllers.queries.item_query',
      ),
      _SearchLinkAttempt(
        referenceDoctype: 'Sales Invoice',
        query: 'erpnext.controllers.queries.item_query',
      ),
      _SearchLinkAttempt(
        referenceDoctype: 'Purchase Invoice',
        query: 'erpnext.controllers.queries.item_query',
      ),
    ];
  }

  _SearchLinkItemKeys _parseSearchLinkItemKeys(Map<String, dynamic> json) {
    final dynamic root =
        json['message'] ?? json['results'] ?? json['data'] ?? <dynamic>[];
    final List<dynamic> raw = root is List ? root : <dynamic>[];
    final Set<String> names = <String>{};
    final Set<String> itemCodes = <String>{};

    for (final dynamic row in raw) {
      if (row is Map<String, dynamic>) {
        final String primary = _cleanSearchLinkText(
          row['value'] as String? ?? row['name'] as String?,
        );
        final String itemCode = _cleanSearchLinkText(
          row['item_code'] as String? ?? primary,
        );
        if (primary.isNotEmpty) {
          names.add(primary);
        }
        if (itemCode.isNotEmpty) {
          itemCodes.add(itemCode);
        }
        continue;
      }

      if (row is List && row.isNotEmpty) {
        final String primary = _cleanSearchLinkText('${row.first}');
        if (primary.isNotEmpty) {
          names.add(primary);
          itemCodes.add(primary);
        }
        for (final dynamic cell in row.skip(1)) {
          final String candidate = _cleanSearchLinkText('$cell');
          if (_looksLikeSearchLinkIdentifier(candidate)) {
            itemCodes.add(candidate);
          }
        }
      }
    }

    return _SearchLinkItemKeys(names: names, itemCodes: itemCodes);
  }

  String _cleanSearchLinkText(String? value) {
    return (value ?? '')
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll('&nbsp;', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  bool _looksLikeSearchLinkIdentifier(String value) {
    if (value.isEmpty || value.contains(',')) {
      return false;
    }
    return RegExp(r'[0-9]').hasMatch(value) || RegExp(r'[-_/]').hasMatch(value);
  }

  bool _shouldTryExactIdentifierSearch(String search) {
    final String normalized = search.trim();
    if (normalized.length < 4) {
      return false;
    }
    if (normalized.contains(RegExp(r'\s'))) {
      return false;
    }
    return RegExp(r'[0-9]').hasMatch(normalized) ||
        RegExp(r'[-_/]').hasMatch(normalized);
  }

  String _normalizeLooseIdentifier(String? value) {
    final String normalized = (value ?? '').trim().toLowerCase();
    if (normalized.isEmpty) {
      return '';
    }
    return normalized.replaceAll(RegExp(r'[\s\-_\/]+'), '');
  }

  Set<String> _itemCodeCandidatesFromRow(Map<String, dynamic> row) {
    final String name = (row['name'] as String? ?? '').trim();
    final String itemCode = (row['item_code'] as String? ?? '').trim();
    return <String>{name, itemCode}
      ..removeWhere((String value) => value.trim().isEmpty);
  }

  Future<bool> _isGroupWarehouse(String warehouse) async {
    final String normalized = warehouse.trim();
    if (normalized.isEmpty) {
      return false;
    }
    try {
      final Map<String, dynamic> json = await _getWithFieldFallback(
        path:
            '${ApiConstants.warehousePath}/${Uri.encodeComponent(normalized)}',
        fields: const <String>['name', 'is_group'],
      );
      final Map<String, dynamic> data =
          (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
      return _toBool(data['is_group']);
    } catch (_) {
      return normalized.toLowerCase().startsWith('all warehouses');
    }
  }

  Future<void> _setQtyViaStockReconciliation({
    required String itemCode,
    required String warehouse,
    required double actualQty,
    required double valuationRate,
    String? uom,
  }) async {
    final String normalizedUom = (uom ?? '').trim();
    final Map<String, dynamic> payload = <String, dynamic>{
      'purpose': 'Stock Reconciliation',
      'posting_date': _todayIsoDate(),
      'set_posting_time': 1,
      'items': <Map<String, dynamic>>[
        <String, dynamic>{
          'item_code': itemCode,
          'warehouse': warehouse,
          'qty': actualQty,
          'valuation_rate': valuationRate,
          if (normalizedUom.isNotEmpty) 'uom': normalizedUom,
        },
      ],
    };

    final Map<String, dynamic> created = await _apiClient.post(
      ApiConstants.stockReconciliationPath,
      data: payload,
    );

    final Map<String, dynamic> data =
        (created['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final String name = (data['name'] as String? ?? '').trim();
    if (name.isEmpty) {
      return;
    }
    await _submitStockReconciliation(name);
  }

  Future<void> _submitStockReconciliation(String name) async {
    for (int attempt = 0; attempt < 3; attempt++) {
      final Map<String, dynamic> doc = await _fetchReconciliationDoc(name);
      try {
        await _postSubmitDoc(doc);
        return;
      } on DioException catch (error) {
        if (_isStaleDocumentError(error) && attempt < 2) {
          continue;
        }
        rethrow;
      }
    }
  }

  Future<Map<String, dynamic>> _fetchReconciliationDoc(String name) async {
    final Map<String, dynamic> json = await _apiClient.get(
      '${ApiConstants.stockReconciliationPath}/${Uri.encodeComponent(name)}',
    );
    return (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
  }

  Future<void> _postSubmitDoc(Map<String, dynamic> doc) async {
    try {
      await _apiClient.postRaw(
        '/api/method/frappe.client.submit',
        data: <String, dynamic>{'doc': doc},
      );
    } on DioException {
      await _apiClient.postRaw(
        '/api/method/frappe.client.submit',
        data: <String, dynamic>{'doc': jsonEncode(doc)},
      );
    }
  }

  bool _isStaleDocumentError(DioException error) {
    final String payload = <String>[
      error.message ?? '',
      _toText(error.response?.data),
    ].join(' ').toLowerCase();
    return payload.contains(
      'document has been modified after you have opened it',
    );
  }

  String _todayIsoDate() {
    final DateTime now = DateTime.now();
    final String month = now.month.toString().padLeft(2, '0');
    final String day = now.day.toString().padLeft(2, '0');
    return '${now.year}-$month-$day';
  }

  Future<double?> _resolveValuationRateForFallback({
    required String itemCode,
    double? fallbackValuationRate,
  }) async {
    if (fallbackValuationRate != null && fallbackValuationRate > 0) {
      return fallbackValuationRate;
    }

    try {
      final Map<String, dynamic> json = await _getWithFieldFallback(
        path: ApiConstants.itemPath,
        fields: const <String>['item_code', 'valuation_rate'],
        queryParameters: <String, dynamic>{
          'filters': jsonEncode(<List<dynamic>>[
            <dynamic>['Item', 'item_code', '=', itemCode],
          ]),
          'limit_page_length': 1,
        },
      );
      final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
      if (raw.isEmpty) {
        return _fetchItemPriceRate(itemCode);
      }
      final Map<String, dynamic> row = raw.first as Map<String, dynamic>;
      final double? valuationRate = _toDouble(row['valuation_rate']);
      if (valuationRate != null && valuationRate > 0) {
        return valuationRate;
      }
      return _fetchItemPriceRate(itemCode);
    } catch (_) {
      return _fetchItemPriceRate(itemCode);
    }
  }

  Future<double?> _fetchItemPriceRate(String itemCode) async {
    try {
      final Map<String, dynamic> json = await _getWithFieldFallback(
        path: ApiConstants.itemPricePath,
        fields: const <String>['item_code', 'price_list_rate', 'buying'],
        queryParameters: <String, dynamic>{
          'filters': jsonEncode(<List<dynamic>>[
            <dynamic>['Item Price', 'item_code', '=', itemCode],
            <dynamic>['Item Price', 'buying', '=', 1],
          ]),
          'order_by': 'modified desc',
          'limit_page_length': 1,
        },
      );
      final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
      if (raw.isEmpty) {
        return null;
      }
      final Map<String, dynamic> row = raw.first as Map<String, dynamic>;
      final double? rate = _toDouble(row['price_list_rate']);
      if (rate == null || rate <= 0) {
        return null;
      }
      return rate;
    } catch (_) {
      return null;
    }
  }

  StockBalanceEntity _mapStockBalance(
    Map<String, dynamic> data,
    Map<String, String> itemNameMap,
  ) {
    final String itemCode = (data['item_code'] as String? ?? '').trim();
    final String directItemName = (data['item_name'] as String? ?? '').trim();
    final String itemName = directItemName.isNotEmpty
        ? directItemName
        : (itemNameMap[itemCode] ??
              itemNameMap[(data['name'] as String? ?? '').trim()] ??
              '');

    return StockBalanceEntity(
      id: (data['name'] as String? ?? '').trim(),
      itemCode: itemCode,
      itemName: itemName,
      warehouse: (data['warehouse'] as String? ?? '').trim(),
      actualQty: _toDouble(data['actual_qty']),
      uom: (data['stock_uom'] as String? ?? '').trim(),
      valuationRate: _toDouble(data['valuation_rate']),
      creation: _toDate(data['creation']),
      modified: _toDate(data['modified']),
    );
  }

  Failure _toFailure(Object error) {
    return toUserVisibleFailure(error);
  }

  String? _extractBlockedField(DioException error) {
    final String payload = <String>[
      error.message ?? '',
      _toText(error.response?.data),
    ].join(' ');
    final RegExpMatch? match = RegExp(
      r'Field not permitted in query:\s*([a-zA-Z0-9_]+)',
      caseSensitive: false,
    ).firstMatch(payload);
    return match?.group(1);
  }

  String _toText(dynamic value) {
    if (value == null) {
      return '';
    }
    if (value is String) {
      return value;
    }
    if (value is Map) {
      return value.values.map((dynamic e) => e.toString()).join(' ');
    }
    return value.toString();
  }

  double? _toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }
    if (value is String) {
      return double.tryParse(value.trim());
    }
    return null;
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

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }
}

class _ResolvedStockPage {
  const _ResolvedStockPage({
    required this.page,
    required this.exactMatchedItemCodes,
  });

  final Paginated<StockBalanceEntity> page;
  final List<String> exactMatchedItemCodes;
}

class _SearchLinkItemKeys {
  const _SearchLinkItemKeys({
    required this.names,
    required this.itemCodes,
  });

  final Set<String> names;
  final Set<String> itemCodes;
}

class _SearchLinkAttempt {
  const _SearchLinkAttempt({
    required this.referenceDoctype,
    this.query,
  });

  final String referenceDoctype;
  final String? query;
}

class StockItemOption {
  const StockItemOption({
    required this.value,
    required this.label,
    required this.uom,
    this.valuationRate,
  });

  final String value;
  final String label;
  final String uom;
  final double? valuationRate;
}
