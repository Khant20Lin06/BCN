import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/frappe_error_message.dart';
import '../../../../core/error/exception_mapper.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/network/dio_factory.dart';
import '../../../../core/network/frappe_api_client.dart';
import '../../../../core/network/frappe_document_action_service.dart';
import '../../../../core/settings/system_settings_remote_ds.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../../core/utils/paginated.dart';
import '../../../items/data/datasources/item_batch_remote_ds.dart';
import '../../../items/data/datasources/item_uom_remote_ds.dart';
import '../../../items/data/datasources/item_lookup_remote_ds.dart';
import '../../../items/domain/entities/item_batch_option.dart';
import '../../../items/domain/entities/item_transaction_meta.dart';
import '../../../items/domain/entities/item_uom_row.dart';
import '../../domain/entities/purchase_invoice_entity.dart';
import '../state/purchase_invoices_state.dart';

final purchaseInvoicesApiClientProvider = Provider<FrappeApiClient>((Ref ref) {
  return FrappeApiClient(
    storageService: ref.watch(secureStorageServiceProvider),
    dioFactory: DioFactory(ref.watch(appLoggerProvider)),
  );
});

final purchaseInvoicesControllerProvider =
    StateNotifierProvider<PurchaseInvoicesController, PurchaseInvoicesState>((
      Ref ref,
    ) {
      return PurchaseInvoicesController(
        ref.watch(purchaseInvoicesApiClientProvider),
      );
    });

final purchaseInvoiceDetailProvider =
    FutureProvider.family<PurchaseInvoiceEntity, String>((Ref ref, String id) {
      return ref
          .watch(purchaseInvoicesControllerProvider.notifier)
          .getPurchaseInvoiceDetail(id);
    });

class PurchaseInvoicesController extends StateNotifier<PurchaseInvoicesState> {
  PurchaseInvoicesController(this._apiClient)
    : _documentActionService = FrappeDocumentActionService(_apiClient),
      _systemSettingsRemoteDataSource = SystemSettingsRemoteDataSource(_apiClient),
      _itemLookupRemoteDataSource = ItemLookupRemoteDataSource(_apiClient),
      _itemBatchRemoteDataSource = ItemBatchRemoteDataSource(_apiClient),
      _itemUomRemoteDataSource = ItemUomRemoteDataSource(_apiClient),
      super(const PurchaseInvoicesState.initial());

  final FrappeApiClient _apiClient;
  final FrappeDocumentActionService _documentActionService;
  final SystemSettingsRemoteDataSource _systemSettingsRemoteDataSource;
  final ItemLookupRemoteDataSource _itemLookupRemoteDataSource;
  final ItemBatchRemoteDataSource _itemBatchRemoteDataSource;
  final ItemUomRemoteDataSource _itemUomRemoteDataSource;
  Timer? _searchDebounce;
  static const int _pageSize = 20;
  static const int _searchScanBatchSize = 100;
  static const Duration _optionsCacheTtl = Duration(minutes: 5);
  int _nextOffset = 0;
  static _TimedCacheEntry<List<PurchaseInvoiceSupplierOption>>?
  _supplierOptionsCache;
  static _TimedCacheEntry<List<String>>? _companyOptionsCache;
  static _TimedCacheEntry<List<String>>? _currencyOptionsCache;
  static _TimedCacheEntry<List<String>>? _warehouseOptionsCache;
  static _TimedCacheEntry<List<String>>? _modeOfPaymentOptionsCache;
  static _TimedCacheEntry<List<String>>? _cashBankAccountOptionsCache;

  static void clearRuntimeCache() {
    _supplierOptionsCache = null;
    _companyOptionsCache = null;
    _currencyOptionsCache = null;
    _warehouseOptionsCache = null;
    _modeOfPaymentOptionsCache = null;
    _cashBankAccountOptionsCache = null;
    ItemBatchRemoteDataSource.clearRuntimeCache();
  }

  Future<void> loadPurchaseInvoices() async {
    _nextOffset = 0;
    state = state.copyWith(
      status: PurchaseInvoicesStatus.loading,
      hasMore: true,
      isLoadingMore: false,
      errorMessage: null,
    );

    try {
      final Paginated<PurchaseInvoiceEntity> page =
          await _fetchVisiblePurchaseInvoicePage(
            search: state.searchQuery.trim(),
            startOffset: 0,
          );
      _nextOffset = page.nextOffset;

      state = state.copyWith(
        status: page.items.isEmpty
            ? PurchaseInvoicesStatus.empty
            : PurchaseInvoicesStatus.success,
        purchaseInvoices: page.items,
        hasMore: page.hasMore,
        isLoadingMore: false,
        errorMessage: null,
      );
    } catch (error) {
      state = state.copyWith(
        status: PurchaseInvoicesStatus.error,
        hasMore: false,
        isLoadingMore: false,
        errorMessage: _toFailure(error).message,
      );
    }
  }

  Future<void> loadMorePurchaseInvoices() async {
    if (state.status == PurchaseInvoicesStatus.loading ||
        state.isLoadingMore ||
        !state.hasMore) {
      return;
    }

    state = state.copyWith(isLoadingMore: true, errorMessage: null);

    try {
      final Paginated<PurchaseInvoiceEntity> page =
          await _fetchVisiblePurchaseInvoicePage(
            search: state.searchQuery.trim(),
            startOffset: _nextOffset,
          );
      _nextOffset = page.nextOffset;

      final List<PurchaseInvoiceEntity> merged = <PurchaseInvoiceEntity>[
        ...state.purchaseInvoices,
        ...page.items,
      ];

      state = state.copyWith(
        status: merged.isEmpty
            ? PurchaseInvoicesStatus.empty
            : PurchaseInvoicesStatus.success,
        purchaseInvoices: merged,
        hasMore: page.hasMore,
        isLoadingMore: false,
        errorMessage: null,
      );
    } catch (error) {
      state = state.copyWith(
        status: state.purchaseInvoices.isEmpty
            ? PurchaseInvoicesStatus.error
            : PurchaseInvoicesStatus.success,
        isLoadingMore: false,
        errorMessage: _toFailure(error).message,
      );
    }
  }

  Future<Paginated<PurchaseInvoiceEntity>> _fetchVisiblePurchaseInvoicePage({
    required String search,
    required int startOffset,
  }) async {
    final String normalizedSearch = search.trim();
    if (normalizedSearch.isEmpty) {
      return _fetchPurchaseInvoicesPage(
        offset: startOffset,
        limit: _pageSize,
        search: null,
        includeServerSearch: false,
      );
    }

    final Paginated<PurchaseInvoiceEntity> safeServerPage =
        await _fetchPurchaseInvoicesPage(
          offset: startOffset,
          limit: _pageSize,
          search: normalizedSearch,
          includeServerSearch: true,
        );
    final List<PurchaseInvoiceEntity> safeMatches = _applyInvoiceSearch(
      safeServerPage.items,
      normalizedSearch,
    );
    if (safeMatches.isNotEmpty) {
      return Paginated<PurchaseInvoiceEntity>(
        items: safeMatches,
        hasMore: safeServerPage.hasMore,
        nextOffset: safeServerPage.nextOffset,
      );
    }

    return _fetchLocallyFilteredPurchaseInvoicePage(
      search: normalizedSearch,
      startOffset: startOffset,
    );
  }

  Future<Paginated<PurchaseInvoiceEntity>>
  _fetchLocallyFilteredPurchaseInvoicePage({
    required String search,
    required int startOffset,
  }) async {
    int offset = startOffset;
    bool hasMore = true;
    final List<PurchaseInvoiceEntity> matches = <PurchaseInvoiceEntity>[];

    while (hasMore && matches.length < _pageSize) {
      final Paginated<PurchaseInvoiceEntity> page =
          await _fetchPurchaseInvoicesPage(
            offset: offset,
            limit: _searchScanBatchSize,
            search: null,
            includeServerSearch: false,
          );
      matches.addAll(_applyInvoiceSearch(page.items, search));
      offset = page.nextOffset;
      hasMore = page.hasMore;
      if (page.items.isEmpty) {
        break;
      }
    }

    return Paginated<PurchaseInvoiceEntity>(
      items: matches,
      hasMore: hasMore,
      nextOffset: offset,
    );
  }

