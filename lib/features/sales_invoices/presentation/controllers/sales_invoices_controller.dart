import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:talker_flutter/talker_flutter.dart';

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
import '../../../../core/utils/number_display.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../items/data/datasources/item_batch_remote_ds.dart';
import '../../../items/data/datasources/item_uom_remote_ds.dart';
import '../../../items/data/datasources/item_lookup_remote_ds.dart';
import '../../../items/domain/entities/item_batch_option.dart';
import '../../../items/domain/entities/item_transaction_meta.dart';
import '../../../items/domain/entities/item_uom_row.dart';
import '../../../pos/domain/entities/pos_cart_models.dart';
import '../../domain/entities/sales_invoice_entity.dart';
import '../state/sales_invoices_state.dart';

final salesInvoicesApiClientProvider = Provider<FrappeApiClient>((Ref ref) {
  return FrappeApiClient(
    storageService: ref.watch(secureStorageServiceProvider),
    dioFactory: ref.watch(dioFactoryProvider),
  );
});

final salesInvoicesControllerProvider =
    StateNotifierProvider<SalesInvoicesController, SalesInvoicesState>((
      Ref ref,
    ) {
      final String? userEmail = ref
          .watch(authControllerProvider)
          .session
          ?.username;
      return SalesInvoicesController(
        ref.watch(salesInvoicesApiClientProvider),
        logger: ref.watch(appLoggerProvider),
        userEmail: userEmail,
      );
    });

final salesInvoiceDetailProvider =
    FutureProvider.family<SalesInvoiceEntity, String>((Ref ref, String id) {
      return ref
          .watch(salesInvoicesControllerProvider.notifier)
          .getSalesInvoiceDetail(id);
    });

class SalesInvoicesController extends StateNotifier<SalesInvoicesState> {
  SalesInvoicesController(
    this._apiClient, {
    required Talker logger,
    this.userEmail,
  }) : _documentActionService = FrappeDocumentActionService(_apiClient),
       _logger = logger,
       _systemSettingsRemoteDataSource = SystemSettingsRemoteDataSource(
         _apiClient,
       ),
       _itemLookupRemoteDataSource = ItemLookupRemoteDataSource(_apiClient),
       _itemBatchRemoteDataSource = ItemBatchRemoteDataSource(_apiClient),
       _itemUomRemoteDataSource = ItemUomRemoteDataSource(_apiClient),
       super(const SalesInvoicesState.initial());

  final FrappeApiClient _apiClient;
  final FrappeDocumentActionService _documentActionService;
  final Talker _logger;
  final SystemSettingsRemoteDataSource _systemSettingsRemoteDataSource;
  final ItemLookupRemoteDataSource _itemLookupRemoteDataSource;
  final ItemBatchRemoteDataSource _itemBatchRemoteDataSource;
  final ItemUomRemoteDataSource _itemUomRemoteDataSource;
  final String? userEmail;

  // Resolved customer name for the logged-in user (null = no customer link / admin).
  String? _linkedCustomer;
  bool _customerLookupDone = false;

  Future<void> _resolveLinkedCustomer() async {
    if (_customerLookupDone) return;
    _customerLookupDone = true;
    final String email = (userEmail ?? '').trim();
    if (email.isEmpty) return;
    try {
      final Map<String, dynamic> json = await _apiClient.get(
        ApiConstants.customerPath,
        queryParameters: <String, dynamic>{
          'fields': jsonEncode(<String>['name']),
          'filters': jsonEncode(<List<dynamic>>[
            <dynamic>['Customer', 'email_id', '=', email],
          ]),
          'limit_page_length': 1,
        },
      );
      final List<dynamic> rows =
          (json['data'] as List<dynamic>?) ?? <dynamic>[];
      final Iterable<Map<String, dynamic>> typed = rows
          .whereType<Map<String, dynamic>>();
      _linkedCustomer = typed.isEmpty
          ? null
          : (typed.first['name'] as String?)?.trim();
    } catch (_) {
      // No customer linked — show all invoices.
    }
  }

  Timer? _searchDebounce;
  bool _isFetching = false; // deduplication guard for loadSalesInvoices
  bool _isLoadingMoreGuard = false; // deduplication guard for loadMore
  static const int _pageSize = 20;
  static const int _searchScanBatchSize = 100;
  static const Duration _optionsCacheTtl = Duration(minutes: 5);
  int _nextOffset = 0;
  static _TimedCacheEntry<List<SalesInvoiceCustomerOption>>?
  _customerOptionsCache;
  static _TimedCacheEntry<List<String>>? _currencyOptionsCache;
  static _TimedCacheEntry<List<String>>? _priceListOptionsCache;
  static _TimedCacheEntry<List<String>>? _campaignOptionsCache;
  static _TimedCacheEntry<Map<String, String>>? _priceListCurrencyMapCache;
  static _TimedCacheEntry<List<String>>? _warehouseOptionsCache;
  static _TimedCacheEntry<List<String>>? _modeOfPaymentOptionsCache;
  static _TimedCacheEntry<List<String>>? _cashBankAccountOptionsCache;

  static void clearRuntimeCache() {
    _customerOptionsCache = null;
    _currencyOptionsCache = null;
    _priceListOptionsCache = null;
    _campaignOptionsCache = null;
    _priceListCurrencyMapCache = null;
    _warehouseOptionsCache = null;
    _modeOfPaymentOptionsCache = null;
    _cashBankAccountOptionsCache = null;
    ItemBatchRemoteDataSource.clearRuntimeCache();
  }

  Future<void> loadSalesInvoices({bool resetSearch = true}) async {
    if (resetSearch) {
      _searchDebounce?.cancel();
      state = state.copyWith(searchQuery: '');
    }
    // Guard: drop duplicate concurrent calls (e.g. rapid search or scroll).
    if (_isFetching) return;
    _isFetching = true;
    _nextOffset = 0;
    await _resolveLinkedCustomer();
    state = state.copyWith(
      status: SalesInvoicesStatus.loading,
      hasMore: true,
      isLoadingMore: false,
      errorMessage: null,
    );

    try {
      final Paginated<SalesInvoiceEntity> page =
          await _fetchVisibleSalesInvoicePage(
            search: state.searchQuery.trim(),
            startOffset: 0,
          );
      _nextOffset = page.nextOffset;

      state = state.copyWith(
        status: page.items.isEmpty
            ? SalesInvoicesStatus.empty
            : SalesInvoicesStatus.success,
        salesInvoices: page.items,
        hasMore: page.hasMore,
        isLoadingMore: false,
        errorMessage: null,
      );
    } catch (error) {
      state = state.copyWith(
        status: SalesInvoicesStatus.error,
        hasMore: false,
        isLoadingMore: false,
        errorMessage: _toFailure(error).message,
      );
    } finally {
      _isFetching = false;
    }
  }

  Future<void> loadMoreSalesInvoices() async {
    if (state.status == SalesInvoicesStatus.loading ||
        state.isLoadingMore ||
        !state.hasMore) {
      return;
    }
    // Guard: prevent duplicate loadMore calls triggered by rapid scrolling.
    if (_isLoadingMoreGuard) return;
    _isLoadingMoreGuard = true;

    state = state.copyWith(isLoadingMore: true, errorMessage: null);

    try {
      final Paginated<SalesInvoiceEntity> page =
          await _fetchVisibleSalesInvoicePage(
            search: state.searchQuery.trim(),
            startOffset: _nextOffset,
          );
      _nextOffset = page.nextOffset;

      final List<SalesInvoiceEntity> merged = <SalesInvoiceEntity>[
        ...state.salesInvoices,
        ...page.items,
      ];

      state = state.copyWith(
        status: merged.isEmpty
            ? SalesInvoicesStatus.empty
            : SalesInvoicesStatus.success,
        salesInvoices: merged,
        hasMore: page.hasMore,
        isLoadingMore: false,
        errorMessage: null,
      );
    } catch (error) {
      state = state.copyWith(
        status: state.salesInvoices.isEmpty
            ? SalesInvoicesStatus.error
            : SalesInvoicesStatus.success,
        isLoadingMore: false,
        errorMessage: _toFailure(error).message,
      );
    } finally {
      _isLoadingMoreGuard = false;
    }
  }

  Future<Paginated<SalesInvoiceEntity>> _fetchVisibleSalesInvoicePage({
    required String search,
    required int startOffset,
  }) async {
    final String normalizedSearch = search.trim();
    if (normalizedSearch.isEmpty) {
      return _fetchSalesInvoicesPage(
        offset: startOffset,
        limit: _pageSize,
        search: null,
        includeServerSearch: false,
      );
    }

    final Paginated<SalesInvoiceEntity> safeServerPage =
        await _fetchSalesInvoicesPage(
          offset: startOffset,
          limit: _pageSize,
          search: normalizedSearch,
          includeServerSearch: true,
        );
    final List<SalesInvoiceEntity> safeMatches = _applyInvoiceSearch(
      safeServerPage.items,
      normalizedSearch,
    );
    if (safeMatches.isNotEmpty) {
      return Paginated<SalesInvoiceEntity>(
        items: safeMatches,
        hasMore: safeServerPage.hasMore,
        nextOffset: safeServerPage.nextOffset,
      );
    }

    return _fetchLocallyFilteredSalesInvoicePage(
      search: normalizedSearch,
      startOffset: startOffset,
    );
  }