  void onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      state = state.copyWith(searchQuery: value.trim());
      unawaited(loadPurchaseInvoices());
    });
  }

  Future<Paginated<PurchaseInvoiceEntity>> _fetchPurchaseInvoicesPage({
    required int offset,
    required int limit,
    String? search,
    required bool includeServerSearch,
  }) async {
    final Map<String, dynamic> params = <String, dynamic>{
      'fields': jsonEncode(ApiConstants.purchaseInvoiceFields),
      'order_by': 'modified desc',
      'limit_start': offset,
      'limit_page_length': limit,
    };

    final String normalizedSearch = (search ?? '').trim();
    if (includeServerSearch && normalizedSearch.isNotEmpty) {
      params['or_filters'] = jsonEncode(<List<dynamic>>[
        <dynamic>['name', 'like', '%$normalizedSearch%'],
        <dynamic>['supplier', 'like', '%$normalizedSearch%'],
        <dynamic>['company', 'like', '%$normalizedSearch%'],
      ]);
    }

    final Map<String, dynamic> json = await _apiClient.get(
      ApiConstants.purchaseInvoicePath,
      queryParameters: params,
    );

    final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
    final List<PurchaseInvoiceEntity> items = raw
        .whereType<Map<String, dynamic>>()
        .map(_mapPurchaseInvoice)
        .toList(growable: false);
    return Paginated<PurchaseInvoiceEntity>(
      items: items,
      hasMore: items.length == limit,
      nextOffset: offset + items.length,
    );
  }

  List<PurchaseInvoiceEntity> _applyInvoiceSearch(
    List<PurchaseInvoiceEntity> invoices,
    String search,
  ) {
    final String normalizedSearch = search.trim().toLowerCase();
    if (normalizedSearch.isEmpty) {
      return invoices;
    }

    return invoices.where((PurchaseInvoiceEntity invoice) {
      return invoice.id.toLowerCase().contains(normalizedSearch) ||
          invoice.supplier.toLowerCase().contains(normalizedSearch) ||
          invoice.company.toLowerCase().contains(normalizedSearch) ||
          invoice.statusLabel.toLowerCase().contains(normalizedSearch);
    }).toList(growable: false);
  }

  Future<PurchaseInvoiceEntity> getPurchaseInvoiceDetail(String id) async {
    final Map<String, dynamic> json = await _apiClient.get(
      '${ApiConstants.purchaseInvoicePath}/${Uri.encodeComponent(id)}',
    );

    final Map<String, dynamic> data =
        (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    return _mapPurchaseInvoice(data);
  }

  Future<List<PurchaseInvoiceSupplierOption>> fetchSupplierOptions() async {
    return fetchInitialSupplierOptions();
  }

  Future<List<PurchaseInvoiceSupplierOption>> fetchInitialSupplierOptions({
    int limit = 20,
  }) async {
    final List<PurchaseInvoiceSupplierOption>? cached = _freshSupplierCache(
      _supplierOptionsCache,
    );
    if (cached != null && cached.length >= limit) {
      return cached.take(limit).toList(growable: false);
    }

    final List<PurchaseInvoiceSupplierOption> values = await _fetchSupplierOptions(
      orderBy: 'supplier_name asc, name asc',
      limit: limit,
    );
    _supplierOptionsCache =
        _TimedCacheEntry<List<PurchaseInvoiceSupplierOption>>(
          List<PurchaseInvoiceSupplierOption>.unmodifiable(values),
        );
    return values;
  }

  Future<List<PurchaseInvoiceSupplierOption>> searchSupplierOptions({
    String query = '',
    int limit = 20,
  }) async {
    final String normalizedQuery = query.trim();
    if (normalizedQuery.isEmpty) {
      return fetchInitialSupplierOptions(limit: limit);
    }

    return _fetchSupplierOptions(
      orderBy: 'supplier_name asc, name asc',
      limit: limit,
      query: normalizedQuery,
    );
  }

  Future<List<String>> fetchCompanyOptions() async {
    final List<String>? cached = _freshStringCache(_companyOptionsCache);
    if (cached != null) {
      return cached;
    }

    final List<String> values = await _fetchAllFieldOptions(
      endpoint: ApiConstants.companyPath,
      fieldName: 'name',
      orderBy: 'name asc',
    );
    _companyOptionsCache = _TimedCacheEntry<List<String>>(
      List<String>.unmodifiable(values),
    );
    return values;
  }

  Future<List<String>> fetchCurrencyOptions() async {
    final List<String>? cached = _freshStringCache(_currencyOptionsCache);
    if (cached != null) {
      return cached;
    }

    try {
      final List<String> values = await _fetchAllFieldOptions(
        endpoint: ApiConstants.currencyPath,
        fieldName: 'name',
        orderBy: 'name asc',
        filters: const <List<dynamic>>[
          <dynamic>['Currency', 'enabled', '=', 1],
        ],
      );
      _currencyOptionsCache = _TimedCacheEntry<List<String>>(
        List<String>.unmodifiable(values),
      );
      return values;
    } catch (_) {
      final List<String> values = await _fetchAllFieldOptions(
        endpoint: ApiConstants.currencyPath,
        fieldName: 'name',
        orderBy: 'name asc',
      );
      _currencyOptionsCache = _TimedCacheEntry<List<String>>(
        List<String>.unmodifiable(values),
      );
      return values;
    }
  }

  Future<List<String>> fetchWarehouseOptions() async {
    final List<String>? cached = _freshStringCache(_warehouseOptionsCache);
    if (cached != null) {
      return cached;
    }

    try {
      final List<String> leaf = await _fetchAllFieldOptions(
        endpoint: ApiConstants.warehousePath,
        fieldName: 'name',
        orderBy: 'name asc',
        filters: const <List<dynamic>>[
          <dynamic>['Warehouse', 'is_group', '=', 0],
        ],
      );
      if (leaf.isNotEmpty) {
        _warehouseOptionsCache = _TimedCacheEntry<List<String>>(
          List<String>.unmodifiable(leaf),
        );
        return leaf;
      }
    } catch (_) {
      // Fall through to full list.
    }

    final List<String> all = await _fetchAllFieldOptions(
      endpoint: ApiConstants.warehousePath,
      fieldName: 'name',
      orderBy: 'name asc',
    );
    final List<String> values = all
        .where(
          (String value) =>
              !value.trim().toLowerCase().startsWith('all warehouses'),
        )
        .toList(growable: false);
    _warehouseOptionsCache = _TimedCacheEntry<List<String>>(
      List<String>.unmodifiable(values),
    );
    return values;
  }

  Future<List<String>> fetchModeOfPaymentOptions() async {
    final List<String>? cached = _freshStringCache(_modeOfPaymentOptionsCache);
    if (cached != null) {
      return cached;
    }

    try {
      final List<String> values = await _fetchAllFieldOptions(
        endpoint: ApiConstants.modeOfPaymentPath,
        fieldName: 'name',
        orderBy: 'name asc',
        filters: const <List<dynamic>>[
          <dynamic>['Mode of Payment', 'enabled', '=', 1],
        ],
      );
      _modeOfPaymentOptionsCache = _TimedCacheEntry<List<String>>(
        List<String>.unmodifiable(values),
      );
      return values;
    } catch (_) {
      final List<String> values = await _fetchAllFieldOptions(
        endpoint: ApiConstants.modeOfPaymentPath,
        fieldName: 'name',
        orderBy: 'name asc',
      );
      _modeOfPaymentOptionsCache = _TimedCacheEntry<List<String>>(
        List<String>.unmodifiable(values),
      );
      return values;
    }
  }

  Future<List<String>> fetchCashBankAccountOptions() async {
    final List<String>? cached = _freshStringCache(
      _cashBankAccountOptionsCache,
    );
    if (cached != null) {
      return cached;
    }

    List<String> values = const <String>[];
    try {
      values = await _fetchAllFieldOptions(
        endpoint: ApiConstants.accountPath,
        fieldName: 'name',
        orderBy: 'name asc',
        filters: const <List<dynamic>>[
          <dynamic>['Account', 'is_group', '=', 0],
          <dynamic>['Account', 'disabled', '=', 0],
        ],
      );
    } catch (_) {
      values = await _fetchAllFieldOptions(
        endpoint: ApiConstants.accountPath,
        fieldName: 'name',
        orderBy: 'name asc',
        filters: const <List<dynamic>>[
          <dynamic>['Account', 'is_group', '=', 0],
        ],
      );
    }

    _cashBankAccountOptionsCache = _TimedCacheEntry<List<String>>(
      List<String>.unmodifiable(values),
    );
    return values;
  }

  Future<List<PurchaseInvoiceItemOption>> fetchItemOptions({
    String query = '',
    int? limit,
  }) async {
    final int resolvedLimit = await _resolveItemLookupLimit(limit);
    final List<ItemLookupOption> options = await _itemLookupRemoteDataSource
        .searchItems(
          scope: ItemLookupScope.purchase,
          query: query,
          limit: resolvedLimit,
        );
    return options.map(_mapLookupOption).toList(growable: false);
  }

  Future<Paginated<PurchaseInvoiceItemOption>> fetchItemOptionPage({
    String query = '',
    int? limit,
    int offset = 0,
  }) async {
    final int resolvedLimit = await _resolveItemLookupLimit(limit);
    final List<ItemLookupOption> options = await _itemLookupRemoteDataSource
        .fetchItemsPage(
          scope: ItemLookupScope.purchase,
          query: query,
          limit: resolvedLimit,
          offset: offset,
        );
    final List<PurchaseInvoiceItemOption> items = options
        .map(_mapLookupOption)
        .toList(growable: false);
    return Paginated<PurchaseInvoiceItemOption>(
      items: items,
      hasMore: items.length == resolvedLimit,
      nextOffset: offset + items.length,
    );
  }

  Future<List<PurchaseInvoiceItemOption>> fetchInitialItemOptions({
    int? limit,
  }) async {
    final int resolvedLimit = await _resolveItemLookupLimit(limit);
    final List<ItemLookupOption> options = await _itemLookupRemoteDataSource
        .fetchTopItems(scope: ItemLookupScope.purchase, limit: resolvedLimit);
    return options.map(_mapLookupOption).toList(growable: false);
  }

  Future<List<PurchaseInvoiceItemOption>> fetchCachedItemCatalog() async {
    final List<ItemLookupOption> options = await _itemLookupRemoteDataSource
        .fetchCatalog(scope: ItemLookupScope.purchase);
    return options.map(_mapLookupOption).toList(growable: false);
  }

  Future<void> prefetchItemOptions({int? limit}) async {
    final int resolvedLimit = await _resolveItemLookupLimit(limit);
    await _itemLookupRemoteDataSource.prefetchTopItems(
      scope: ItemLookupScope.purchase,
      limit: resolvedLimit,
    );
    unawaited(
      _itemLookupRemoteDataSource.warmCatalog(scope: ItemLookupScope.purchase),
    );
  }

  Future<int> fetchLinkFieldResultsLimit() {
    return _resolveItemLookupLimit(null);
  }

  Future<PurchaseInvoiceItemOption?> findItemOptionByBarcode(
    String barcode,
  ) async {
    final ItemLookupOption? option = await _itemLookupRemoteDataSource
        .findItemByBarcode(scope: ItemLookupScope.purchase, barcode: barcode);
    if (option == null) {
      return null;
    }
    return _mapLookupOption(option);
  }

  Future<Map<String, Map<String, double>>> fetchItemRateMap({
    required Iterable<String> itemCodes,
  }) async {
    final List<String> normalizedCodes = itemCodes
        .map((String value) => value.trim())
        .where((String value) => value.isNotEmpty)
        .toSet()
        .toList(growable: false);

    if (normalizedCodes.isEmpty) {
      return const <String, Map<String, double>>{};
    }

    final Map<String, Map<String, double>> result =
        <String, Map<String, double>>{};

    try {
      Map<String, dynamic> json;
      try {
        json = await _apiClient.get(
          ApiConstants.itemPricePath,
          queryParameters: <String, dynamic>{
            'fields': jsonEncode(<String>[
              'item_code',
              'uom',
              'price_list_rate',
              'modified',
            ]),
            'filters': jsonEncode(<List<dynamic>>[
              <dynamic>['Item Price', 'item_code', 'in', normalizedCodes],
              <dynamic>['Item Price', 'buying', '=', 1],
            ]),
            'order_by': 'modified desc',
            'limit_page_length': 500,
          },
        );
      } catch (_) {
        json = await _apiClient.get(
          ApiConstants.itemPricePath,
          queryParameters: <String, dynamic>{
            'fields': jsonEncode(<String>[
              'item_code',
              'price_list_rate',
              'modified',
            ]),
            'filters': jsonEncode(<List<dynamic>>[
              <dynamic>['Item Price', 'item_code', 'in', normalizedCodes],
              <dynamic>['Item Price', 'buying', '=', 1],
            ]),
            'order_by': 'modified desc',
            'limit_page_length': 500,
          },
        );
      }

      final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
      for (final Map<String, dynamic> row
          in raw.whereType<Map<String, dynamic>>()) {
        final String code = (row['item_code'] as String? ?? '').trim();
        if (code.isEmpty) {
          continue;
        }
        final double? rate = _toDouble(row['price_list_rate']);
        if (rate == null) {
          continue;
        }
        final String normalizedUom =
            (row['uom'] as String? ?? '').trim().toLowerCase();
        final Map<String, double> ratesByUom =
            result.putIfAbsent(code, () => <String, double>{});
        if (ratesByUom.containsKey(normalizedUom)) {
          continue;
        }
        ratesByUom[normalizedUom] = rate;
      }
    } catch (_) {
      // Fall through to item-level base rates.
    }

    for (final String code in normalizedCodes) {
      final Map<String, double> ratesByUom =
          result.putIfAbsent(code, () => <String, double>{});
      if (ratesByUom.isNotEmpty) {
        continue;
      }
      final double? fallbackRate = await _fetchFallbackItemBaseRate(code);
      if (fallbackRate != null && fallbackRate > 0) {
        ratesByUom[''] = fallbackRate;
      }
    }

    return result;
  }

  Future<double?> fetchSuggestedRate(String itemCode) async {
    final String normalizedItemCode = itemCode.trim();
    if (normalizedItemCode.isEmpty) {
      return null;
    }

    try {
      final Map<String, dynamic> json = await _apiClient.get(
        ApiConstants.itemPricePath,
        queryParameters: <String, dynamic>{
          'fields': jsonEncode(<String>[
            'item_code',
            'price_list_rate',
            'buying',
          ]),
          'filters': jsonEncode(<List<dynamic>>[
            <dynamic>['Item Price', 'item_code', '=', normalizedItemCode],
            <dynamic>['Item Price', 'buying', '=', 1],
          ]),
          'order_by': 'modified desc',
          'limit_page_length': 1,
        },
      );
      final List<Map<String, dynamic>> rows =
          ((json['data'] as List<dynamic>?) ?? const <dynamic>[])
              .whereType<Map<String, dynamic>>()
              .toList(growable: false);
      if (rows.isNotEmpty) {
        final double? rate = _toDouble(rows.first['price_list_rate']);
        if (rate != null && rate > 0) {
          return rate;
        }
      }
    } catch (_) {
      // Fall back to item-level rates.
    }

    try {
      final Map<String, dynamic> json = await _apiClient.get(
        ApiConstants.itemPath,
        queryParameters: <String, dynamic>{
          'fields': jsonEncode(<String>[
            'name',
            'item_code',
            'valuation_rate',
            'standard_rate',
          ]),
          'or_filters': jsonEncode(<List<dynamic>>[
            <dynamic>['Item', 'name', '=', normalizedItemCode],
            <dynamic>['Item', 'item_code', '=', normalizedItemCode],
          ]),
          'order_by': 'modified desc',
          'limit_page_length': 1,
        },
      );
      final List<Map<String, dynamic>> rows =
          ((json['data'] as List<dynamic>?) ?? const <dynamic>[])
              .whereType<Map<String, dynamic>>()
              .toList(growable: false);
      if (rows.isEmpty) {
        return null;
      }
      final double? valuationRate = _toDouble(rows.first['valuation_rate']);
      if (valuationRate != null && valuationRate > 0) {
        return valuationRate;
      }
      final double? standardRate = _toDouble(rows.first['standard_rate']);
      if (standardRate != null && standardRate > 0) {
        return standardRate;
      }
    } catch (_) {
      return null;
    }

    return null;
  }

  Future<double?> _fetchFallbackItemBaseRate(String itemCode) async {
    try {
      final Map<String, dynamic> json = await _apiClient.get(
        ApiConstants.itemPath,
        queryParameters: <String, dynamic>{
          'fields': jsonEncode(<String>[
            'name',
            'item_code',
            'valuation_rate',
            'standard_rate',
          ]),
          'or_filters': jsonEncode(<List<dynamic>>[
            <dynamic>['Item', 'name', '=', itemCode],
            <dynamic>['Item', 'item_code', '=', itemCode],
          ]),
          'order_by': 'modified desc',
          'limit_page_length': 1,
        },
      );
      final List<Map<String, dynamic>> rows =
          ((json['data'] as List<dynamic>?) ?? const <dynamic>[])
              .whereType<Map<String, dynamic>>()
              .toList(growable: false);
      if (rows.isEmpty) {
        return null;
      }
      final double? valuationRate = _toDouble(rows.first['valuation_rate']);
      if (valuationRate != null && valuationRate > 0) {
        return valuationRate;
      }
      final double? standardRate = _toDouble(rows.first['standard_rate']);
      if (standardRate != null && standardRate > 0) {
        return standardRate;
      }
    } catch (_) {
      return null;
    }

    return null;
  }

  Future<int> _resolveItemLookupLimit(int? requested) async {
    if (requested != null) {
      return requested.clamp(1, 100);
    }
    return _systemSettingsRemoteDataSource.fetchLinkFieldResultsLimit();
  }

  Future<List<ItemUomRow>> fetchItemUomRows(String itemCode) {
    return _itemUomRemoteDataSource.fetchItemUomRows(itemCode);
  }

  Future<ItemTransactionMeta> fetchItemTransactionMeta(String itemCode) {
    return _itemUomRemoteDataSource.fetchItemTransactionMeta(itemCode);
  }

  Future<List<ItemBatchOption>> fetchValidBatchOptions({
    required String itemCode,
    String itemId = '',
    required String warehouse,
    required String postingDate,
    required double qty,
  }) async {
    final int limit = await _resolveItemLookupLimit(null);
    List<ItemBatchOption> recent = const <ItemBatchOption>[];
    try {
      recent = await _itemBatchRemoteDataSource.fetchRecentBatchesForItem(
        itemCode: itemCode,
        itemId: itemId,
        limit: limit,
      );
    } catch (_) {
      recent = const <ItemBatchOption>[];
    }

    List<ItemBatchOption> valid = const <ItemBatchOption>[];
    try {
      valid = await _itemBatchRemoteDataSource.fetchValidBatches(
        itemCode: itemCode,
        warehouse: warehouse,
        postingDate: postingDate,
        qty: qty,
        referenceDoctype: 'Purchase Invoice',
        limit: limit,
      );
    } catch (_) {
      valid = const <ItemBatchOption>[];
    }

    final Map<String, ItemBatchOption> byBatch = <String, ItemBatchOption>{};
    for (final ItemBatchOption option in <ItemBatchOption>[...recent, ...valid]) {
      final String batchNo = option.batchNo.trim();
      if (batchNo.isEmpty) {
        continue;
      }
      final String key = batchNo.toLowerCase();
      final ItemBatchOption? existing = byBatch[key];
      if (existing == null ||
          (existing.expiryDate == null && option.expiryDate != null)) {
        byBatch[key] = option;
      }
    }

    return byBatch.values.toList(growable: false);
  }

  Future<Failure?> ensureBatchesExistForLines(
    List<PurchaseInvoiceLineInput> lines,
  ) async {
    final List<_PurchaseInvoiceBatchSeed> seeds = _collectMissingBatchSeeds(
      lines,
    );
    if (seeds.isEmpty) {
      return null;
    }

    final Set<String> existingBatchKeys;
    try {
      existingBatchKeys = await _fetchExistingBatchKeys(
        seeds.map(((_PurchaseInvoiceBatchSeed seed) => seed.batchNo)).toList(
          growable: false,
        ),
      );
    } catch (error) {
      return _toFailure(
        error,
        fallbackMessage:
            'ERPNext could not verify Batch numbers before checkout.',
      );
    }

    for (final _PurchaseInvoiceBatchSeed seed in seeds) {
      if (existingBatchKeys.contains(seed.batchNo.toLowerCase())) {
        continue;
      }

      try {
        await _createBatch(seed);
      } catch (error) {
        if (_isBatchAlreadyExistsError(error)) {
          continue;
        }
        return _toFailure(
          error,
          fallbackMessage:
              'ERPNext could not create Batch No ${seed.batchNo} before checkout.',
        );
      }
    }

    return null;
  }

  PurchaseInvoiceItemOption _mapLookupOption(ItemLookupOption option) {
    final double? resolvedRate = (() {
      final double? valuation = option.valuationRate;
      if (valuation != null && valuation > 0) {
        return valuation;
      }
      final double? standard = option.standardRate;
      if (standard != null && standard > 0) {
        return standard;
      }
      return option.valuationRate ?? option.standardRate;
    })();
    return PurchaseInvoiceItemOption(
      value: option.value,
      label: option.label,
      itemCode: option.itemCode,
      stockUom: option.stockUom,
      barcode: option.barcode,
      itemGroup: option.itemGroup,
      image: option.image,
      suggestedRate: resolvedRate,
    );
  }

  Future<Failure?> createPurchaseInvoice({
    required String supplier,
    required String company,
    required String postingDate,
    required String dueDate,
    required String currency,
    required bool isPaid,
    bool isReturn = false,
    String? paymentMode,
    String? cashBankAccount,
    double? paymentAmount,
    String? warehouse,
    String? returnAgainst,
    String? amendedFrom,
    required List<PurchaseInvoiceLineInput> lines,
  }) async {
    final PurchaseInvoiceCreateResult result =
        await createPurchaseInvoiceAndReturnId(
          supplier: supplier,
          company: company,
          postingDate: postingDate,
          dueDate: dueDate,
          currency: currency,
          isPaid: isPaid,
          isReturn: isReturn,
          paymentMode: paymentMode,
          cashBankAccount: cashBankAccount,
          paymentAmount: paymentAmount,
          warehouse: warehouse,
          returnAgainst: returnAgainst,
          amendedFrom: amendedFrom,
          lines: lines,
        );
    return result.failure;
  }

  Future<PurchaseInvoiceCreateResult> createPurchaseInvoiceAndReturnId({
    required String supplier,
    required String company,
    required String postingDate,
    required String dueDate,
    required String currency,
    required bool isPaid,
    bool isReturn = false,
    String? paymentMode,
    String? cashBankAccount,
    double? paymentAmount,
    String? warehouse,
    String? returnAgainst,
    String? amendedFrom,
    required List<PurchaseInvoiceLineInput> lines,
  }) async {
    final String normalizedWarehouse = (warehouse ?? '').trim();
    final String normalizedReturnAgainst = (returnAgainst ?? '').trim();
    final String normalizedAmendedFrom = (amendedFrom ?? '').trim();
    final String normalizedPaymentMode = (paymentMode ?? '').trim();
    final String normalizedCashBankAccount = (cashBankAccount ?? '').trim();
    final Map<String, dynamic> payload = <String, dynamic>{
      'supplier': supplier.trim(),
      'company': company.trim(),
      'posting_date': postingDate.trim(),
      'due_date': dueDate.trim(),
      'currency': currency.trim(),
      'update_stock': 1,
      'is_paid': isPaid ? 1 : 0,
      'is_return': isReturn ? 1 : 0,
      'mode_of_payment': isPaid ? normalizedPaymentMode : '',
      'cash_bank_account': isPaid ? normalizedCashBankAccount : '',
      'paid_amount': isPaid ? (paymentAmount ?? 0) : 0,
      if (normalizedWarehouse.isNotEmpty) 'set_warehouse': normalizedWarehouse,
      if (normalizedReturnAgainst.isNotEmpty)
        'return_against': normalizedReturnAgainst,
      if (normalizedAmendedFrom.isNotEmpty)
        'amended_from': normalizedAmendedFrom,
      'items': lines
          .map(
            (PurchaseInvoiceLineInput line) =>
                line.toPayload(defaultWarehouse: normalizedWarehouse),
          )
          .toList(growable: false),
    };

    try {
      final Map<String, dynamic> created = await _apiClient.post(
        ApiConstants.purchaseInvoicePath,
        data: payload,
      );
      final String invoiceId = _extractDocumentName(created);
      await loadPurchaseInvoices();
      return PurchaseInvoiceCreateResult(invoiceId: invoiceId);
    } catch (error) {
      try {
        final String invoiceId = await _savePurchaseInvoiceWithDeskFallback(
          payload: payload,
          isCreate: true,
        );
        await loadPurchaseInvoices();
        return PurchaseInvoiceCreateResult(invoiceId: invoiceId);
      } catch (_) {
        // Surface the original resource failure when both flows fail.
      }
      return PurchaseInvoiceCreateResult(
        failure: _toFailure(
          error,
          fallbackMessage:
              'ERPNext rejected Purchase Invoice. Please check supplier, company defaults, payable account, warehouse, currency, and item lines.',
        ),
      );
    }
  }

  Future<Failure?> updatePurchaseInvoice({
    required String id,
    required String supplier,
    required String company,
    required String postingDate,
    required String dueDate,
    required String currency,
    required bool isPaid,
    bool isReturn = false,
    String? paymentMode,
    String? cashBankAccount,
    double? paymentAmount,
    String? warehouse,
    String? returnAgainst,
    required List<PurchaseInvoiceLineInput> lines,
  }) async {
    final String normalizedWarehouse = (warehouse ?? '').trim();
    final String normalizedReturnAgainst = (returnAgainst ?? '').trim();
    final String normalizedPaymentMode = (paymentMode ?? '').trim();
    final String normalizedCashBankAccount = (cashBankAccount ?? '').trim();
    final Map<String, dynamic> payload = <String, dynamic>{
      'supplier': supplier.trim(),
      'company': company.trim(),
      'posting_date': postingDate.trim(),
      'due_date': dueDate.trim(),
      'currency': currency.trim(),
      'update_stock': 1,
      'is_paid': isPaid ? 1 : 0,
      'is_return': isReturn ? 1 : 0,
      'mode_of_payment': isPaid ? normalizedPaymentMode : '',
      'cash_bank_account': isPaid ? normalizedCashBankAccount : '',
      'paid_amount': isPaid ? (paymentAmount ?? 0) : 0,
      'set_warehouse': normalizedWarehouse,
      if (normalizedReturnAgainst.isNotEmpty)
        'return_against': normalizedReturnAgainst,
      'items': lines
          .map(
            (PurchaseInvoiceLineInput line) =>
                line.toPayload(defaultWarehouse: normalizedWarehouse),
          )
          .toList(growable: false),
    };

    try {
      await _apiClient.put(
        '${ApiConstants.purchaseInvoicePath}/${Uri.encodeComponent(id)}',
        data: payload,
      );
      await loadPurchaseInvoices();
      return null;
    } catch (error) {
      try {
        await _savePurchaseInvoiceWithDeskFallback(
          payload: payload,
          id: id,
          isCreate: false,
        );
        await loadPurchaseInvoices();
        return null;
      } catch (_) {
        // Surface the original resource failure when both flows fail.
      }
      return _toFailure(
        error,
        fallbackMessage:
            'ERPNext could not update this Purchase Invoice. Please review warehouse, currency, payable account, and item lines.',
      );
    }
  }

  Future<Failure?> submitPurchaseInvoice(String id) async {
    try {
      await _documentActionService.applyDocAction(
        resourcePath: ApiConstants.purchaseInvoicePath,
        id: id,
        action: 'submit',
        fetchDocument: _fetchPurchaseInvoiceDoc,
      );
      await loadPurchaseInvoices();
      return null;
    } catch (error) {
      return _toFailure(
        error,
        fallbackMessage:
            'ERPNext could not submit this Purchase Invoice. Please review supplier, warehouse, stock receipt dependencies, and payable account setup.',
      );
    }
  }

  Future<Failure?> cancelPurchaseInvoice(String id) async {
    try {
      await _documentActionService.applyDocAction(
        resourcePath: ApiConstants.purchaseInvoicePath,
        id: id,
        action: 'cancel',
        fetchDocument: _fetchPurchaseInvoiceDoc,
      );
      await loadPurchaseInvoices();
      return null;
    } catch (error) {
      return _toFailure(
        error,
        fallbackMessage:
            'ERPNext could not cancel this Purchase Invoice. It may be linked to stock, payments, or accounting entries.',
      );
    }
  }

  Future<PurchaseInvoicePaymentResult> payPurchaseInvoice({
    required String purchaseInvoiceId,
    required String postingDate,
    required String paymentMode,
    required String cashBankAccount,
    required double paidAmount,
  }) async {
    final String normalizedInvoiceId = purchaseInvoiceId.trim();
    final String normalizedPostingDate = postingDate.trim();
    final String normalizedPaymentMode = paymentMode.trim();
    final String normalizedCashBankAccount = cashBankAccount.trim();

    if (normalizedInvoiceId.isEmpty) {
      return const PurchaseInvoicePaymentResult(
        failure: ValidationFailure(message: 'Purchase Invoice is required.'),
      );
    }
    if (normalizedPostingDate.isEmpty) {
      return const PurchaseInvoicePaymentResult(
        failure: ValidationFailure(message: 'Payment date is required.'),
      );
    }
    if (normalizedPaymentMode.isEmpty) {
      return const PurchaseInvoicePaymentResult(
        failure: ValidationFailure(message: 'Mode of Payment is required.'),
      );
    }
    if (normalizedCashBankAccount.isEmpty) {
      return const PurchaseInvoicePaymentResult(
        failure: ValidationFailure(message: 'Cash/Bank Account is required.'),
      );
    }
    if (paidAmount <= 0) {
      return const PurchaseInvoicePaymentResult(
        failure: ValidationFailure(message: 'Paid amount must be greater than zero.'),
      );
    }

    try {
      final Map<String, dynamic> response;
      try {
        response = await _apiClient.post(
          ApiConstants.bcnPurchaseInvoicePayPath,
          data: <String, dynamic>{
            'purchase_invoice': normalizedInvoiceId,
            'posting_date': normalizedPostingDate,
            'mode_of_payment': normalizedPaymentMode,
            'cash_bank_account': normalizedCashBankAccount,
            'paid_amount': paidAmount,
          },
        );
      } catch (error) {
        if (!_shouldFallbackToPaymentEntryResource(error)) {
          rethrow;
        }
        return _createPaymentEntryViaResource(
          purchaseInvoiceId: normalizedInvoiceId,
          postingDate: normalizedPostingDate,
          paymentMode: normalizedPaymentMode,
          cashBankAccount: normalizedCashBankAccount,
          paidAmount: paidAmount,
        );
      }
      try {
        await loadPurchaseInvoices();
      } catch (_) {
        // Keep the payment success even if the follow-up list refresh fails.
      }
      return PurchaseInvoicePaymentResult(
        paymentEntryId: _extractPaymentEntryId(response),
        message: _extractPaymentSuccessMessage(response),
      );
    } catch (error) {
      return PurchaseInvoicePaymentResult(
        failure: _toFailure(
          error,
          fallbackMessage:
              'ERPNext could not record payment for this Purchase Invoice. Please review the payment method, cash/bank account, and payable setup.',
        ),
      );
    }
  }

  Future<PurchaseInvoicePaymentResult> _createPaymentEntryViaResource({
    required String purchaseInvoiceId,
    required String postingDate,
    required String paymentMode,
    required String cashBankAccount,
    required double paidAmount,
  }) async {
    final Map<String, dynamic> invoice = await _fetchPurchaseInvoiceDoc(
      purchaseInvoiceId,
    );
    final Map<String, dynamic> payload = _buildPaymentEntryPayload(
      invoice: invoice,
      postingDate: postingDate,
      paymentMode: paymentMode,
      cashBankAccount: cashBankAccount,
      paidAmount: paidAmount,
    );

    final Map<String, dynamic> response = await _apiClient.post(
      ApiConstants.paymentEntryPath,
      data: payload,
    );
    final String paymentEntryId = _extractDocumentName(response);
    if (paymentEntryId.isEmpty) {
      throw const ValidationFailure(
        message: 'ERPNext created Payment Entry without returning a document name.',
      );
    }

    await _documentActionService.applyDocAction(
      resourcePath: ApiConstants.paymentEntryPath,
      id: paymentEntryId,
      action: 'submit',
      fetchDocument: _fetchPaymentEntryDoc,
      isActionApplied: (Map<String, dynamic> document) {
        return (_toInt(document['docstatus']) ?? 0) == 1;
      },
      verificationFailureMessage:
          'ERPNext created the Payment Entry but it did not reach Submitted status.',
    );

    try {
      await loadPurchaseInvoices();
    } catch (_) {
      // Keep the payment success even if the follow-up list refresh fails.
    }

    return PurchaseInvoicePaymentResult(
      paymentEntryId: paymentEntryId,
      message: 'Payment $paymentEntryId recorded successfully.',
    );
  }

  Future<Failure?> deletePurchaseInvoice(String id) async {
    try {
      await _documentActionService.deleteDocument(
        resourcePath: ApiConstants.purchaseInvoicePath,
        id: id,
      );
      await loadPurchaseInvoices();
      return null;
    } catch (error) {
      return _toFailure(
        error,
        fallbackMessage:
            'ERPNext could not delete this Purchase Invoice. Only draft or cancelled invoices can be deleted, and linked records must be removed first.',
      );
    }
  }

  Failure _toFailure(Object error, {String? fallbackMessage}) {
    final Failure failure = error is Failure
        ? error
        : mapExceptionToFailure(error);

    final String? exactMessage = extractUsefulServerMessage(error);
    if (exactMessage != null) {
      return copyFailureWithMessage(failure, exactMessage);
    }

    final String message = failure.message.trim();
    final String normalized = message.toLowerCase();

    if (normalized.contains('purchase order') &&
        normalized.contains('required')) {
      return const ValidationFailure(
        message:
            'ERPNext Buying Settings require a Purchase Order before Purchase Invoice creation.',
      );
    }

    if (normalized.contains('purchase receipt') &&
        normalized.contains('required')) {
      return const ValidationFailure(
        message:
            'ERPNext Buying Settings require a Purchase Receipt before Purchase Invoice creation.',
      );
    }

    if (isGenericServerMessage(message) &&
        (failure is ServerFailure ||
            failure is ValidationFailure ||
            failure is UnknownFailure)) {
      return ValidationFailure(
        message:
            fallbackMessage ??
            'ERPNext rejected Purchase Invoice. Please check supplier, company defaults, payable account, warehouse, currency, and item lines.',
      );
    }

    return failure;
  }

  List<_PurchaseInvoiceBatchSeed> _collectMissingBatchSeeds(
    List<PurchaseInvoiceLineInput> lines,
  ) {
    final Map<String, _PurchaseInvoiceBatchSeed> byKey =
        <String, _PurchaseInvoiceBatchSeed>{};
    for (final PurchaseInvoiceLineInput line in lines) {
      final String batchNo = line.batchNo.trim();
      if (batchNo.isEmpty) {
        continue;
      }
      final String itemLink = line.itemId.trim().isNotEmpty
          ? line.itemId.trim()
          : line.itemCode.trim();
      if (itemLink.isEmpty) {
        continue;
      }
      final String key = '${itemLink.toLowerCase()}|${batchNo.toLowerCase()}';
      byKey.putIfAbsent(
        key,
        () => _PurchaseInvoiceBatchSeed(
          itemLink: itemLink,
          itemCode: line.itemCode.trim(),
          batchNo: batchNo,
          expiryDate: (line.expiryDate ?? '').trim(),
        ),
      );
    }
    return byKey.values.toList(growable: false);
  }

  Future<Set<String>> _fetchExistingBatchKeys(List<String> batchNos) async {
    if (batchNos.isEmpty) {
      return <String>{};
    }

    final Map<String, dynamic> json = await _apiClient.get(
      ApiConstants.batchPath,
      queryParameters: <String, dynamic>{
        'fields': jsonEncode(<String>['name', 'batch_id']),
        'filters': jsonEncode(<List<dynamic>>[
          <dynamic>['Batch', 'name', 'in', batchNos],
        ]),
        'limit_page_length': batchNos.length.clamp(1, 200),
      },
    );

    final Set<String> keys = <String>{};
    final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
    for (final Map<String, dynamic> row in raw.whereType<Map<String, dynamic>>()) {
      final String name = (row['name'] as String? ?? '').trim().toLowerCase();
      final String batchId = (row['batch_id'] as String? ?? '')
          .trim()
          .toLowerCase();
      if (name.isNotEmpty) {
        keys.add(name);
      }
      if (batchId.isNotEmpty) {
        keys.add(batchId);
      }
    }
    return keys;
  }

  bool _isBatchAlreadyExistsError(Object error) {
    final String message = (extractUsefulServerMessage(error) ?? '')
        .trim()
        .toLowerCase();
    if (message.isEmpty) {
      return false;
    }
    return (message.contains('batch') &&
            (message.contains('already exists') ||
                message.contains('duplicate'))) ||
        message.contains('duplicate entry');
  }

  Future<void> _createBatch(_PurchaseInvoiceBatchSeed seed) async {
    final List<String> itemCandidates = <String>[
      seed.itemLink,
      seed.itemCode,
    ].map((String value) => value.trim()).where((String value) => value.isNotEmpty).toList(growable: false);

    Object? lastError;
    for (final String itemCandidate in itemCandidates.toSet()) {
      try {
        await _apiClient.post(
          ApiConstants.batchPath,
          data: <String, dynamic>{
            'batch_id': seed.batchNo,
            'item': itemCandidate,
            if (seed.expiryDate.isNotEmpty) 'expiry_date': seed.expiryDate,
          },
        );
        return;
      } catch (error) {
        lastError = error;
        final String message = (extractUsefulServerMessage(error) ?? '')
            .trim()
            .toLowerCase();
        final bool shouldRetryWithNextCandidate =
            message.contains('cannot have batch') &&
            itemCandidate != itemCandidates.last;
        if (!shouldRetryWithNextCandidate) {
          rethrow;
        }
      }
    }

    if (lastError != null) {
      throw lastError;
    }
  }

  String _extractDocumentName(Map<String, dynamic> response) {
    final Map<String, dynamic> data =
        (response['data'] as Map<String, dynamic>?) ??
        const <String, dynamic>{};
    return (data['name'] as String? ?? '').trim();
  }

  Future<Map<String, dynamic>> _fetchPaymentEntryDoc(String id) async {
    final Map<String, dynamic> json = await _apiClient.get(
      '${ApiConstants.paymentEntryPath}/${Uri.encodeComponent(id)}',
    );
    return (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
  }

  Future<Map<String, dynamic>> _fetchPurchaseInvoiceDoc(String id) async {
    final Map<String, dynamic> json = await _apiClient.get(
      '${ApiConstants.purchaseInvoicePath}/${Uri.encodeComponent(id)}',
    );
    return (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
  }

  Map<String, dynamic> _buildPaymentEntryPayload({
    required Map<String, dynamic> invoice,
    required String postingDate,
    required String paymentMode,
    required String cashBankAccount,
    required double paidAmount,
  }) {
    final String purchaseInvoiceId = (invoice['name'] as String? ?? '').trim();
    final String supplier = (invoice['supplier'] as String? ?? '').trim();
    final String supplierName =
        (invoice['supplier_name'] as String? ?? '').trim();
    final String company = (invoice['company'] as String? ?? '').trim();
    final String payableAccount =
        (invoice['credit_to'] as String? ?? invoice['payable_account'] as String? ?? '')
            .trim();
    final double grandTotal = _toDouble(invoice['grand_total']) ?? 0;
    final double outstandingAmount =
        _toDouble(invoice['outstanding_amount']) ?? grandTotal;
    final double allocatedAmount =
        paidAmount < outstandingAmount ? paidAmount : outstandingAmount;

    if (purchaseInvoiceId.isEmpty || supplier.isEmpty || company.isEmpty) {
      throw const ValidationFailure(
        message:
            'Purchase Invoice is missing supplier or company data required for Payment Entry.',
      );
    }
    if (payableAccount.isEmpty) {
      throw const ValidationFailure(
        message:
            'Purchase Invoice is missing a payable account. Please review the payable account setup.',
      );
    }

    return <String, dynamic>{
      'doctype': 'Payment Entry',
      'payment_type': 'Pay',
      'company': company,
      'posting_date': postingDate,
      'mode_of_payment': paymentMode,
      'party_type': 'Supplier',
      'party': supplier,
      'party_name': supplierName.isNotEmpty ? supplierName : supplier,
      'paid_from': cashBankAccount,
      'paid_to': payableAccount,
      'paid_amount': paidAmount,
      'received_amount': paidAmount,
      'source_exchange_rate': 1,
      'target_exchange_rate': 1,
      'reference_no': 'APP-$purchaseInvoiceId',
      'reference_date': postingDate,
      'references': <Map<String, dynamic>>[
        <String, dynamic>{
          'reference_doctype': 'Purchase Invoice',
          'reference_name': purchaseInvoiceId,
          'due_date': invoice['due_date'],
          'total_amount': grandTotal,
          'outstanding_amount': outstandingAmount,
          'allocated_amount': allocatedAmount,
        },
      ],
    };
  }

  bool _shouldFallbackToPaymentEntryResource(Object error) {
    if (error is! DioException) {
      return false;
    }

    final int? statusCode = error.response?.statusCode;
    if (statusCode == 404 || statusCode == 405 || statusCode == 417) {
      final String payload = <String>[
        error.message ?? '',
        _toPayloadText(error.response?.data),
      ].join(' ').toLowerCase();
      if (payload.contains('bcn_purchase_invoice_pay') &&
          (payload.contains('failed to get method') ||
              payload.contains('not found') ||
              payload.contains('has no attribute') ||
              payload.contains('unknown method'))) {
        return true;
      }
    }

    return false;
  }

  Future<String> _savePurchaseInvoiceWithDeskFallback({
    required Map<String, dynamic> payload,
    required bool isCreate,
    String? id,
  }) async {
    final Map<String, dynamic> document = isCreate
        ? <String, dynamic>{
            'doctype': 'Purchase Invoice',
            '__islocal': 1,
            '__unsaved': 1,
            'docstatus': 0,
            ...payload,
          }
        : <String, dynamic>{
            ...await _fetchPurchaseInvoiceDoc(id!.trim()),
            ...payload,
            'doctype': 'Purchase Invoice',
            'name': id.trim(),
          };

    final response = await _apiClient.postRaw(
      '/api/method/frappe.desk.form.save.savedocs',
      data: <String, dynamic>{
        'doc': jsonEncode(document),
        'action': 'Save',
      },
    );
    if (!isCreate) {
      return id?.trim() ?? '';
    }
    return _extractDocumentNameFromSavedocsResponse(response.data);
  }

  String _extractDocumentNameFromSavedocsResponse(dynamic data) {
    return _extractDocumentNameFromDynamic(data);
  }

  String _extractDocumentNameFromDynamic(dynamic value, {String fallback = ''}) {
    if (value == null) {
      return fallback.trim();
    }
    if (value is Map<String, dynamic>) {
      final String directName = (value['name'] as String? ?? '').trim();
      if (directName.isNotEmpty) {
        return directName;
      }
      for (final String key in <String>['data', 'message', 'docs', 'doc']) {
        final String nested = _extractDocumentNameFromDynamic(value[key]);
        if (nested.isNotEmpty) {
          return nested;
        }
      }
      return fallback.trim();
    }
    if (value is Map) {
      return _extractDocumentNameFromDynamic(
        value.map(
          (dynamic key, dynamic nestedValue) =>
              MapEntry(key.toString(), nestedValue),
        ),
        fallback: fallback,
      );
    }
    if (value is List) {
      for (final dynamic row in value) {
        final String nested = _extractDocumentNameFromDynamic(row);
        if (nested.isNotEmpty) {
          return nested;
        }
      }
      return fallback.trim();
    }
    if (value is String) {
      final String normalized = value.trim();
      if (normalized.isEmpty) {
        return fallback.trim();
      }
      if (normalized.startsWith('{') || normalized.startsWith('[')) {
        try {
          return _extractDocumentNameFromDynamic(
            jsonDecode(normalized),
            fallback: fallback,
          );
        } catch (_) {
          return fallback.trim();
        }
      }
    }
    return fallback.trim();
  }

  String _extractPaymentEntryId(Map<String, dynamic> response) {
    final dynamic message = response['message'];
    if (message is Map<String, dynamic>) {
      return (message['payment_entry'] as String? ?? '').trim();
    }
    if (message is Map) {
      return (message['payment_entry']?.toString() ?? '').trim();
    }
    return '';
  }

  String _extractPaymentSuccessMessage(Map<String, dynamic> response) {
    final dynamic message = response['message'];
    if (message is String) {
      return message.trim();
    }
    if (message is Map<String, dynamic>) {
      final String nested = (message['message'] as String? ?? '').trim();
      if (nested.isNotEmpty) {
        return nested;
      }
    }
    if (message is Map) {
      final String nested = (message['message']?.toString() ?? '').trim();
      if (nested.isNotEmpty) {
        return nested;
      }
    }
    return '';
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }

  Future<List<String>> _fetchAllFieldOptions({
    required String endpoint,
    required String fieldName,
    required String orderBy,
    List<List<dynamic>>? filters,
  }) async {
    const int pageSize = 200;
    int offset = 0;
    final Set<String> values = <String>{};

    while (true) {
      final Map<String, dynamic> json = await _apiClient.get(
        endpoint,
        queryParameters: <String, dynamic>{
          'fields': jsonEncode(<String>[fieldName]),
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
            (Map<String, dynamic> row) =>
                (row[fieldName] as String? ?? '').trim(),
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

  Future<List<PurchaseInvoiceSupplierOption>> _fetchSupplierOptions({
    required String orderBy,
    required int limit,
    String query = '',
  }) async {
    final Map<String, PurchaseInvoiceSupplierOption> byValue =
        <String, PurchaseInvoiceSupplierOption>{};
    final String normalizedQuery = query.trim();
    final Map<String, dynamic> queryParameters = <String, dynamic>{
      'fields': jsonEncode(<String>['name', 'supplier_name']),
      'order_by': orderBy,
      'limit_page_length': limit.clamp(1, 100),
    };
    if (normalizedQuery.isNotEmpty) {
      final String escapedQuery = normalizedQuery.replaceAll('%', r'\%');
      queryParameters['or_filters'] = jsonEncode(<List<dynamic>>[
        <dynamic>['Supplier', 'name', 'like', '%$escapedQuery%'],
        <dynamic>['Supplier', 'supplier_name', 'like', '%$escapedQuery%'],
      ]);
    }

    final Map<String, dynamic> json = await _apiClient.get(
      ApiConstants.supplierPath,
      queryParameters: queryParameters,
    );

    final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
    final List<Map<String, dynamic>> rows = raw
        .whereType<Map<String, dynamic>>()
        .toList(growable: false);

    for (final Map<String, dynamic> row in rows) {
      final String value = (row['name'] as String? ?? '').trim();
      if (value.isEmpty) {
        continue;
      }
      final String supplierName = (row['supplier_name'] as String? ?? '').trim();
      final String label = supplierName.isNotEmpty && supplierName != value
          ? '$supplierName - $value'
          : value;
      byValue[value] = PurchaseInvoiceSupplierOption(
        value: value,
        label: label,
      );
    }

    final List<PurchaseInvoiceSupplierOption> result = byValue.values.toList(
      growable: false,
    );
    result.sort(
      (PurchaseInvoiceSupplierOption a, PurchaseInvoiceSupplierOption b) =>
          a.label.toLowerCase().compareTo(b.label.toLowerCase()),
    );
    return result;
  }

  List<String>? _freshStringCache(_TimedCacheEntry<List<String>>? cache) {
    if (cache == null || cache.isExpired(_optionsCacheTtl)) {
      return null;
    }
    return List<String>.from(cache.value, growable: false);
  }

  List<PurchaseInvoiceSupplierOption>? _freshSupplierCache(
    _TimedCacheEntry<List<PurchaseInvoiceSupplierOption>>? cache,
  ) {
    if (cache == null || cache.isExpired(_optionsCacheTtl)) {
      return null;
    }
    return List<PurchaseInvoiceSupplierOption>.from(
      cache.value,
      growable: false,
    );
  }
}

class _TimedCacheEntry<T> {
  _TimedCacheEntry(this.value) : cachedAt = DateTime.now();

  final T value;
  final DateTime cachedAt;

  bool isExpired(Duration ttl) => DateTime.now().difference(cachedAt) > ttl;
}

class PurchaseInvoiceCreateResult {
  const PurchaseInvoiceCreateResult({
    this.failure,
    this.invoiceId = '',
  });

  final Failure? failure;
  final String invoiceId;
}

class PurchaseInvoicePaymentResult {
  const PurchaseInvoicePaymentResult({
    this.failure,
    this.paymentEntryId = '',
    this.message = '',
  });

  final Failure? failure;
  final String paymentEntryId;
  final String message;

  bool get isSuccess => failure == null;
}

class PurchaseInvoiceItemOption {
  const PurchaseInvoiceItemOption({
    required this.value,
    required this.label,
    required this.itemCode,
    this.stockUom = '',
    this.barcode,
    this.itemGroup = '',
    this.image,
    this.suggestedRate,
  });

  final String value;
  final String label;
  final String itemCode;
  final String stockUom;
  final String? barcode;
  final String itemGroup;
  final String? image;
  final double? suggestedRate;
}

class PurchaseInvoiceSupplierOption {
  const PurchaseInvoiceSupplierOption({
    required this.value,
    required this.label,
  });

  final String value;
  final String label;
}

class PurchaseInvoiceLineInput {
  const PurchaseInvoiceLineInput({
    this.itemId = '',
    required this.itemCode,
    required this.qty,
    required this.uom,
    required this.conversionFactor,
    this.rate,
    this.warehouse,
    this.batchNo = '',
    this.serialNo = '',
    this.expiryDate,
  });

  final String itemId;
  final String itemCode;
  final double qty;
  final String uom;
  final double conversionFactor;
  final double? rate;
  final String? warehouse;
  final String batchNo;
  final String serialNo;
  final String? expiryDate;

  Map<String, dynamic> toPayload({String? defaultWarehouse}) {
    final String normalizedWarehouse = (warehouse ?? defaultWarehouse ?? '')
        .trim();
    return <String, dynamic>{
      'item_code': itemCode.trim(),
      'qty': qty,
      if (uom.trim().isNotEmpty) 'uom': uom.trim(),
      'conversion_factor': conversionFactor,
      if (rate case final double lineRate) 'rate': lineRate,
      if (normalizedWarehouse.isNotEmpty) 'warehouse': normalizedWarehouse,
      if (batchNo.trim().isNotEmpty) 'batch_no': batchNo.trim(),
      if (serialNo.trim().isNotEmpty) 'serial_no': serialNo.trim(),
      if ((expiryDate ?? '').trim().isNotEmpty)
        'expiry_date': expiryDate!.trim(),
    };
  }
}

class _PurchaseInvoiceBatchSeed {
  const _PurchaseInvoiceBatchSeed({
    required this.itemLink,
    required this.itemCode,
    required this.batchNo,
    required this.expiryDate,
  });

  final String itemLink;
  final String itemCode;
  final String batchNo;
  final String expiryDate;
}

PurchaseInvoiceEntity _mapPurchaseInvoice(Map<String, dynamic> data) {
  final List<dynamic> rawItems =
      (data['items'] as List<dynamic>?) ?? <dynamic>[];
  final List<PurchaseInvoiceLineEntity> items = rawItems
      .whereType<Map<String, dynamic>>()
      .map(
        (Map<String, dynamic> row) => PurchaseInvoiceLineEntity(
          itemCode: (row['item_code'] as String? ?? '').trim(),
          qty: _toDouble(row['qty']) ?? 1,
          rate: _toDouble(row['rate']),
          warehouse: (row['warehouse'] as String? ?? '').trim(),
          uom: (row['uom'] as String? ?? '').trim(),
          conversionFactor: _toDouble(row['conversion_factor']) ?? 1,
          batchNo: (row['batch_no'] as String? ?? '').trim(),
          serialNo: (row['serial_no'] as String? ?? '').trim(),
          expiryDate: _toDate(row['expiry_date']),
        ),
      )
      .where((PurchaseInvoiceLineEntity line) => line.itemCode.isNotEmpty)
      .toList(growable: false);

  final bool isPaid = _toInt(data['is_paid']) == 1;
  final double grandTotal = _toDouble(data['grand_total']) ?? 0;
  final double? paymentAmount =
      _toDouble(data['paid_amount']) ?? (isPaid ? grandTotal : null);
  final double? outstandingAmount = _toDouble(data['outstanding_amount']);

  return PurchaseInvoiceEntity(
    id: (data['name'] as String? ?? '').trim(),
    supplier: (data['supplier'] as String? ?? '').trim(),
    company: (data['company'] as String? ?? '').trim(),
    currency: (data['currency'] as String? ?? '').trim(),
    warehouse: (data['set_warehouse'] as String? ?? '').trim(),
    updateStock: _toInt(data['update_stock']) == 1,
    isPaid: isPaid,
    paymentMode: (data['mode_of_payment'] as String? ?? '').trim(),
    cashBankAccount: (data['cash_bank_account'] as String? ?? '').trim(),
    paymentAmount: paymentAmount,
    outstandingAmount: outstandingAmount,
    status: (data['status'] as String? ?? '').trim(),
    docStatus: _toInt(data['docstatus']) ?? 0,
    isReturn: _toInt(data['is_return']) == 1,
    returnAgainst: (data['return_against'] as String? ?? '').trim(),
    amendedFrom: (data['amended_from'] as String? ?? '').trim(),
    postingDate: _toDate(data['posting_date']),
    dueDate: _toDate(data['due_date']),
    grandTotal: grandTotal,
    items: items,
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

String _toPayloadText(dynamic value) {
  if (value == null) {
    return '';
  }
  if (value is String) {
    return value;
  }
  try {
    return jsonEncode(value);
  } catch (_) {
    return value.toString();
  }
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

int? _toInt(dynamic value) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  if (value is String) {
    return int.tryParse(value.trim());
  }
  return null;
}