  Future<Paginated<SalesInvoiceEntity>> _fetchLocallyFilteredSalesInvoicePage({
    required String search,
    required int startOffset,
  }) async {
    int offset = startOffset;
    bool hasMore = true;
    final List<SalesInvoiceEntity> matches = <SalesInvoiceEntity>[];

    while (hasMore && matches.length < _pageSize) {
      final Paginated<SalesInvoiceEntity> page = await _fetchSalesInvoicesPage(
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

    return Paginated<SalesInvoiceEntity>(
      items: matches,
      hasMore: hasMore,
      nextOffset: offset,
    );
  }

  void onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      final String normalized = value.trim();
      state = state.copyWith(searchQuery: normalized);
      unawaited(loadSalesInvoices(resetSearch: false));
    });
  }

  Future<Paginated<SalesInvoiceEntity>> _fetchSalesInvoicesPage({
    required int offset,
    required int limit,
    String? search,
    required bool includeServerSearch,
  }) async {
    final Map<String, dynamic> params = <String, dynamic>{
      'order_by': 'modified desc',
      'limit_start': offset,
      'limit_page_length': limit,
    };

    final String? customer = _linkedCustomer;
    if (customer != null && customer.isNotEmpty) {
      params['filters'] = jsonEncode(<List<dynamic>>[
        <dynamic>['Sales Invoice', 'customer', '=', customer],
      ]);
    }

    final String normalizedSearch = (search ?? '').trim();
    if (includeServerSearch && normalizedSearch.isNotEmpty) {
      params['or_filters'] = jsonEncode(<List<dynamic>>[
        <dynamic>['name', 'like', '%$normalizedSearch%'],
        <dynamic>['customer', 'like', '%$normalizedSearch%'],
      ]);
    }

    final Map<String, dynamic> json = await _getWithFieldFallback(
      path: ApiConstants.salesInvoicePath,
      fields: ApiConstants.salesInvoiceFields,
      queryParameters: params,
    );

    final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
    final List<SalesInvoiceEntity> items = raw
        .whereType<Map<String, dynamic>>()
        .map(_mapSalesInvoice)
        .toList(growable: false);
    return Paginated<SalesInvoiceEntity>(
      items: items,
      hasMore: items.length == limit,
      nextOffset: offset + items.length,
    );
  }

  List<SalesInvoiceEntity> _applyInvoiceSearch(
    List<SalesInvoiceEntity> invoices,
    String search,
  ) {
    final String normalizedSearch = search.trim().toLowerCase();
    if (normalizedSearch.isEmpty) {
      return invoices;
    }

    return invoices
        .where((SalesInvoiceEntity invoice) {
          return invoice.id.toLowerCase().contains(normalizedSearch) ||
              invoice.customer.toLowerCase().contains(normalizedSearch) ||
              invoice.customerName.toLowerCase().contains(normalizedSearch) ||
              invoice.status.toLowerCase().contains(normalizedSearch);
        })
        .toList(growable: false);
  }

  Future<SalesInvoiceEntity> getSalesInvoiceDetail(String id) async {
    final Map<String, dynamic> json = await _apiClient.get(
      '${ApiConstants.salesInvoicePath}/${Uri.encodeComponent(id)}',
    );
    final Map<String, dynamic> data =
        (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    _logFetchedInvoiceBatches(id, data);
    return _mapSalesInvoice(data);
  }

  Future<List<SalesInvoiceCustomerOption>> fetchCustomerOptions() async {
    return fetchInitialCustomerOptions();
  }

  Future<List<SalesInvoiceCustomerOption>> fetchInitialCustomerOptions({
    int limit = 20,
  }) async {
    final List<SalesInvoiceCustomerOption>? cached = _freshCustomerCache(
      _customerOptionsCache,
    );
    if (cached != null && cached.length >= limit) {
      return cached.take(limit).toList(growable: false);
    }

    final List<SalesInvoiceCustomerOption> values = await _fetchCustomerOptions(
      orderBy: 'customer_name asc, name asc',
      limit: limit,
    );
    _customerOptionsCache = _TimedCacheEntry<List<SalesInvoiceCustomerOption>>(
      List<SalesInvoiceCustomerOption>.unmodifiable(values),
    );
    return values;
  }

  Future<List<SalesInvoiceCustomerOption>> searchCustomerOptions({
    String query = '',
    int limit = 20,
  }) async {
    final String normalizedQuery = query.trim();
    if (normalizedQuery.isEmpty) {
      return fetchInitialCustomerOptions(limit: limit);
    }

    return _fetchCustomerOptions(
      orderBy: 'customer_name asc, name asc',
      limit: limit,
      query: normalizedQuery,
    );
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

  Future<List<String>> fetchPriceListOptions() async {
    final List<String>? cached = _freshStringCache(_priceListOptionsCache);
    if (cached != null) {
      return cached;
    }

    try {
      final List<String> values = await _fetchAllFieldOptions(
        endpoint: ApiConstants.priceListPath,
        fieldName: 'name',
        orderBy: 'name asc',
        filters: const <List<dynamic>>[
          <dynamic>['Price List', 'selling', '=', 1],
          <dynamic>['Price List', 'enabled', '=', 1],
        ],
      );
      _priceListOptionsCache = _TimedCacheEntry<List<String>>(
        List<String>.unmodifiable(values),
      );
      return values;
    } catch (_) {
      final List<String> values = await _fetchAllFieldOptions(
        endpoint: ApiConstants.priceListPath,
        fieldName: 'name',
        orderBy: 'name asc',
      );
      _priceListOptionsCache = _TimedCacheEntry<List<String>>(
        List<String>.unmodifiable(values),
      );
      return values;
    }
  }

  Future<List<String>> fetchCampaignOptions() async {
    final List<String>? cached = _freshStringCache(_campaignOptionsCache);
    if (cached != null) {
      return cached;
    }

    final List<String> values = await _fetchAllFieldOptions(
      endpoint: ApiConstants.campaignPath,
      fieldName: 'name',
      orderBy: 'name asc',
    );
    _campaignOptionsCache = _TimedCacheEntry<List<String>>(
      List<String>.unmodifiable(values),
    );
    return values;
  }

  Future<Map<String, String>> fetchPriceListCurrencyMap() async {
    final Map<String, String>? cached = _freshMapCache(
      _priceListCurrencyMapCache,
    );
    if (cached != null) {
      return cached;
    }

    try {
      final Map<String, String> sellingEnabled = await _fetchAllFieldValueMap(
        endpoint: ApiConstants.priceListPath,
        keyField: 'name',
        valueField: 'currency',
        orderBy: 'name asc',
        filters: const <List<dynamic>>[
          <dynamic>['Price List', 'selling', '=', 1],
          <dynamic>['Price List', 'enabled', '=', 1],
        ],
      );
      if (sellingEnabled.isNotEmpty) {
        _priceListCurrencyMapCache = _TimedCacheEntry<Map<String, String>>(
          Map<String, String>.unmodifiable(sellingEnabled),
        );
        return sellingEnabled;
      }
    } catch (_) {
      // Fallback to unfiltered list below.
    }

    final Map<String, String> values = await _fetchAllFieldValueMap(
      endpoint: ApiConstants.priceListPath,
      keyField: 'name',
      valueField: 'currency',
      orderBy: 'name asc',
    );
    _priceListCurrencyMapCache = _TimedCacheEntry<Map<String, String>>(
      Map<String, String>.unmodifiable(values),
    );
    return values;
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
      // Fallback to unfiltered list below.
    }

    final List<String> all = await _fetchAllFieldOptions(
      endpoint: ApiConstants.warehousePath,
      fieldName: 'name',
      orderBy: 'name asc',
    );
    final List<String> values = all
        .where(
          (String name) =>
              !name.trim().toLowerCase().startsWith('all warehouses'),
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

  Future<List<SalesInvoiceItemOption>> fetchItemOptions({
    String query = '',
    int? limit,
  }) async {
    final int resolvedLimit = await _resolveItemLookupLimit(limit);
    final List<ItemLookupOption> options = await _itemLookupRemoteDataSource
        .searchItems(
          scope: ItemLookupScope.sales,
          query: query,
          limit: resolvedLimit,
        );
    return options.map(_mapLookupOption).toList(growable: false);
  }

  Future<List<SalesInvoiceItemOption>> fetchInitialItemOptions({
    int? limit,
  }) async {
    final int resolvedLimit = await _resolveItemLookupLimit(limit);
    final List<ItemLookupOption> options = await _itemLookupRemoteDataSource
        .fetchTopItems(scope: ItemLookupScope.sales, limit: resolvedLimit);
    return options.map(_mapLookupOption).toList(growable: false);
  }

  Future<List<SalesInvoiceItemOption>> fetchCachedItemCatalog() async {
    final List<ItemLookupOption> options = await _itemLookupRemoteDataSource
        .fetchCatalog(scope: ItemLookupScope.sales);
    return options.map(_mapLookupOption).toList(growable: false);
  }

  Future<void> prefetchItemOptions({int? limit}) async {
    final int resolvedLimit = await _resolveItemLookupLimit(limit);
    await _itemLookupRemoteDataSource.prefetchTopItems(
      scope: ItemLookupScope.sales,
      limit: resolvedLimit,
    );
    unawaited(
      _itemLookupRemoteDataSource.warmCatalog(scope: ItemLookupScope.sales),
    );
  }

  Future<int> fetchLinkFieldResultsLimit() {
    return _resolveItemLookupLimit(null);
  }

  Future<SalesInvoiceItemOption?> findItemOptionByBarcode(
    String barcode,
  ) async {
    final ItemLookupOption? option = await _itemLookupRemoteDataSource
        .findItemByBarcode(scope: ItemLookupScope.sales, barcode: barcode);
    if (option == null) {
      return null;
    }
    return _mapLookupOption(option);
  }

  Future<List<ItemUomRow>> fetchItemUomRows(String itemCode) {
    return _itemUomRemoteDataSource.fetchItemUomRows(itemCode);
  }

  Future<int> _resolveItemLookupLimit(int? requested) async {
    if (requested != null) {
      return requested.clamp(1, 100);
    }
    return _systemSettingsRemoteDataSource.fetchLinkFieldResultsLimit();
  }

  Future<ItemTransactionMeta> fetchItemTransactionMeta(String itemCode) {
    return _itemUomRemoteDataSource.fetchItemTransactionMeta(itemCode);
  }

  Future<List<ItemBatchOption>> fetchValidBatchOptions({
    required String itemCode,
    required String warehouse,
    required String postingDate,
    required double qty,
  }) async {
    final int limit = await _resolveItemLookupLimit(null);
    return _itemBatchRemoteDataSource.fetchValidBatches(
      itemCode: itemCode,
      warehouse: warehouse,
      postingDate: postingDate,
      qty: qty,
      limit: limit,
    );
  }

  SalesInvoiceItemOption _mapLookupOption(ItemLookupOption option) {
    return SalesInvoiceItemOption(
      value: option.value,
      label: option.label,
      itemCode: option.itemCode,
      stockUom: option.stockUom,
      barcode: option.barcode,
    );
  }

  Future<Map<String, Map<String, double>>> fetchItemRateMap({
    required String priceList,
    required Iterable<String> itemCodes,
    String? postingDate,
  }) async {
    final String normalizedPriceList = priceList.trim();
    final List<String> normalizedCodes = itemCodes
        .map((String value) => value.trim())
        .where((String value) => value.isNotEmpty)
        .toSet()
        .toList(growable: false);

    if (normalizedPriceList.isEmpty || normalizedCodes.isEmpty) {
      return const <String, Map<String, double>>{};
    }

    final String effectiveDate = (postingDate ?? '').trim();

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
              'valid_from',
              'valid_upto',
              'modified',
            ]),
            'filters': jsonEncode(<List<dynamic>>[
              <dynamic>['Item Price', 'price_list', '=', normalizedPriceList],
              <dynamic>['Item Price', 'item_code', 'in', normalizedCodes],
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
              <dynamic>['Item Price', 'price_list', '=', normalizedPriceList],
              <dynamic>['Item Price', 'item_code', 'in', normalizedCodes],
            ]),
            'order_by': 'modified desc',
            'limit_page_length': 500,
          },
        );
      }

      final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
      final Map<String, Map<String, double>> result =
          <String, Map<String, double>>{};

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

        // Client-side valid_from / valid_upto filter using the posting date.
        if (effectiveDate.isNotEmpty) {
          final String validFrom = (row['valid_from'] as String? ?? '').trim();
          final String validUpto = (row['valid_upto'] as String? ?? '').trim();
          if (validFrom.isNotEmpty && effectiveDate.compareTo(validFrom) < 0) {
            continue; // not yet valid on the posting date
          }
          if (validUpto.isNotEmpty && effectiveDate.compareTo(validUpto) > 0) {
            continue; // expired before the posting date
          }
        }

        final String uom = (row['uom'] as String? ?? '').trim();
        final String normalizedUom = uom.toLowerCase();
        final Map<String, double> ratesByUom = result.putIfAbsent(
          code,
          () => <String, double>{},
        );
        if (ratesByUom.containsKey(normalizedUom)) {
          continue;
        }
        ratesByUom[normalizedUom] = rate;
      }

      return result;
    } catch (_) {
      return const <String, Map<String, double>>{};
    }
  }

  /// Reprices cart entries by fetching applicable Pricing Rules from Frappe
  /// REST API and calculating discounts client-side.
  /// Returns updated entries with price, originalPrice and discountPercentage set.
  /// Entries with no applicable rule are returned unchanged.
  Future<List<PosCartEntry>> repriceByCatalogPricingRule({
    required String customer,
    required String priceList,
    required String company,
    required String postingDate,
    String? campaign,
    required List<PosCartEntry> entries,
  }) async {
    if (entries.isEmpty) return entries;

    final Map<String, _PricingRuleResult>? ruleMap =
        await _fetchPricingRuleDiscounts(
          customer: customer,
          priceList: priceList,
          company: company,
          postingDate: postingDate,
          campaign: campaign,
          entries: entries,
        );
    // A transient API/detail failure is not evidence that an already-applied
    // rule stopped matching. Keep the reviewed cart price until a successful
    // fetch can make that decision.
    if (ruleMap == null) {
      return entries;
    }

    return entries
        .map((PosCartEntry e) {
          final _PricingRuleResult? result = ruleMap[e.id];
          if (result != null && result.discountPercentage > 0) {
            // Rule matched — apply discount % to the entry's current UOM price
            // (not the stock-UOM base rate) so Dozen / pcs prices are preserved.
            final double uomPrice = e.hasDiscount ? e.originalPrice! : e.price;
            final double discounted =
                uomPrice * (1 - result.discountPercentage / 100);
            return e.copyWith(
              price: discounted,
              originalPrice: uomPrice,
              discountPercentage: result.discountPercentage,
            );
          }
          // No rule matched (or threshold not met) — revert to original price if
          // the entry was previously discounted.
          if (e.hasDiscount) {
            final double basePrice = e.originalPrice!;
            return e.copyWith(
              price: basePrice,
              originalPrice: null,
              discountPercentage: null,
            );
          }
          return e;
        })
        .toList(growable: false);
  }

  /// Fetches Pricing Rule records from Frappe REST API and returns a map of
  /// cart-entry id → discount result. Non-mixed rules are evaluated per cart
  /// row so separate UOM rows for the same item cannot affect each other.
  Future<Map<String, _PricingRuleResult>?> _fetchPricingRuleDiscounts({
    required String customer,
    required String priceList,
    required String postingDate,
    required String company,
    String? campaign,
    required List<PosCartEntry> entries,
  }) async {
    if (customer.trim().isEmpty || entries.isEmpty) {
      return const <String, _PricingRuleResult>{};
    }
    try {
      final List<String> itemCodes = entries
          .map((PosCartEntry entry) => entry.item.id.trim())
          .where((String code) => code.isNotEmpty)
          .toSet()
          .toList(growable: false);

      // Step 1: Fetch item prices from the price list to get base rates.
      final Map<String, double> baseRates = await _fetchBaseRates(
        priceList: priceList,
        itemCodes: itemCodes,
        postingDate: postingDate,
      );

      // Step 2: Fetch applicable pricing rules for this customer.
      // We fetch rules that apply to Item Code or All Items, selling=1,
      // and filter for this customer or customer group.
      final List<Map<String, dynamic>>? fetchedRules = await _fetchPricingRules(
        customer: customer,
        campaign: campaign ?? '',
        priceList: priceList,
        company: company,
        postingDate: postingDate,
      );
      if (fetchedRules == null) {
        return null;
      }
      final List<Map<String, dynamic>> rules = fetchedRules;

      _logger.info(
        'pricing_rule fetch: customer=${customer.trim()} '
        'campaign=${(campaign ?? '').trim()} priceList=${priceList.trim()} '
        'company=${company.trim()} date=${postingDate.trim()} '
        'rules_found=${rules.length} baseRates=$baseRates',
      );

      if (rules.isEmpty) return const <String, _PricingRuleResult>{};

      final List<Map<String, dynamic>> supportedRules =
          <Map<String, dynamic>>[];
      for (final Map<String, dynamic> rule in rules) {
        final bool isMixed =
            rule['mixed_conditions'] == true ||
            (_toInt(rule['mixed_conditions']) ?? 0) == 1;
        if (isMixed) {
          _logger.info(
            'pricing_rule skipped: rule=${rule['name']} '
            'mixed_conditions is not supported by POS client-side pricing',
          );
          continue;
        }
        supportedRules.add(rule);
      }

      // Step 3: For each transaction row, find the best applicable rule.
      final Map<String, _PricingRuleResult> result =
          <String, _PricingRuleResult>{};

      for (final PosCartEntry entry in entries) {
        final String itemCode = entry.item.id.trim();
        if (itemCode.isEmpty) continue;

        final double stockUomBaseRate = baseRates[itemCode] ?? 0;
        final double uomBaseRate = entry.hasDiscount
            ? entry.originalPrice!
            : entry.price;
        if (uomBaseRate <= 0) continue;

        _PricingRuleResult? best;
        int bestPriority = -1; // Frappe: higher number = higher priority
        String bestRuleName = '';

        for (final Map<String, dynamic> rule in supportedRules) {
          // Check if this rule applies to this item.
          final String applyOn = (rule['apply_on'] as String? ?? '')
              .trim()
              .toLowerCase();
          _logger.info(
            'rule_check: entry=${entry.id} item=$itemCode uom=${entry.uom} '
            'rule=${rule['name']} applyOn=$applyOn '
            'item_groups=${rule['item_groups']} items=${rule['items']} '
            'itemGroupForItem=${entry.item.itemGroup}',
          );
          if (applyOn == 'item code') {
            final List<dynamic> ruleItems =
                (rule['items'] as List<dynamic>?) ?? <dynamic>[];
            final bool itemMatches = ruleItems.any((dynamic ri) {
              if (ri is! Map<String, dynamic>) return false;
              final String ruleItemCode = (ri['item_code'] as String? ?? '')
                  .trim();
              return ruleItemCode.toLowerCase() == itemCode.toLowerCase() &&
                  _pricingRuleChildUomMatches(ri, entry.uom);
            });
            if (!itemMatches) continue;
          } else if (applyOn == 'item group') {
            // Item Group rules use the `item_groups` child table (not `items`).
            final List<dynamic> ruleGroups =
                (rule['item_groups'] as List<dynamic>?) ?? <dynamic>[];
            final String itemGroup = entry.item.itemGroup.trim().toLowerCase();
            final bool groupMatches =
                itemGroup.isNotEmpty &&
                ruleGroups.any((dynamic rg) {
                  if (rg is! Map<String, dynamic>) return false;
                  final String ruleGroup = (rg['item_group'] as String? ?? '')
                      .trim()
                      .toLowerCase();
                  return ruleGroup == itemGroup &&
                      _pricingRuleChildUomMatches(rg, entry.uom);
                });
            if (!groupMatches) continue;
          } else if (applyOn == 'brand') {
            // Brand lookup not supported client-side — skip.
            continue;
          } else {
            // Never broaden an unknown/unsupported target into an all-items
            // discount. Only explicitly supported target types may match.
            continue;
          }

          // Qty / amount threshold checks.
          final double conversionFactor = entry.conversionFactor > 0
              ? entry.conversionFactor
              : 1;
          final double stockQty = entry.qty * conversionFactor;
          final double minQty = _toDouble(rule['min_qty']) ?? 0;
          final double maxQty = _toDouble(rule['max_qty']) ?? 0;
          if (minQty > 0 && stockQty < minQty) continue;
          if (maxQty > 0 && stockQty > maxQty) continue;

          // ERPNext amount thresholds are checked against the transaction row's
          // pre-discount amount in its selected UOM.
          final double lineAmt = entry.qty * uomBaseRate;
          final double minAmt = _toDouble(rule['min_amt']) ?? 0;
          final double maxAmt = _toDouble(rule['max_amt']) ?? 0;
          if (minAmt > 0 && lineAmt < minAmt) continue;
          if (maxAmt > 0 && lineAmt > maxAmt) continue;

          final double discountPct =
              _toDouble(rule['discount_percentage']) ?? 0;
          final double fixedRate = _toDouble(rule['rate']) ?? 0;

          if (discountPct <= 0 && fixedRate <= 0) continue;

          // Preserve the existing fixed-rate behavior: derive an equivalent
          // percentage from the stock-UOM list rate and apply it proportionally
          // to the selected UOM price. A fixed rate cannot be interpreted safely
          // when the stock-UOM list rate is unavailable.
          if (discountPct <= 0 && stockUomBaseRate <= 0) continue;

          // Frappe: higher priority number wins (unlike most systems).
          final int priority = _toInt(rule['priority']) ?? 1;
          if (priority > bestPriority) {
            bestPriority = priority;
            bestRuleName = (rule['name'] as String? ?? '').trim();
            final double effectiveDiscountPct = discountPct > 0
                ? discountPct
                : ((stockUomBaseRate - fixedRate) / stockUomBaseRate * 100);
            final double originalRate = stockUomBaseRate > 0
                ? stockUomBaseRate
                : uomBaseRate;
            final double discountedRate = fixedRate > 0
                ? fixedRate
                : originalRate * (1 - effectiveDiscountPct / 100);
            best = _PricingRuleResult(
              originalRate: originalRate,
              discountedRate: discountedRate,
              discountPercentage: effectiveDiscountPct,
            );
          }
        }

        if (best != null && best.discountPercentage > 0) {
          _logger.info(
            'pricing_rule match: entry=${entry.id} item=$itemCode '
            'uom=${entry.uom} rule=$bestRuleName priority=$bestPriority '
            'base=${best.originalRate} discounted=${best.discountedRate} '
            'discount=${best.discountPercentage}%',
          );
          result[entry.id] = best;
        }
      }

      return result;
    } catch (e, st) {
      _logger.error('pricing_rule fetch error: $e\n$st');
      return null;
    }
  }

  bool _pricingRuleChildUomMatches(
    Map<String, dynamic> child,
    String entryUom,
  ) {
    final String ruleUom = (child['uom'] as String? ?? '').trim().toLowerCase();
    return ruleUom.isEmpty || ruleUom == entryUom.trim().toLowerCase();
  }

  Future<Map<String, double>> _fetchBaseRates({
    required String priceList,
    required List<String> itemCodes,
    required String postingDate,
  }) async {
    final List<String> codes = itemCodes
        .map((String c) => c.trim())
        .where((String c) => c.isNotEmpty)
        .toList();
    if (codes.isEmpty || priceList.trim().isEmpty) {
      return const <String, double>{};
    }
    try {
      final Map<String, dynamic> json = await _apiClient.get(
        ApiConstants.itemPricePath,
        queryParameters: <String, dynamic>{
          'fields': jsonEncode(<String>['item_code', 'price_list_rate']),
          'filters': jsonEncode(<List<dynamic>>[
            <dynamic>['Item Price', 'price_list', '=', priceList.trim()],
            <dynamic>['Item Price', 'item_code', 'in', codes],
            <dynamic>['Item Price', 'selling', '=', 1],
          ]),
          'order_by': 'modified desc',
          'limit_page_length': 500,
        },
      );
      final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
      final Map<String, double> result = <String, double>{};
      for (final Map<String, dynamic> row
          in raw.whereType<Map<String, dynamic>>()) {
        final String code = (row['item_code'] as String? ?? '').trim();
        final double? rate = _toDouble(row['price_list_rate']);
        if (code.isNotEmpty && rate != null && rate > 0) {
          result.putIfAbsent(code, () => rate);
        }
      }
      return result;
    } catch (_) {
      return const <String, double>{};
    }
  }

  Future<List<Map<String, dynamic>>?> _fetchPricingRules({
    required String customer,
    required String campaign,
    required String priceList,
    required String company,
    required String postingDate,
  }) async {
    final String today = postingDate.trim();
    try {
      final List<List<dynamic>> filters = <List<dynamic>>[
        <dynamic>['Pricing Rule', 'selling', '=', 1],
        <dynamic>['Pricing Rule', 'disable', '=', 0],
        <dynamic>['Pricing Rule', 'price_or_product_discount', '=', 'Price'],
      ];
      if (company.trim().isNotEmpty) {
        filters.add(<dynamic>[
          'Pricing Rule',
          'company',
          'in',
          <String>['', company.trim()],
        ]);
      }

      final Map<String, dynamic> json = await _apiClient.get(
        '/api/resource/Pricing Rule',
        queryParameters: <String, dynamic>{
          'fields': jsonEncode(<String>[
            'name',
            'apply_on',
            'applicable_for',
            'customer',
            'customer_group',
            'campaign',
            'selling',
            'disable',
            'mixed_conditions',
            'discount_percentage',
            'rate',
            'priority',
            'valid_from',
            'valid_upto',
            'company',
            'for_price_list',
            'min_qty',
            'max_qty',
            'min_amt',
            'max_amt',
            'items',
            'item_groups',
            'brands',
          ]),
          'filters': jsonEncode(filters),
          'limit_page_length': 200,
        },
      );

      final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
      final List<Map<String, dynamic>> rules = raw
          .whereType<Map<String, dynamic>>()
          .where((Map<String, dynamic> rule) {
            // Filter by applicable_for:
            //   blank  → applies to all customers
            //   Customer → must match this specific customer
            //   Campaign → must match the selected campaign
            //   anything else (Customer Group, Territory, etc.) → skip,
            //     because we don't have the extra data to verify membership.
            final String applicableFor =
                (rule['applicable_for'] as String? ?? '').trim().toLowerCase();
            if (applicableFor == 'customer') {
              final String ruleCustomer = (rule['customer'] as String? ?? '')
                  .trim();
              if (ruleCustomer.toLowerCase() != customer.trim().toLowerCase()) {
                return false;
              }
            } else if (applicableFor == 'campaign') {
              final String ruleCampaign = (rule['campaign'] as String? ?? '')
                  .trim()
                  .toLowerCase();
              final String selectedCampaign = campaign.trim().toLowerCase();
              if (selectedCampaign.isEmpty ||
                  ruleCampaign.isEmpty ||
                  ruleCampaign != selectedCampaign) {
                return false;
              }
            } else if (applicableFor.isNotEmpty) {
              return false;
            }

            // A blank rule price list is a wildcard; otherwise it must match
            // the active transaction price list.
            final String rulePriceList =
                (rule['for_price_list'] as String? ?? '').trim().toLowerCase();
            if (rulePriceList.isNotEmpty &&
                rulePriceList != priceList.trim().toLowerCase()) {
              return false;
            }

            // Filter by date range.
            if (today.isNotEmpty) {
              final String validFrom = (rule['valid_from'] as String? ?? '')
                  .trim();
              final String validUpto = (rule['valid_upto'] as String? ?? '')
                  .trim();
              if (validFrom.isNotEmpty && today.compareTo(validFrom) < 0) {
                return false;
              }
              if (validUpto.isNotEmpty && today.compareTo(validUpto) > 0) {
                return false;
              }
            }

            return true;
          })
          .toList(growable: false);

      // Fetch child tables for rules that need them (list endpoint returns null
      // for child table fields — must GET the individual document).
      final List<Future<Map<String, dynamic>>> futures = rules
          .map((Map<String, dynamic> rule) async {
            final String applyOn = (rule['apply_on'] as String? ?? '')
                .trim()
                .toLowerCase();
            if (applyOn != 'item code' && applyOn != 'item group') return rule;
            try {
              final String ruleName = (rule['name'] as String? ?? '').trim();
              final List<String> childFields = applyOn == 'item code'
                  ? <String>['name', 'items']
                  : <String>['name', 'item_groups'];
              final Map<String, dynamic> detail = await _apiClient.get(
                '/api/resource/Pricing Rule/${Uri.encodeComponent(ruleName)}',
                queryParameters: <String, dynamic>{
                  'fields': jsonEncode(childFields),
                },
              );
              final Map<String, dynamic> detailData =
                  (detail['data'] as Map<String, dynamic>?) ?? rule;
              return <String, dynamic>{
                ...rule,
                if (applyOn == 'item code')
                  'items': detailData['items'] ?? rule['items'],
                if (applyOn == 'item group')
                  'item_groups':
                      detailData['item_groups'] ?? rule['item_groups'],
              };
            } catch (_) {
              final String childKey = applyOn == 'item code'
                  ? 'items'
                  : 'item_groups';
              final dynamic existingChildren = rule[childKey];
              if (existingChildren is List && existingChildren.isNotEmpty) {
                return rule;
              }
              rethrow;
            }
          })
          .toList(growable: false);

      return Future.wait(futures);
    } catch (e, st) {
      _logger.error('fetch_pricing_rules error: $e\n$st');
      return null;
    }
  }

  Future<Failure?> createSalesInvoice({
    String? salesInvoiceId,
    String? amendedFrom,
    required bool isReturn,
    String? returnAgainst,
    required String customer,
    required String postingDate,
    required String currency,
    required String priceList,
    String? campaign,
    String? sourceWarehouse,
    required bool updateStock,
    required bool isPos,
    String? paymentMode,
    double? paymentAmount,
    String? customerEmail,
    String? customerPhoneNumber,
    required List<SalesInvoiceLineInput> lines,
  }) async {
    final SalesInvoiceCreateResult result = await createSalesInvoiceWithResult(
      salesInvoiceId: salesInvoiceId,
      amendedFrom: amendedFrom,
      isReturn: isReturn,
      returnAgainst: returnAgainst,
      customer: customer,
      postingDate: postingDate,
      currency: currency,
      priceList: priceList,
      campaign: campaign,
      sourceWarehouse: sourceWarehouse,
      updateStock: updateStock,
      isPos: isPos,
      paymentMode: paymentMode,
      paymentAmount: paymentAmount,
      customerEmail: customerEmail,
      customerPhoneNumber: customerPhoneNumber,
      lines: lines,
    );
    return result.failure;
  }

  Future<SalesInvoiceCreateResult> createSalesInvoiceWithResult({
    String? salesInvoiceId,
    String? amendedFrom,
    required bool isReturn,
    String? returnAgainst,
    required String customer,
    required String postingDate,
    required String currency,
    required String priceList,
    String? campaign,
    String? sourceWarehouse,
    String? company,
    String? posProfile,
    required bool updateStock,
    required bool isPos,
    String? paymentMode,
    double? paymentAmount,
    String? paymentAccount,
    String? customerEmail,
    String? customerPhoneNumber,
    required List<SalesInvoiceLineInput> lines,
  }) async {
    try {
      final String id = (salesInvoiceId ?? '').trim();
      final String normalizedAmendedFrom = (amendedFrom ?? '').trim();
      final String normalizedReturnAgainst = (returnAgainst ?? '').trim();
      final String normalizedWarehouse = (sourceWarehouse ?? '').trim();
      final String normalizedCampaign = (campaign ?? '').trim();
      final String normalizedCompany = (company ?? '').trim();
      final String normalizedPosProfile = (posProfile ?? '').trim();
      final String normalizedCustomerEmail = (customerEmail ?? '').trim();
      final String normalizedCustomerPhoneNumber = (customerPhoneNumber ?? '')
          .trim();
      final List<Map<String, dynamic>> linePayload = lines
          .map(
            (SalesInvoiceLineInput line) =>
                line.toPayload(defaultWarehouse: normalizedWarehouse),
          )
          .toList(growable: false);

      final Map<String, dynamic> payload = <String, dynamic>{
        if (id.isNotEmpty) 'name': id,
        if (normalizedAmendedFrom.isNotEmpty)
          'amended_from': normalizedAmendedFrom,
        'is_return': isReturn ? 1 : 0,
        if (normalizedReturnAgainst.isNotEmpty)
          'return_against': normalizedReturnAgainst,
        'customer': customer.trim(),
        'posting_date': postingDate.trim(),
        'due_date': postingDate.trim(),
        'currency': currency.trim(),
        'selling_price_list': priceList.trim(),
        if (normalizedCampaign.isNotEmpty) 'campaign': normalizedCampaign,
        'update_stock': updateStock ? 1 : 0,
        'is_pos': isPos ? 1 : 0,
        if (normalizedCompany.isNotEmpty) 'company': normalizedCompany,
        if (normalizedPosProfile.isNotEmpty)
          'pos_profile': normalizedPosProfile,
        if (normalizedWarehouse.isNotEmpty)
          'set_warehouse': normalizedWarehouse,
        if (normalizedCustomerEmail.isNotEmpty)
          'contact_email': normalizedCustomerEmail,
        if (normalizedCustomerPhoneNumber.isNotEmpty)
          'contact_mobile': normalizedCustomerPhoneNumber,
        if (isPos)
          'payments': _buildPaymentsPayload(
            paymentMode,
            paymentAmount,
            account: paymentAccount,
          ),
        'items': linePayload,
      };

      _logReturnBatchPayload(
        action: 'create',
        isReturn: isReturn,
        returnAgainst: normalizedReturnAgainst,
        updateStock: updateStock,
        lines: linePayload,
      );

      final Map<String, dynamic> created = await _apiClient.post(
        ApiConstants.salesInvoicePath,
        data: payload,
      );
      final String createdId = _extractDocumentName(created, fallback: id);
      await loadSalesInvoices(resetSearch: false);
      return SalesInvoiceCreateResult(invoiceId: createdId);
    } catch (error) {
      return SalesInvoiceCreateResult(
        failure: _toFailure(
          error,
          fallbackMessage:
              'ERPNext rejected Sales Invoice. Please check currency, item price/rate, POS payment details, receivable account, and tax/company setup.',
        ),
      );
    }
  }

  Future<Failure?> updateSalesInvoice({
    required String id,
    required bool isReturn,
    String? returnAgainst,
    required String customer,
    required String postingDate,
    required String currency,
    required String priceList,
    String? sourceWarehouse,
    required bool updateStock,
    required bool isPos,
    String? paymentMode,
    double? paymentAmount,
    String? customerEmail,
    String? customerPhoneNumber,
    required List<SalesInvoiceLineInput> lines,
  }) async {
    try {
      final String normalizedReturnAgainst = (returnAgainst ?? '').trim();
      final String normalizedWarehouse = (sourceWarehouse ?? '').trim();
      final String normalizedCustomerEmail = (customerEmail ?? '').trim();
      final String normalizedCustomerPhoneNumber = (customerPhoneNumber ?? '')
          .trim();
      final List<Map<String, dynamic>> linePayload = lines
          .map(
            (SalesInvoiceLineInput line) =>
                line.toPayload(defaultWarehouse: normalizedWarehouse),
          )
          .toList(growable: false);

      final Map<String, dynamic> payload = <String, dynamic>{
        'is_return': isReturn ? 1 : 0,
        if (normalizedReturnAgainst.isNotEmpty)
          'return_against': normalizedReturnAgainst,
        'customer': customer.trim(),
        'posting_date': postingDate.trim(),
        'due_date': postingDate.trim(),
        'currency': currency.trim(),
        'selling_price_list': priceList.trim(),
        'update_stock': updateStock ? 1 : 0,
        'is_pos': isPos ? 1 : 0,
        if (normalizedWarehouse.isNotEmpty)
          'set_warehouse': normalizedWarehouse,
        if (normalizedCustomerEmail.isNotEmpty)
          'contact_email': normalizedCustomerEmail,
        if (normalizedCustomerPhoneNumber.isNotEmpty)
          'contact_mobile': normalizedCustomerPhoneNumber,
        'payments': isPos
            ? _buildPaymentsPayload(paymentMode, paymentAmount)
            : <Map<String, dynamic>>[],
        'items': linePayload,
      };

      _logReturnBatchPayload(
        action: 'update',
        isReturn: isReturn,
        returnAgainst: normalizedReturnAgainst,
        updateStock: updateStock,
        lines: linePayload,
      );

      await _apiClient.put(
        '${ApiConstants.salesInvoicePath}/${Uri.encodeComponent(id)}',
        data: payload,
      );
      await loadSalesInvoices(resetSearch: false);
      return null;
    } catch (error) {
      return _toFailure(
        error,
        fallbackMessage:
            'ERPNext rejected Sales Invoice. Please check currency, item price/rate, POS payment details, receivable account, and tax/company setup.',
      );
    }
  }

  Future<Failure?> submitSalesInvoice(String id) async {
    try {
      await _documentActionService.applyDocAction(
        resourcePath: ApiConstants.salesInvoicePath,
        id: id,
        action: 'submit',
        fetchDocument: _fetchSalesInvoiceDoc,
        enableDeskFallback: true,
      );
      await loadSalesInvoices(resetSearch: false);
      return null;
    } catch (error) {
      return _toFailure(
        error,
        fallbackMessage:
            'ERPNext could not submit this Sales Invoice. Please review stock, payments, receivable account, and tax/company setup.',
      );
    }
  }

  Future<Failure?> cancelSalesInvoice(String id) async {
    try {
      await _documentActionService.applyDocAction(
        resourcePath: ApiConstants.salesInvoicePath,
        id: id,
        action: 'cancel',
        fetchDocument: _fetchSalesInvoiceDoc,
        enableDeskFallback: true,
      );
      await loadSalesInvoices(resetSearch: false);
      return null;
    } catch (error) {
      return _toFailure(
        error,
        fallbackMessage:
            'ERPNext could not cancel this Sales Invoice. It may be linked to stock, payments, or accounting entries.',
      );
    }
  }

  Future<Failure?> deleteSalesInvoice(String id) async {
    try {
      await _documentActionService.deleteDocument(
        resourcePath: ApiConstants.salesInvoicePath,
        id: id,
      );
      await loadSalesInvoices(resetSearch: false);
      return null;
    } catch (error) {
      return _toFailure(
        error,
        fallbackMessage:
            'ERPNext could not delete this Sales Invoice. Only draft or cancelled invoices can be deleted, and linked records must be removed first.',
      );
    }
  }

  Future<SalesInvoicePaymentResult> paySalesInvoice({
    required String salesInvoiceId,
    required String postingDate,
    required String paymentMode,
    required String cashBankAccount,
    required double paidAmount,
  }) async {
    final String normalizedInvoiceId = salesInvoiceId.trim();
    final String normalizedPostingDate = postingDate.trim();
    final String normalizedPaymentMode = paymentMode.trim();
    final String normalizedCashBankAccount = cashBankAccount.trim();

    if (normalizedInvoiceId.isEmpty) {
      return const SalesInvoicePaymentResult(
        failure: ValidationFailure(message: 'Sales Invoice is required.'),
      );
    }
    if (normalizedPostingDate.isEmpty) {
      return const SalesInvoicePaymentResult(
        failure: ValidationFailure(message: 'Payment date is required.'),
      );
    }
    if (normalizedPaymentMode.isEmpty) {
      return const SalesInvoicePaymentResult(
        failure: ValidationFailure(message: 'Mode of Payment is required.'),
      );
    }
    if (normalizedCashBankAccount.isEmpty) {
      return const SalesInvoicePaymentResult(
        failure: ValidationFailure(message: 'Cash/Bank Account is required.'),
      );
    }
    if (paidAmount <= 0) {
      return const SalesInvoicePaymentResult(
        failure: ValidationFailure(
          message: 'Paid amount must be greater than zero.',
        ),
      );
    }

    try {
      final Map<String, dynamic> invoice = await _fetchSalesInvoiceDoc(
        normalizedInvoiceId,
      );
      final Map<String, dynamic> payload =
          _buildPaymentEntryPayloadForSalesInvoice(
            invoice: invoice,
            postingDate: normalizedPostingDate,
            paymentMode: normalizedPaymentMode,
            cashBankAccount: normalizedCashBankAccount,
            paidAmount: paidAmount,
          );

      final Map<String, dynamic> response = await _apiClient.post(
        ApiConstants.paymentEntryPath,
        data: payload,
      );
      final String paymentEntryId = _extractDocumentName(response);
      if (paymentEntryId.isEmpty) {
        throw const ValidationFailure(
          message:
              'ERPNext created Payment Entry without returning a document name.',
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
        await loadSalesInvoices(resetSearch: false);
      } catch (_) {
        // Keep the payment success even if the follow-up list refresh fails.
      }

      return SalesInvoicePaymentResult(
        paymentEntryId: paymentEntryId,
        message: 'Payment $paymentEntryId recorded successfully.',
      );
    } catch (error) {
      return SalesInvoicePaymentResult(
        failure: _toFailure(
          error,
          fallbackMessage:
              'ERPNext could not record payment for this Sales Invoice. Please review the payment method, cash/bank account, and receivable setup.',
        ),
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

    if (isGenericServerMessage(failure.message) &&
        (failure is ServerFailure ||
            failure is ValidationFailure ||
            failure is UnknownFailure)) {
      return ValidationFailure(
        message:
            fallbackMessage ??
            'ERPNext rejected Sales Invoice. Please check currency, item price/rate, POS payment details, receivable account, and tax/company setup.',
      );
    }
    return failure;
  }

  Future<Map<String, dynamic>> _fetchSalesInvoiceDoc(String id) async {
    final Map<String, dynamic> json = await _apiClient.get(
      '${ApiConstants.salesInvoicePath}/${Uri.encodeComponent(id)}',
    );
    final Map<String, dynamic> data =
        (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    _logFetchedInvoiceBatches(id, data);
    return data;
  }

  void _logFetchedInvoiceBatches(String id, Map<String, dynamic> data) {
    final List<dynamic> rawItems =
        (data['items'] as List<dynamic>?) ?? <dynamic>[];
    final List<Map<String, dynamic>> itemRows = rawItems
        .whereType<Map<String, dynamic>>()
        .toList(growable: false);
    if (itemRows.isEmpty) {
      _logger.debug('Sales Invoice detail $id has no item rows.');
      return;
    }

    final List<Map<String, dynamic>> batchRows = itemRows
        .map((Map<String, dynamic> row) {
          return <String, dynamic>{
            'item_code': (row['item_code'] as String? ?? '').trim(),
            'qty': row['qty'],
            'warehouse': (row['warehouse'] as String? ?? '').trim(),
            'batch_no': (row['batch_no'] as String? ?? '').trim(),
            'serial_no': (row['serial_no'] as String? ?? '').trim(),
            'expiry_date': (row['expiry_date'] as String? ?? '').trim(),
          };
        })
        .toList(growable: false);

    _logger.debug(
      'Sales Invoice detail $id item batch rows -> ${jsonEncode(batchRows)}',
    );
  }

  void _logReturnBatchPayload({
    required String action,
    required bool isReturn,
    required String returnAgainst,
    required bool updateStock,
    required List<Map<String, dynamic>> lines,
  }) {
    if (!isReturn && returnAgainst.trim().isEmpty) {
      return;
    }
    final List<Map<String, dynamic>> batchRows = lines
        .map((Map<String, dynamic> row) {
          return <String, dynamic>{
            'item_code': (row['item_code'] as String? ?? '').trim(),
            'qty': row['qty'],
            'warehouse': (row['warehouse'] as String? ?? '').trim(),
            'batch_no': (row['batch_no'] as String? ?? '').trim(),
            'serial_no': (row['serial_no'] as String? ?? '').trim(),
            'expiry_date': (row['expiry_date'] as String? ?? '').trim(),
          };
        })
        .toList(growable: false);
    _logger.debug(
      'Sales Return $action payload -> return_against: ${returnAgainst.trim()}, update_stock: $updateStock, items: ${jsonEncode(batchRows)}',
    );
  }

  String _extractDocumentName(
    Map<String, dynamic> response, {
    String fallback = '',
  }) {
    final Map<String, dynamic> data =
        (response['data'] as Map<String, dynamic>?) ??
        const <String, dynamic>{};
    final String name = (data['name'] as String? ?? '').trim();
    if (name.isNotEmpty) {
      return name;
    }
    return fallback.trim();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }

  Future<SalesInvoiceStockValidationResult> validateStockAvailability({
    required String warehouse,
    required List<SalesInvoiceLineInput> lines,
  }) async {
    final List<SalesInvoiceStockIssue> issues = await inspectStockAvailability(
      warehouse: warehouse,
      lines: lines,
    );
    if (issues.isEmpty) {
      return const SalesInvoiceStockValidationResult.valid();
    }

    final SalesInvoiceStockIssue firstIssue = issues.first;
    return SalesInvoiceStockValidationResult.invalid(
      'Insufficient stock for ${firstIssue.label}. Required: ${NumberDisplay.decimal(firstIssue.requiredQty)}. Available: ${NumberDisplay.decimal(firstIssue.availableQty)}.',
    );
  }

  Future<List<SalesInvoiceStockIssue>> inspectStockAvailability({
    required String warehouse,
    required List<SalesInvoiceLineInput> lines,
  }) async {
    final String normalizedWarehouse = warehouse.trim();
    if (normalizedWarehouse.isEmpty || lines.isEmpty) {
      return const <SalesInvoiceStockIssue>[];
    }

    final Map<String, double> requiredByItem = <String, double>{};
    for (final SalesInvoiceLineInput line in lines) {
      final String itemCode = line.itemCode.trim();
      if (itemCode.isEmpty || line.qty <= 0) {
        continue;
      }
      requiredByItem[itemCode] = (requiredByItem[itemCode] ?? 0) + line.qty;
    }

    if (requiredByItem.isEmpty) {
      return const <SalesInvoiceStockIssue>[];
    }

    final Map<String, _SalesInvoiceItemStockMeta> itemMetaByCode =
        await _fetchItemStockMetaMap(requiredByItem.keys);
    final List<String> stockItemCodes = requiredByItem.keys
        .where(
          (String itemCode) => (itemMetaByCode[itemCode]?.isStockItem ?? true),
        )
        .toList(growable: false);

    if (stockItemCodes.isEmpty) {
      return const <SalesInvoiceStockIssue>[];
    }

    final Map<String, double> availableByItem =
        await _fetchWarehouseActualQtyMap(
          warehouse: normalizedWarehouse,
          itemCodes: stockItemCodes,
        );

    final List<SalesInvoiceStockIssue> issues = <SalesInvoiceStockIssue>[];
    for (final String itemCode in stockItemCodes) {
      final double requiredQty = requiredByItem[itemCode] ?? 0;
      final double availableQty = availableByItem[itemCode] ?? 0;
      if (requiredQty <= availableQty) {
        continue;
      }

      final _SalesInvoiceItemStockMeta? meta = itemMetaByCode[itemCode];
      final String label = (meta?.label ?? '').trim().isEmpty
          ? itemCode
          : meta!.label;
      issues.add(
        SalesInvoiceStockIssue(
          itemCode: itemCode,
          label: label,
          requiredQty: requiredQty,
          availableQty: availableQty,
        ),
      );
    }

    return issues;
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
      final Map<String, dynamic> json = await _getWithFieldFallback(
        path: endpoint,
        fields: <String>[fieldName],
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

  Future<List<SalesInvoiceCustomerOption>> _fetchCustomerOptions({
    required String orderBy,
    required int limit,
    String query = '',
  }) async {
    final Map<String, SalesInvoiceCustomerOption> byValue =
        <String, SalesInvoiceCustomerOption>{};
    final String normalizedQuery = query.trim();
    final Map<String, dynamic> queryParameters = <String, dynamic>{
      'fields': jsonEncode(<String>['name', 'customer_name']),
      'order_by': orderBy,
      'limit_page_length': limit.clamp(1, 100),
    };
    if (normalizedQuery.isNotEmpty) {
      final String escapedQuery = normalizedQuery.replaceAll('%', r'\%');
      queryParameters['or_filters'] = jsonEncode(<List<dynamic>>[
        <dynamic>['Customer', 'name', 'like', '%$escapedQuery%'],
        <dynamic>['Customer', 'customer_name', 'like', '%$escapedQuery%'],
      ]);
    }

    final Map<String, dynamic> json = await _apiClient.get(
      ApiConstants.customerPath,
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
      final String customerName = (row['customer_name'] as String? ?? '')
          .trim();
      final String label = customerName.isNotEmpty && customerName != value
          ? '$customerName - $value'
          : value;
      byValue[value] = SalesInvoiceCustomerOption(value: value, label: label);
    }

    final List<SalesInvoiceCustomerOption> result = byValue.values.toList(
      growable: false,
    );
    result.sort(
      (SalesInvoiceCustomerOption a, SalesInvoiceCustomerOption b) =>
          a.label.toLowerCase().compareTo(b.label.toLowerCase()),
    );
    return result;
  }

  List<SalesInvoiceCustomerOption>? _freshCustomerCache(
    _TimedCacheEntry<List<SalesInvoiceCustomerOption>>? cache,
  ) {
    if (cache == null || cache.isExpired(_optionsCacheTtl)) {
      return null;
    }
    return List<SalesInvoiceCustomerOption>.from(cache.value, growable: false);
  }

  List<String>? _freshStringCache(_TimedCacheEntry<List<String>>? cache) {
    if (cache == null || cache.isExpired(_optionsCacheTtl)) {
      return null;
    }
    return List<String>.from(cache.value, growable: false);
  }

  Map<String, String>? _freshMapCache(
    _TimedCacheEntry<Map<String, String>>? cache,
  ) {
    if (cache == null || cache.isExpired(_optionsCacheTtl)) {
      return null;
    }
    return Map<String, String>.from(cache.value);
  }

  Future<Map<String, String>> _fetchAllFieldValueMap({
    required String endpoint,
    required String keyField,
    required String valueField,
    required String orderBy,
    List<List<dynamic>>? filters,
  }) async {
    const int pageSize = 200;
    int offset = 0;
    final Map<String, String> values = <String, String>{};

    while (true) {
      final Map<String, dynamic> json = await _apiClient.get(
        endpoint,
        queryParameters: <String, dynamic>{
          'fields': jsonEncode(<String>[keyField, valueField]),
          'order_by': orderBy,
          'limit_start': offset,
          'limit_page_length': pageSize,
          if (filters != null && filters.isNotEmpty)
            'filters': jsonEncode(filters),
        },
      );

      final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
      final List<Map<String, dynamic>> rows = raw
          .whereType<Map<String, dynamic>>()
          .toList(growable: false);

      for (final Map<String, dynamic> row in rows) {
        final String key = (row[keyField] as String? ?? '').trim();
        final String value = (row[valueField] as String? ?? '').trim();
        if (key.isEmpty || value.isEmpty) {
          continue;
        }
        values[key] = value;
      }

      if (rows.length < pageSize) {
        break;
      }
      offset += pageSize;
    }

    return values;
  }

  Future<Map<String, _SalesInvoiceItemStockMeta>> _fetchItemStockMetaMap(
    Iterable<String> itemCodes,
  ) async {
    final List<String> normalizedCodes = itemCodes
        .map((String value) => value.trim())
        .where((String value) => value.isNotEmpty)
        .toSet()
        .toList(growable: false);
    if (normalizedCodes.isEmpty) {
      return const <String, _SalesInvoiceItemStockMeta>{};
    }

    try {
      final Map<String, dynamic> json = await _apiClient.get(
        ApiConstants.itemPath,
        queryParameters: <String, dynamic>{
          'fields': jsonEncode(<String>[
            'name',
            'item_code',
            'item_name',
            'is_stock_item',
          ]),
          'or_filters': jsonEncode(<List<dynamic>>[
            <dynamic>['Item', 'name', 'in', normalizedCodes],
            <dynamic>['Item', 'item_code', 'in', normalizedCodes],
          ]),
          'limit_page_length': 500,
        },
      );

      final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
      final Map<String, _SalesInvoiceItemStockMeta> result =
          <String, _SalesInvoiceItemStockMeta>{};

      for (final Map<String, dynamic> row
          in raw.whereType<Map<String, dynamic>>()) {
        final String name = (row['name'] as String? ?? '').trim();
        final String itemCode = (row['item_code'] as String? ?? '').trim();
        final String itemName = (row['item_name'] as String? ?? '').trim();
        final String label = itemName.isNotEmpty
            ? itemName
            : (itemCode.isNotEmpty ? itemCode : name);
        final _SalesInvoiceItemStockMeta meta = _SalesInvoiceItemStockMeta(
          label: label,
          isStockItem: _toBool(row['is_stock_item']),
        );

        if (name.isNotEmpty && normalizedCodes.contains(name)) {
          result[name] = meta;
        }
        if (itemCode.isNotEmpty && normalizedCodes.contains(itemCode)) {
          result[itemCode] = meta;
        }
      }

      return result;
    } catch (_) {
      return const <String, _SalesInvoiceItemStockMeta>{};
    }
  }

  Future<Map<String, double>> _fetchWarehouseActualQtyMap({
    required String warehouse,
    required Iterable<String> itemCodes,
  }) async {
    final String normalizedWarehouse = warehouse.trim();
    final List<String> normalizedCodes = itemCodes
        .map((String value) => value.trim())
        .where((String value) => value.isNotEmpty)
        .toSet()
        .toList(growable: false);
    if (normalizedWarehouse.isEmpty || normalizedCodes.isEmpty) {
      return const <String, double>{};
    }

    try {
      final Map<String, dynamic> json = await _apiClient.get(
        ApiConstants.stockBalancePath,
        queryParameters: <String, dynamic>{
          'fields': jsonEncode(<String>['item_code', 'actual_qty']),
          'filters': jsonEncode(<List<dynamic>>[
            <dynamic>['Bin', 'warehouse', '=', normalizedWarehouse],
            <dynamic>['Bin', 'item_code', 'in', normalizedCodes],
          ]),
          'limit_page_length': 500,
        },
      );

      final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
      final Map<String, double> result = <String, double>{};
      for (final Map<String, dynamic> row
          in raw.whereType<Map<String, dynamic>>()) {
        final String itemCode = (row['item_code'] as String? ?? '').trim();
        final double? actualQty = _toDouble(row['actual_qty']);
        if (itemCode.isEmpty || actualQty == null) {
          continue;
        }
        result[itemCode] = actualQty;
      }
      return result;
    } catch (_) {
      return const <String, double>{};
    }
  }

  Future<Map<String, dynamic>> _fetchPaymentEntryDoc(String id) async {
    final Map<String, dynamic> json = await _apiClient.get(
      '${ApiConstants.paymentEntryPath}/${Uri.encodeComponent(id)}',
    );
    return (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
  }

  Map<String, dynamic> _buildPaymentEntryPayloadForSalesInvoice({
    required Map<String, dynamic> invoice,
    required String postingDate,
    required String paymentMode,
    required String cashBankAccount,
    required double paidAmount,
  }) {
    final String salesInvoiceId = (invoice['name'] as String? ?? '').trim();
    final String customer = (invoice['customer'] as String? ?? '').trim();
    final String customerName = (invoice['customer_name'] as String? ?? '')
        .trim();
    final String company = (invoice['company'] as String? ?? '').trim();
    final String receivableAccount =
        (invoice['debit_to'] as String? ??
                invoice['receivable_account'] as String? ??
                '')
            .trim();
    final double grandTotal = _toDouble(invoice['grand_total']) ?? 0;
    final double outstandingAmount =
        _toDouble(invoice['outstanding_amount']) ?? grandTotal;
    final double allocatedAmount = paidAmount < outstandingAmount
        ? paidAmount
        : outstandingAmount;

    if (salesInvoiceId.isEmpty || customer.isEmpty || company.isEmpty) {
      throw const ValidationFailure(
        message:
            'Sales Invoice is missing customer or company data required for Payment Entry.',
      );
    }
    if (receivableAccount.isEmpty) {
      throw const ValidationFailure(
        message:
            'Sales Invoice is missing a receivable account. Please review the receivable account setup.',
      );
    }

    return <String, dynamic>{
      'doctype': 'Payment Entry',
      'payment_type': 'Receive',
      'company': company,
      'posting_date': postingDate,
      'mode_of_payment': paymentMode,
      'party_type': 'Customer',
      'party': customer,
      'party_name': customerName.isNotEmpty ? customerName : customer,
      'paid_from': receivableAccount,
      'paid_to': cashBankAccount,
      'paid_amount': paidAmount,
      'received_amount': paidAmount,
      'source_exchange_rate': 1,
      'target_exchange_rate': 1,
      'reference_no': 'APP-$salesInvoiceId',
      'reference_date': postingDate,
      'references': <Map<String, dynamic>>[
        <String, dynamic>{
          'reference_doctype': 'Sales Invoice',
          'reference_name': salesInvoiceId,
          'due_date': invoice['due_date'],
          'total_amount': grandTotal,
          'outstanding_amount': outstandingAmount,
          'allocated_amount': allocatedAmount,
        },
      ],
    };
  }
}

List<Map<String, dynamic>> _buildPaymentsPayload(
  String? paymentMode,
  double? paymentAmount, {
  String? account,
}) {
  final String normalizedMode = (paymentMode ?? '').trim();
  if (normalizedMode.isEmpty || paymentAmount == null) {
    return const <Map<String, dynamic>>[];
  }
  final String normalizedAccount = (account ?? '').trim();
  return <Map<String, dynamic>>[
    <String, dynamic>{
      'mode_of_payment': normalizedMode,
      'amount': paymentAmount,
      if (normalizedAccount.isNotEmpty) 'account': normalizedAccount,
    },
  ];
}

class SalesInvoiceItemOption {
  const SalesInvoiceItemOption({
    required this.value,
    required this.label,
    required this.itemCode,
    this.stockUom = '',
    this.barcode,
  });

  final String value;
  final String label;
  final String itemCode;
  final String stockUom;
  final String? barcode;
}

class SalesInvoiceCreateResult {
  const SalesInvoiceCreateResult({this.invoiceId = '', this.failure});

  final String invoiceId;
  final Failure? failure;

  bool get isSuccess => failure == null && invoiceId.trim().isNotEmpty;
}

class SalesInvoicePaymentResult {
  const SalesInvoicePaymentResult({
    this.failure,
    this.paymentEntryId = '',
    this.message = '',
  });

  final Failure? failure;
  final String paymentEntryId;
  final String message;

  bool get isSuccess => failure == null;
}

class SalesInvoiceStockValidationResult {
  const SalesInvoiceStockValidationResult._({
    required this.isValid,
    this.message,
  });

  const SalesInvoiceStockValidationResult.valid() : this._(isValid: true);

  const SalesInvoiceStockValidationResult.invalid(String message)
    : this._(isValid: false, message: message);

  final bool isValid;
  final String? message;
}

class SalesInvoiceStockIssue {
  const SalesInvoiceStockIssue({
    required this.itemCode,
    required this.label,
    required this.requiredQty,
    required this.availableQty,
  });

  final String itemCode;
  final String label;
  final double requiredQty;
  final double availableQty;
}

class SalesInvoiceCustomerOption {
  const SalesInvoiceCustomerOption({required this.value, required this.label});

  final String value;
  final String label;
}

class _TimedCacheEntry<T> {
  _TimedCacheEntry(this.value) : cachedAt = DateTime.now();

  final T value;
  final DateTime cachedAt;

  bool isExpired(Duration ttl) => DateTime.now().difference(cachedAt) > ttl;
}

class SalesInvoiceLineInput {
  const SalesInvoiceLineInput({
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

SalesInvoiceEntity _mapSalesInvoice(Map<String, dynamic> data) {
  final List<dynamic> rawItems =
      (data['items'] as List<dynamic>?) ?? <dynamic>[];
  final List<SalesInvoiceLineEntity> items = rawItems
      .whereType<Map<String, dynamic>>()
      .map(
        (Map<String, dynamic> row) => SalesInvoiceLineEntity(
          itemCode: (row['item_code'] as String? ?? '').trim(),
          itemName: (row['item_name'] as String? ?? '').trim(),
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
      .where((SalesInvoiceLineEntity line) => line.itemCode.isNotEmpty)
      .toList(growable: false);
  final List<dynamic> rawPayments =
      (data['payments'] as List<dynamic>?) ?? <dynamic>[];
  String paymentMode = '';
  double? paymentAmount;
  for (final Map<String, dynamic> row
      in rawPayments.whereType<Map<String, dynamic>>()) {
    final String candidateMode = (row['mode_of_payment'] as String? ?? '')
        .trim();
    final double? candidateAmount = _toDouble(row['amount']);
    if (candidateMode.isEmpty && candidateAmount == null) {
      continue;
    }
    paymentMode = candidateMode;
    paymentAmount = candidateAmount;
    break;
  }
  paymentAmount ??=
      _toDouble(data['paid_amount']) ??
      (_toBool(data['is_pos']) ? _toDouble(data['grand_total']) : null);

  final int docstatus = _toInt(data['docstatus']) ?? 0;
  final String status = _resolveSalesInvoiceStatus(
    (data['status'] as String? ?? '').trim(),
    docstatus,
    isReturn: _toBool(data['is_return']),
  );

  return SalesInvoiceEntity(
    id: (data['name'] as String?) ?? '',
    docstatus: docstatus,
    customer: (data['customer'] as String?) ?? '',
    customerName: (data['customer_name'] as String? ?? '').trim(),
    company: (data['company'] as String? ?? '').trim(),
    postingDate: _toDate(data['posting_date']),
    dueDate: _toDate(data['due_date']),
    currency: (data['currency'] as String? ?? '').trim(),
    priceList: (data['selling_price_list'] as String? ?? '').trim(),
    sourceWarehouse: (data['set_warehouse'] as String? ?? '').trim(),
    updateStock: _toBool(data['update_stock']),
    isPos: _toBool(data['is_pos']),
    paymentMode: paymentMode,
    cashBankAccount: (data['cash_bank_account'] as String? ?? '').trim(),
    paymentAmount: paymentAmount,
    outstandingAmount: _toDouble(data['outstanding_amount']),
    grandTotal: _toDouble(data['grand_total']) ?? 0,
    status: status,
    isReturn: _toBool(data['is_return']),
    returnAgainst: (data['return_against'] as String? ?? '').trim(),
    amendedFrom: (data['amended_from'] as String? ?? '').trim(),
    items: items,
    creation: _toDate(data['creation']),
    modified: _toDate(data['modified']),
  );
}

String _resolveSalesInvoiceStatus(
  String rawStatus,
  int docstatus, {
  bool isReturn = false,
}) {
  final String normalized = rawStatus.trim();
  if (docstatus == 2) {
    return 'Cancelled';
  }
  if (docstatus == 1) {
    if (isReturn && normalized.isEmpty) {
      return 'Return';
    }
    if (normalized.isEmpty || normalized.toLowerCase() == 'draft') {
      return 'Submitted';
    }
    return normalized;
  }
  if (normalized.isEmpty) {
    return 'Draft';
  }
  return normalized;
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

class _SalesInvoiceItemStockMeta {
  const _SalesInvoiceItemStockMeta({
    required this.label,
    required this.isStockItem,
  });

  final String label;
  final bool isStockItem;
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

class _PricingRuleResult {
  const _PricingRuleResult({
    required this.originalRate,
    required this.discountedRate,
    required this.discountPercentage,
  });

  final double originalRate;
  final double discountedRate;
  final double discountPercentage;
}
