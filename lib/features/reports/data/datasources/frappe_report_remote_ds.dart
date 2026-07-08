import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:talker_flutter/talker_flutter.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/error/frappe_error_message.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/logging/app_trace.dart';
import '../../../../core/network/dio_factory.dart';
import '../../../../core/network/frappe_api_client.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../domain/entities/app_report_definition.dart';
import '../../domain/entities/frappe_report_filter_seed.dart';
import '../../domain/entities/frappe_report_metadata.dart';
import '../../domain/entities/frappe_report_result.dart';

final frappeReportRemoteDataSourceProvider =
    Provider<FrappeReportRemoteDataSource>((Ref ref) {
      final FrappeApiClient apiClient = FrappeApiClient(
        storageService: ref.watch(secureStorageServiceProvider),
        dioFactory: DioFactory(ref.watch(appLoggerProvider)),
      );
      return FrappeReportRemoteDataSource(
        apiClient: apiClient,
        storageService: ref.watch(secureStorageServiceProvider),
        logger: ref.watch(appLoggerProvider),
      );
    });

class FrappeReportRemoteDataSource {
  const FrappeReportRemoteDataSource({
    required FrappeApiClient apiClient,
    required SecureStorageService storageService,
    required Talker logger,
  }) : _apiClient = apiClient,
       _storageService = storageService,
       _logger = logger;

  static const Duration _metadataCacheTtl = Duration(minutes: 15);
  static const Duration _reportCacheTtl = Duration(minutes: 2);
  static const String _searchLinkPath =
      '/api/method/frappe.desk.search.search_link';

  // Caches are keyed by "{username}::{reportName}::..." so that switching
  // users on the same device never leaks one user's data to another.
  // Each map is capped at _kMaxCacheEntries to prevent unbounded growth.
  static const int _kMaxCacheEntries = 60;
  static final Map<String, _CachedReportMetadataValue> _metadataCache =
      <String, _CachedReportMetadataValue>{};
  static final Map<String, _CachedReportResultValue> _reportCache =
      <String, _CachedReportResultValue>{};
  static _CachedReportRuntimeDefaultsValue? _runtimeDefaultsCache;
  static const Set<String> _tracedReports = <String>{
    'Available Batch Report',
    'BCN Payment Ledger',
    'BCN Sales Analysis by Qty',
    'BCN Sales Summary by Item',
    'BCN Sales Summary V2',
    'BCN Stock Balance with Prices',
    'BCN Sales Total by Customer with Invoice',
  };

  final FrappeApiClient _apiClient;
  final SecureStorageService _storageService;
  final Talker _logger;

  Future<FrappeReportResult> fetchReport(
    AppReportDefinition definition, {
    bool forceRefresh = false,
    Map<String, dynamic>? overrideFilters,
  }) async {
    switch (definition.dataMode) {
      case AppReportDataMode.availableBatchList:
        return _fetchAvailableBatchReport(
          definition,
          forceRefresh: forceRefresh,
          overrideFilters: overrideFilters,
        );
      case AppReportDataMode.salesSummaryByItemList:
      case AppReportDataMode.salesAnalysisByQtyList:
        return _fetchBcnSalesSummaryByItemReport(
          definition,
          forceRefresh: forceRefresh,
          overrideFilters: overrideFilters,
        );
      case AppReportDataMode.stockBalanceWithPricesList:
        return _fetchStockBalanceWithPricesReport(
          definition,
          forceRefresh: forceRefresh,
          overrideFilters: overrideFilters,
        );
      case AppReportDataMode.salesTotalByCustomerWithInvoiceList:
        return _fetchSalesTotalByCustomerReport(
          definition,
          forceRefresh: forceRefresh,
          overrideFilters: overrideFilters,
        );
      case AppReportDataMode.paymentLedgerList:
        break;
    }

    return _fetchGenericReport(
      definition,
      forceRefresh: forceRefresh,
      overrideFilters: overrideFilters,
    );
  }

  Future<FrappeReportResult> _fetchGenericReport(
    AppReportDefinition definition, {
    bool forceRefresh = false,
    Map<String, dynamic>? overrideFilters,
  }) async {
    final FrappeReportMetadata metadata = await _fetchReportMetadata(
      definition.reportName,
    );
    final Map<String, dynamic> resolvedFilters = await _resolveHiddenFilters(
      definition,
      metadata,
      overrideFilters: overrideFilters,
    );
    await _traceReportEvent(
      definition.reportName,
      stage: 'resolved_filters',
      extra: <String, dynamic>{'filters': resolvedFilters},
    );
    _ensureRequiredFiltersResolved(definition, metadata, resolvedFilters);

    final String cacheKey = await _buildCacheKeyAsync(
      definition.reportName,
      resolvedFilters,
    );
    final _CachedReportResultValue? cached = _reportCache[cacheKey];

    _logger.debug(
      'Report fetch -> ${definition.reportName} filters=${jsonEncode(resolvedFilters)} forceRefresh=$forceRefresh',
    );

    if (!forceRefresh && cached != null && !cached.isExpired(_reportCacheTtl)) {
      return cached.result;
    }

    final FrappeReportResult result = await _runReport(
      definition.reportName,
      metadata: metadata,
      filters: resolvedFilters,
    );
    _reportCache[cacheKey] = _CachedReportResultValue(result);
    _evictIfNeeded(_reportCache);
    return result;
  }

  Future<FrappeReportFilterSeed> fetchFilterSeed(
    AppReportDefinition definition,
  ) async {
    switch (definition.dataMode) {
      case AppReportDataMode.availableBatchList:
        return _buildAvailableBatchFilterSeed(definition.reportName);
      case AppReportDataMode.salesSummaryByItemList:
        return _buildBcnSalesSummaryByItemFilterSeed(definition.reportName);
      case AppReportDataMode.salesAnalysisByQtyList:
        return _buildSalesAnalysisByQtyFilterSeed(definition.reportName);
      case AppReportDataMode.stockBalanceWithPricesList:
        return _buildStockBalanceWithPricesFilterSeed(definition.reportName);
      case AppReportDataMode.salesTotalByCustomerWithInvoiceList:
        return _buildSalesTotalByCustomerFilterSeed(definition.reportName);
      case AppReportDataMode.paymentLedgerList:
        break;
    }

    return _fetchGenericFilterSeed(definition);
  }

  Future<FrappeReportFilterSeed> _fetchGenericFilterSeed(
    AppReportDefinition definition,
  ) async {
    final FrappeReportMetadata metadata = await _fetchReportMetadata(
      definition.reportName,
    );
    final _ReportRuntimeDefaults defaults = await _fetchRuntimeDefaults(
      reportName: definition.reportName,
    );
    final List<String> companyOptions = await _fetchCompanyOptions(
      reportName: definition.reportName,
    );

    final DateTime today = DateTime.now();
    DateTime? defaultDate;
    DateTime? defaultFromDate;
    DateTime? defaultToDate;
    bool showCompany = false;
    bool showDate = false;
    bool showFromDate = false;
    bool showToDate = false;

    for (final FrappeReportFilterMetadata filter in metadata.filters) {
      final String field = filter.fieldname.trim().toLowerCase();
      if (field == 'company') {
        showCompany = true;
      } else if (field == 'date') {
        showDate = true;
        defaultDate ??= _resolveSeedDate(filter) ?? today;
      } else if (field == 'from_date') {
        showFromDate = true;
        defaultFromDate ??= today;
      } else if (field == 'to_date') {
        showToDate = true;
        defaultToDate ??= today;
      }
    }

    final Set<String> mergedCompanies = <String>{
      ...companyOptions.where((String value) => value.trim().isNotEmpty),
      if ((defaults.company ?? '').trim().isNotEmpty) defaults.company!.trim(),
    };

    return FrappeReportFilterSeed(
      companyOptions: mergedCompanies.toList(growable: false),
      defaultCompany: (defaults.company ?? '').trim().isNotEmpty
          ? defaults.company!.trim()
          : null,
      defaultDate: defaultDate,
      defaultFromDate: defaultFromDate,
      defaultToDate: defaultToDate,
      showCompany: showCompany,
      showDate: showDate,
      showFromDate: showFromDate,
      showToDate: showToDate,
    );
  }

  Future<FrappeReportFilterSeed> _buildAvailableBatchFilterSeed(
    String reportName,
  ) async {
    final _ReportRuntimeDefaults defaults = await _fetchRuntimeDefaults(
      reportName: reportName,
    );
    final List<String> companyOptions = await _fetchCompanyOptions(
      reportName: reportName,
    );
    final Set<String> mergedCompanies = <String>{
      ...companyOptions.where((String value) => value.trim().isNotEmpty),
      if ((defaults.company ?? '').trim().isNotEmpty) defaults.company!.trim(),
    };
    return FrappeReportFilterSeed(
      companyOptions: mergedCompanies.toList(growable: false),
      defaultCompany: (defaults.company ?? '').trim().isNotEmpty
          ? defaults.company!.trim()
          : null,
      defaultDate: DateTime.now(),
      showCompany: true,
      showDate: true,
    );
  }

  Future<FrappeReportFilterSeed> _buildBcnSalesSummaryByItemFilterSeed(
    String reportName,
  ) async {
    final bool isSalesSummaryV2 = reportName.trim() == 'BCN Sales Summary V2';
    final results = await Future.wait(<Future<dynamic>>[
      _fetchRuntimeDefaults(reportName: reportName),
      _fetchCompanyOptions(reportName: reportName),
      _fetchItemGroupOptions(reportName: reportName),
      _fetchItemOptions(reportName: reportName),
      if (isSalesSummaryV2) _fetchBrandOptions(reportName: reportName),
      if (isSalesSummaryV2) _fetchCustomerGroupOptions(reportName: reportName),
      if (isSalesSummaryV2) _fetchCustomerOptions(reportName: reportName),
    ]);
    final _ReportRuntimeDefaults defaults =
        results[0] as _ReportRuntimeDefaults;
    final List<String> companyOptions = results[1] as List<String>;
    final List<String> itemGroupOptions = results[2] as List<String>;
    final List<String> itemCodeOptions = results[3] as List<String>;
    final List<String> brandOptions = isSalesSummaryV2
        ? results[4] as List<String>
        : const <String>[];
    final List<String> customerGroupOptions = isSalesSummaryV2
        ? results[5] as List<String>
        : const <String>[];
    final List<String> customerOptions = isSalesSummaryV2
        ? results[6] as List<String>
        : const <String>[];
    final Set<String> mergedCompanies = <String>{
      ...companyOptions.where((String value) => value.trim().isNotEmpty),
      if ((defaults.company ?? '').trim().isNotEmpty) defaults.company!.trim(),
    };
    final DateTime today = DateTime.now();
    return FrappeReportFilterSeed(
      companyOptions: mergedCompanies.toList(growable: false),
      itemGroupOptions: itemGroupOptions,
      itemCodeOptions: isSalesSummaryV2 ? const <String>[] : itemCodeOptions,
      filterFieldOptions: isSalesSummaryV2
          ? const <String>[
              'Item Code',
              'Item Group',
              'Brand',
              'Customer',
              'Customer Group',
            ]
          : const <String>[],
      filterValueOptionsByField: isSalesSummaryV2
          ? <String, List<String>>{
              'Item Code': itemCodeOptions,
              'Item Group': itemGroupOptions,
              'Brand': brandOptions,
              'Customer': customerOptions,
              'Customer Group': customerGroupOptions,
            }
          : const <String, List<String>>{},
      defaultCompany: (defaults.company ?? '').trim().isNotEmpty
          ? defaults.company!.trim()
          : null,
      defaultFilterField: isSalesSummaryV2 ? 'Item Code' : null,
      defaultFromDate: today,
      defaultToDate: today,
      showCompany: true,
      showItemGroup: !isSalesSummaryV2,
      showItemCode: !isSalesSummaryV2,
      showOptions: true,
      showFieldValueSelector: isSalesSummaryV2,
      showFromDate: true,
      showToDate: true,
    );
  }

  Future<FrappeReportFilterSeed> _buildSalesAnalysisByQtyFilterSeed(
    String reportName,
  ) async {
    final List<dynamic> results = await Future.wait(<Future<dynamic>>[
      _fetchRuntimeDefaults(reportName: reportName),
      _fetchCompanyOptions(reportName: reportName),
      _fetchWarehouseOptions(reportName: reportName),
      _fetchItemGroupOptions(reportName: reportName),
    ]);
    final _ReportRuntimeDefaults defaults =
        results[0] as _ReportRuntimeDefaults;
    final List<String> companyOptions = results[1] as List<String>;
    final List<String> warehouseOptions = results[2] as List<String>;
    final List<String> itemGroupOptions = results[3] as List<String>;
    final Set<String> mergedCompanies = <String>{
      ...companyOptions.where((String v) => v.trim().isNotEmpty),
      if ((defaults.company ?? '').trim().isNotEmpty) defaults.company!.trim(),
    };
    final Set<String> mergedWarehouses = <String>{
      ...warehouseOptions.where((String v) => v.trim().isNotEmpty),
      if ((defaults.warehouse ?? '').trim().isNotEmpty)
        defaults.warehouse!.trim(),
    };
    final DateTime today = DateTime.now();
    return FrappeReportFilterSeed(
      companyOptions: mergedCompanies.toList(growable: false),
      warehouseOptions: mergedWarehouses.toList(growable: false),
      itemGroupOptions: itemGroupOptions,
      defaultCompany: (defaults.company ?? '').trim().isNotEmpty
          ? defaults.company!.trim()
          : null,
      defaultFromDate: today,
      defaultToDate: today,
      showCompany: true,
      showWarehouse: true,
      warehouseMultiSelect: true,
      showItemGroup: true,
      showFromDate: true,
      showToDate: true,
    );
  }

  Future<FrappeReportFilterSeed> _buildSalesTotalByCustomerFilterSeed(
    String reportName,
  ) async {
    final List<dynamic> results = await Future.wait(<Future<dynamic>>[
      _fetchRuntimeDefaults(reportName: reportName),
      _fetchCompanyOptions(reportName: reportName),
      _fetchCustomerGroupOptions(reportName: reportName),
      _fetchCustomerOptions(reportName: reportName),
    ]);
    final _ReportRuntimeDefaults defaults =
        results[0] as _ReportRuntimeDefaults;
    final List<String> companyOptions = results[1] as List<String>;
    final List<String> customerGroupOptions = results[2] as List<String>;
    final List<String> customerOptions = results[3] as List<String>;
    final Set<String> mergedCompanies = <String>{
      ...companyOptions.where((String v) => v.trim().isNotEmpty),
      if ((defaults.company ?? '').trim().isNotEmpty) defaults.company!.trim(),
    };
    final DateTime today = DateTime.now();
    final DateTime fromDate = DateTime(today.year, today.month - 1, today.day);
    return FrappeReportFilterSeed(
      companyOptions: mergedCompanies.toList(growable: false),
      customerGroupOptions: customerGroupOptions,
      customerOptions: customerOptions,
      defaultCompany: (defaults.company ?? '').trim().isNotEmpty
          ? defaults.company!.trim()
          : null,
      defaultFromDate: fromDate,
      defaultToDate: today,
      showCompany: true,
      showCustomerGroup: true,
      showCustomer: true,
      showFromDate: true,
      showToDate: true,
    );
  }

  Future<FrappeReportResult> _fetchSalesTotalByCustomerReport(
    AppReportDefinition definition, {
    bool forceRefresh = false,
    Map<String, dynamic>? overrideFilters,
  }) async {
    final FrappeReportMetadata metadata = await _fetchReportMetadata(
      definition.reportName,
    );
    final _ReportRuntimeDefaults defaults = await _fetchRuntimeDefaults(
      reportName: definition.reportName,
    );
    final List<String> companies = await _fetchCompanyOptions(
      reportName: definition.reportName,
    );
    final DateTime now = DateTime.now();
    final String today = _formatDate(now);
    final String oneMonthAgo = _formatDate(
      DateTime(now.year, now.month - 1, now.day),
    );
    final Map<String, dynamic> baseFilters = <String, dynamic>{
      'company': _firstNonEmpty(<String?>[
        overrideFilters?['company']?.toString(),
        defaults.company,
        companies.isNotEmpty ? companies.first : null,
      ]),
      'from_date': _firstNonEmpty(<String?>[
        overrideFilters?['from_date']?.toString(),
        oneMonthAgo,
      ]),
      'to_date': _firstNonEmpty(<String?>[
        overrideFilters?['to_date']?.toString(),
        today,
      ]),
      if (_hasFilterValue(overrideFilters?['customer_group']))
        'customer_group': overrideFilters!['customer_group'],
      if (_hasFilterValue(overrideFilters?['customer']))
        'customer': overrideFilters!['customer'],
    };
    final Map<String, dynamic> filters = await _resolveHiddenFilters(
      definition,
      metadata,
      overrideFilters: baseFilters,
    );
    _ensureRequiredFiltersResolved(definition, metadata, filters);

    await _traceReportEvent(
      definition.reportName,
      stage: 'dedicated_sales_total_by_customer_filters',
      extra: <String, dynamic>{'filters': filters},
    );

    final String cacheKey = await _buildCacheKeyAsync(definition.reportName, filters);
    final _CachedReportResultValue? cached = _reportCache[cacheKey];
    if (!forceRefresh && cached != null && !cached.isExpired(_reportCacheTtl)) {
      return cached.result;
    }

    final FrappeReportResult result = await _runReport(
      definition.reportName,
      metadata: metadata,
      filters: filters,
    );
    _reportCache[cacheKey] = _CachedReportResultValue(result);
    _evictIfNeeded(_reportCache);
    return result;
  }

  Future<FrappeReportFilterSeed> _buildStockBalanceWithPricesFilterSeed(
    String reportName,
  ) async {
    final List<dynamic> results = await Future.wait(<Future<dynamic>>[
      _fetchRuntimeDefaults(reportName: reportName),
      _fetchCompanyOptions(reportName: reportName),
      _fetchWarehouseOptions(reportName: reportName),
      _fetchItemGroupOptions(reportName: reportName),
      _fetchItemOptions(reportName: reportName),
      _fetchPriceListOptions(reportName: reportName, selling: true),
      _fetchPriceListOptions(reportName: reportName, selling: false),
    ]);
    final _ReportRuntimeDefaults defaults =
        results[0] as _ReportRuntimeDefaults;
    final List<String> companyOptions = results[1] as List<String>;
    final List<String> warehouseOptions = results[2] as List<String>;
    final List<String> itemGroupOptions = results[3] as List<String>;
    final List<String> itemCodeOptions = results[4] as List<String>;
    final List<String> sellingPriceListOptions = results[5] as List<String>;
    final List<String> buyingPriceListOptions = results[6] as List<String>;
    final Set<String> mergedCompanies = <String>{
      ...companyOptions.where((String v) => v.trim().isNotEmpty),
      if ((defaults.company ?? '').trim().isNotEmpty) defaults.company!.trim(),
    };
    final Set<String> mergedWarehouses = <String>{
      ...warehouseOptions.where((String v) => v.trim().isNotEmpty),
      if ((defaults.warehouse ?? '').trim().isNotEmpty)
        defaults.warehouse!.trim(),
    };
    return FrappeReportFilterSeed(
      companyOptions: mergedCompanies.toList(growable: false),
      warehouseOptions: mergedWarehouses.toList(growable: false),
      itemGroupOptions: itemGroupOptions,
      itemCodeOptions: itemCodeOptions,
      sellingPriceListOptions: sellingPriceListOptions,
      buyingPriceListOptions: buyingPriceListOptions,
      defaultCompany: (defaults.company ?? '').trim().isNotEmpty
          ? defaults.company!.trim()
          : null,
      showCompany: true,
      showWarehouse: true,
      warehouseMultiSelect: true,
      showItemGroup: true,
      showItemCode: true,
      showSellingPriceList: true,
      showBuyingPriceList: true,
      showShowItemsWithStockBalanceOnly: true,
    );
  }

  Future<FrappeReportResult> _fetchStockBalanceWithPricesReport(
    AppReportDefinition definition, {
    bool forceRefresh = false,
    Map<String, dynamic>? overrideFilters,
  }) async {
    final FrappeReportMetadata metadata = await _fetchReportMetadata(
      definition.reportName,
    );
    final _ReportRuntimeDefaults defaults = await _fetchRuntimeDefaults(
      reportName: definition.reportName,
    );
    final List<String> companies = await _fetchCompanyOptions(
      reportName: definition.reportName,
    );
    final Map<String, dynamic> baseFilters = <String, dynamic>{
      'company': _firstNonEmpty(<String?>[
        overrideFilters?['company']?.toString(),
        defaults.company,
        companies.isNotEmpty ? companies.first : null,
      ]),
      if (_hasFilterValue(overrideFilters?['warehouse']))
        'warehouse': overrideFilters!['warehouse'],
      if (_hasFilterValue(overrideFilters?['item_group']))
        'item_group': overrideFilters!['item_group'],
      if (_hasFilterValue(overrideFilters?['item_code']))
        'item_code': overrideFilters!['item_code'],
      if (_hasFilterValue(overrideFilters?['selling_price_list']))
        'selling_price_list': overrideFilters!['selling_price_list']
            .toString()
            .trim(),
      if (_hasFilterValue(overrideFilters?['buying_price_list']))
        'buying_price_list': overrideFilters!['buying_price_list']
            .toString()
            .trim(),
      if (overrideFilters?['show_all'] == true ||
          overrideFilters?['show_all'] == 1)
        'show_all': 1,
    };
    final Map<String, dynamic> filters = await _resolveHiddenFilters(
      definition,
      metadata,
      overrideFilters: baseFilters,
    );
    _ensureRequiredFiltersResolved(definition, metadata, filters);

    await _traceReportEvent(
      definition.reportName,
      stage: 'dedicated_stock_balance_with_prices_filters',
      extra: <String, dynamic>{'filters': filters},
    );

    final String cacheKey = await _buildCacheKeyAsync(definition.reportName, filters);
    final _CachedReportResultValue? cached = _reportCache[cacheKey];
    if (!forceRefresh && cached != null && !cached.isExpired(_reportCacheTtl)) {
      return cached.result;
    }

    final FrappeReportResult result = await _runReport(
      definition.reportName,
      metadata: metadata,
      filters: filters,
    );
    _reportCache[cacheKey] = _CachedReportResultValue(result);
    _evictIfNeeded(_reportCache);
    return result;
  }

  Future<FrappeReportMetadata> _fetchReportMetadata(String reportName) async {
    final _CachedReportMetadataValue? cached = _metadataCache[reportName];
    if (cached != null && !cached.isExpired(_metadataCacheTtl)) {
      return cached.value;
    }

    await _traceReportRequest(
      reportName,
      stage: 'metadata_get_script',
      method: 'GET',
      path: ApiConstants.queryReportGetScriptPath,
      queryParameters: <String, dynamic>{'report_name': reportName},
    );

    try {
      final Response<dynamic> response = await _apiClient.getRaw(
        ApiConstants.queryReportGetScriptPath,
        queryParameters: <String, dynamic>{'report_name': reportName},
      );
      final Map<String, dynamic> json =
          _asStringDynamicMap(response.data) ?? <String, dynamic>{};
      final dynamic payload = json['message'] ?? json['data'] ?? json;
      await _traceReportEvent(
        reportName,
        stage: 'metadata_get_script_success',
        extra: <String, dynamic>{
          'status': response.statusCode,
          'snippet': _payloadSnippet(response.data),
        },
      );
      final FrappeReportMetadata metadata = _parseReportMetadata(
        reportName,
        payload,
      ).merge(_buildCompatibilityMetadata(reportName));
      _metadataCache[reportName] = _CachedReportMetadataValue(metadata);
      return metadata;
    } catch (error) {
      final String message =
          extractUsefulServerMessage(error) ??
          'Unable to load report metadata from the server.';
      final int? statusCode = error is DioException
          ? error.response?.statusCode
          : null;
      await _traceReportEvent(
        reportName,
        stage: 'metadata_get_script_failed',
        extra: <String, dynamic>{
          'status': statusCode,
          'message': message,
          'snippet': error is DioException
              ? _payloadSnippet(error.response?.data)
              : error.toString(),
        },
      );
      throw AppException(message: message, statusCode: statusCode);
    }
  }

  Future<FrappeReportMetadata> fetchReportMetadata(String reportName) {
    return _fetchReportMetadata(reportName);
  }

  Future<List<String>> fetchLinkOptions({
    required String reportName,
    required String doctype,
    String? company,
  }) {
    switch (doctype.trim()) {
      case 'Company':
        return _fetchCompanyOptions(reportName: reportName);
      case 'Warehouse':
        return _fetchWarehouseOptions(reportName: reportName);
      case 'Item Group':
        return _fetchItemGroupOptions(reportName: reportName);
      case 'Account':
        return _fetchAccountOptions(reportName: reportName);
      case 'Mode of Payment':
        return _fetchModeOfPaymentOptions(
          reportName: reportName,
          company: company,
        );
      default:
        return Future<List<String>>.value(const <String>[]);
    }
  }

  Future<FrappeReportResult> _fetchAvailableBatchReport(
    AppReportDefinition definition, {
    bool forceRefresh = false,
    Map<String, dynamic>? overrideFilters,
  }) async {
    final FrappeReportMetadata metadata = await _fetchReportMetadata(
      definition.reportName,
    );
    final _ReportRuntimeDefaults defaults = await _fetchRuntimeDefaults(
      reportName: definition.reportName,
    );
    final List<String> companies = await _fetchCompanyOptions(
      reportName: definition.reportName,
    );
    final Map<String, dynamic> baseFilters = <String, dynamic>{
      'company': _firstNonEmpty(<String?>[
        overrideFilters?['company']?.toString(),
        defaults.company,
        companies.isNotEmpty ? companies.first : null,
      ]),
      'date': _firstNonEmpty(<String?>[
        overrideFilters?['date']?.toString(),
        _formatDate(DateTime.now()),
      ]),
      if (_hasFilterValue(overrideFilters?['warehouse']))
        'warehouse': overrideFilters!['warehouse'].toString().trim(),
      if (_hasFilterValue(overrideFilters?['item_code']))
        'item_code': overrideFilters!['item_code'].toString().trim(),
      if (_hasFilterValue(overrideFilters?['item']))
        'item_code': overrideFilters!['item'].toString().trim(),
      if (_hasFilterValue(overrideFilters?['batch_no']))
        'batch_no': overrideFilters!['batch_no'].toString().trim(),
    };
    final Map<String, dynamic> filters = await _resolveHiddenFilters(
      definition,
      metadata,
      overrideFilters: baseFilters,
    );
    _ensureRequiredFiltersResolved(definition, metadata, filters);

    await _traceReportEvent(
      definition.reportName,
      stage: 'dedicated_available_batch_filters',
      extra: <String, dynamic>{'filters': filters},
    );

    final String cacheKey = await _buildCacheKeyAsync(definition.reportName, filters);
    final _CachedReportResultValue? cached = _reportCache[cacheKey];
    if (!forceRefresh && cached != null && !cached.isExpired(_reportCacheTtl)) {
      return cached.result;
    }

    final List<Map<String, dynamic>> candidates =
        _buildAvailableBatchCandidates(filters);
    FrappeReportResult? lastResult;
    Object? lastError;
    for (int index = 0; index < candidates.length; index++) {
      final Map<String, dynamic> candidate = candidates[index];
      await _traceReportEvent(
        definition.reportName,
        stage: 'available_batch_candidate_${index + 1}',
        extra: <String, dynamic>{'filters': candidate},
      );
      try {
        final FrappeReportResult result = await _runReport(
          definition.reportName,
          metadata: metadata,
          filters: candidate,
        );
        lastResult = result;
        if (result.rows.isNotEmpty) {
          _reportCache[cacheKey] = _CachedReportResultValue(result);
          return result;
        }
      } catch (error) {
        lastError = error;
        await _traceReportEvent(
          definition.reportName,
          stage: 'available_batch_candidate_${index + 1}_failed',
          extra: <String, dynamic>{
            'filters': candidate,
            'message': extractUsefulServerMessage(error) ?? error.toString(),
          },
        );
      }
    }
    if (lastResult == null && lastError != null) {
      throw _toReportException(lastError);
    }
    final FrappeReportResult result =
        lastResult ??
        const FrappeReportResult(
          columns: <FrappeReportColumn>[],
          rows: <List<dynamic>>[],
          summary: <FrappeReportSummaryItem>[],
        );
    _reportCache[cacheKey] = _CachedReportResultValue(result);
    _evictIfNeeded(_reportCache);
    return result;
  }

  Future<FrappeReportResult> _fetchBcnSalesSummaryByItemReport(
    AppReportDefinition definition, {
    bool forceRefresh = false,
    Map<String, dynamic>? overrideFilters,
  }) async {
    final bool isSalesSummaryV2 =
        definition.reportName.trim() == 'BCN Sales Summary V2';
    final FrappeReportMetadata metadata = await _fetchReportMetadata(
      definition.reportName,
    );
    final _ReportRuntimeDefaults defaults = await _fetchRuntimeDefaults(
      reportName: definition.reportName,
    );
    final List<String> companies = await _fetchCompanyOptions(
      reportName: definition.reportName,
    );
    final String today = _formatDate(DateTime.now());
    final Map<String, dynamic> baseFilters = <String, dynamic>{
      'company': _firstNonEmpty(<String?>[
        overrideFilters?['company']?.toString(),
        defaults.company,
        companies.isNotEmpty ? companies.first : null,
      ]),
      'from_date': _firstNonEmpty(<String?>[
        overrideFilters?['from_date']?.toString(),
        today,
      ]),
      'to_date': _firstNonEmpty(<String?>[
        overrideFilters?['to_date']?.toString(),
        today,
      ]),
      if (_hasFilterValue(overrideFilters?['item_code']))
        'item_code': overrideFilters!['item_code'],
      if (_hasFilterValue(overrideFilters?['item']))
        'item': overrideFilters!['item'].toString().trim(),
      if (_hasFilterValue(overrideFilters?['item_group']))
        'item_group': overrideFilters!['item_group'],
      if (_hasFilterValue(overrideFilters?['brand']))
        'brand': overrideFilters!['brand'].toString().trim(),
      if (isSalesSummaryV2)
        'base_on':
            _firstNonEmpty(<String?>[
              overrideFilters?['base_on']?.toString(),
              'Item Code',
            ]) ??
            'Item Code',
      'options':
          _firstNonEmpty(<String?>[
            overrideFilters?['options']?.toString(),
            'All',
          ]) ??
          'All',
      if (_hasFilterValue(overrideFilters?['report_type']))
        'report_type': overrideFilters!['report_type'].toString().trim(),
      if (_hasFilterValue(overrideFilters?['group_by']))
        'group_by': overrideFilters!['group_by'].toString().trim(),
    };
    final Map<String, dynamic> filters = await _resolveHiddenFilters(
      definition,
      metadata,
      overrideFilters: baseFilters,
    );
    _ensureRequiredFiltersResolved(definition, metadata, filters);

    await _traceReportEvent(
      definition.reportName,
      stage: 'dedicated_bcn_sales_summary_filters',
      extra: <String, dynamic>{'filters': filters},
    );

    final String cacheKey = await _buildCacheKeyAsync(definition.reportName, filters);
    final _CachedReportResultValue? cached = _reportCache[cacheKey];
    if (!forceRefresh && cached != null && !cached.isExpired(_reportCacheTtl)) {
      return cached.result;
    }

    final List<Map<String, dynamic>> candidates =
        _buildBcnSalesSummaryCandidates(
          filters,
          isSalesSummaryV2: isSalesSummaryV2,
        );
    FrappeReportResult? lastResult;
    Object? lastError;
    for (int index = 0; index < candidates.length; index++) {
      final Map<String, dynamic> candidate = candidates[index];
      await _traceReportEvent(
        definition.reportName,
        stage: 'bcn_sales_summary_candidate_${index + 1}',
        extra: <String, dynamic>{'filters': candidate},
      );
      try {
        final FrappeReportResult result = await _runReport(
          definition.reportName,
          metadata: metadata,
          filters: candidate,
        );
        lastResult = result;
        if (result.rows.isNotEmpty) {
          _reportCache[cacheKey] = _CachedReportResultValue(result);
          return result;
        }
      } catch (error) {
        lastError = error;
        await _traceReportEvent(
          definition.reportName,
          stage: 'bcn_sales_summary_candidate_${index + 1}_failed',
          extra: <String, dynamic>{
            'filters': candidate,
            'message': extractUsefulServerMessage(error) ?? error.toString(),
          },
        );
      }
    }
    if (lastResult == null && lastError != null) {
      throw _toReportException(lastError);
    }
    final FrappeReportResult result =
        lastResult ??
        const FrappeReportResult(
          columns: <FrappeReportColumn>[],
          rows: <List<dynamic>>[],
          summary: <FrappeReportSummaryItem>[],
        );
    _reportCache[cacheKey] = _CachedReportResultValue(result);
    _evictIfNeeded(_reportCache);
    return result;
  }

  List<Map<String, dynamic>> _buildAvailableBatchCandidates(
    Map<String, dynamic> baseFilters,
  ) {
    final List<Map<String, dynamic>> candidates = <Map<String, dynamic>>[];
    void addCandidate(Map<String, dynamic> filters) {
      final String key = jsonEncode(filters);
      final bool exists = candidates.any(
        (Map<String, dynamic> entry) => jsonEncode(entry) == key,
      );
      if (!exists) {
        candidates.add(filters);
      }
    }

    final Map<String, dynamic> base = Map<String, dynamic>.from(baseFilters);
    addCandidate(base);

    final Map<String, dynamic> withVisibleBlanks = <String, dynamic>{
      ...base,
      if (!base.containsKey('item_code')) 'item_code': '',
      if (!base.containsKey('warehouse')) 'warehouse': '',
      if (!base.containsKey('warehouse_type')) 'warehouse_type': '',
      if (!base.containsKey('batch_no')) 'batch_no': '',
      if (!base.containsKey('include_expired_batches'))
        'include_expired_batches': 0,
      if (!base.containsKey('show_item_name')) 'show_item_name': 0,
    };
    addCandidate(withVisibleBlanks);

    final Map<String, dynamic> withLegacyItemField = <String, dynamic>{
      ...withVisibleBlanks,
      if (!withVisibleBlanks.containsKey('item')) 'item': '',
    };
    addCandidate(withLegacyItemField);

    addCandidate(_withDisplayDateFilters(base, const <String>['date']));
    addCandidate(
      _withDisplayDateFilters(withVisibleBlanks, const <String>['date']),
    );
    addCandidate(
      _withDisplayDateFilters(withLegacyItemField, const <String>['date']),
    );

    final Map<String, dynamic> withBooleanFalse = <String, dynamic>{
      ...withVisibleBlanks,
      'include_expired_batches': false,
      'show_item_name': false,
    };
    addCandidate(withBooleanFalse);
    addCandidate(
      _withDisplayDateFilters(withBooleanFalse, const <String>['date']),
    );

    return candidates;
  }

  List<Map<String, dynamic>> _buildBcnSalesSummaryCandidates(
    Map<String, dynamic> baseFilters, {
    bool isSalesSummaryV2 = false,
  }) {
    final List<Map<String, dynamic>> candidates = <Map<String, dynamic>>[];
    void addCandidate(Map<String, dynamic> filters) {
      final String key = jsonEncode(filters);
      final bool exists = candidates.any(
        (Map<String, dynamic> entry) => jsonEncode(entry) == key,
      );
      if (!exists) {
        candidates.add(filters);
      }
    }

    final Map<String, dynamic> base = Map<String, dynamic>.from(baseFilters);
    addCandidate(base);

    if (isSalesSummaryV2) {
      final List<Map<String, dynamic>> displayDateVariants = candidates
          .map(
            (Map<String, dynamic> candidate) => _withDisplayDateFilters(
              candidate,
              const <String>['from_date', 'to_date'],
            ),
          )
          .toList(growable: false);
      for (final Map<String, dynamic> candidate in displayDateVariants) {
        addCandidate(candidate);
      }
      return candidates;
    }

    final Map<String, dynamic> withReportType = <String, dynamic>{
      ...base,
      if (!_hasFilterValue(base['report_type'])) 'report_type': 'All',
    };
    addCandidate(withReportType);

    final Map<String, dynamic> withGroupBy = <String, dynamic>{
      ...base,
      if (!_hasFilterValue(base['group_by'])) 'group_by': 'All',
    };
    addCandidate(withGroupBy);

    addCandidate(<String, dynamic>{
      ...base,
      if (!_hasFilterValue(base['report_type'])) 'report_type': 'All',
      if (!_hasFilterValue(base['group_by'])) 'group_by': 'All',
    });

    final Map<String, dynamic> withItemGroup = <String, dynamic>{
      ...base,
      if (!_hasFilterValue(base['item_group'])) 'item_group': 'All',
    };
    addCandidate(withItemGroup);

    addCandidate(<String, dynamic>{
      ...withItemGroup,
      if (!_hasFilterValue(base['report_type'])) 'report_type': 'All',
    });

    addCandidate(<String, dynamic>{
      ...withItemGroup,
      if (!_hasFilterValue(base['group_by'])) 'group_by': 'All',
    });

    addCandidate(<String, dynamic>{
      ...withItemGroup,
      if (!_hasFilterValue(base['report_type'])) 'report_type': 'All',
      if (!_hasFilterValue(base['group_by'])) 'group_by': 'All',
    });

    final List<Map<String, dynamic>> displayDateVariants = candidates
        .map(
          (Map<String, dynamic> candidate) => _withDisplayDateFilters(
            candidate,
            const <String>['from_date', 'to_date'],
          ),
        )
        .toList(growable: false);
    for (final Map<String, dynamic> candidate in displayDateVariants) {
      addCandidate(candidate);
    }

    return candidates;
  }

  Map<String, dynamic> _withDisplayDateFilters(
    Map<String, dynamic> source,
    List<String> dateKeys,
  ) {
    final Map<String, dynamic> candidate = Map<String, dynamic>.from(source);
    for (final String key in dateKeys) {
      final dynamic raw = candidate[key];
      if (raw is! String || raw.trim().isEmpty) {
        continue;
      }
      final DateTime? parsed = AppDateFormat.parseFlexibleDate(raw);
      if (parsed == null) {
        continue;
      }
      candidate[key] = AppDateFormat.formatDisplayDate(parsed);
    }
    return candidate;
  }

  Future<Map<String, dynamic>> _resolveHiddenFilters(
    AppReportDefinition definition,
    FrappeReportMetadata metadata, {
    Map<String, dynamic>? overrideFilters,
  }) async {
    final Map<String, dynamic> resolved = <String, dynamic>{};

    for (final FrappeReportFilterMetadata filter in metadata.filters) {
      final dynamic serverDefault = _resolveServerDefault(filter);
      if (_hasFilterValue(serverDefault)) {
        resolved[filter.fieldname] = serverDefault;
        continue;
      }

      final bool shouldApplySafeDefault = filter.hidden || filter.required;
      if (shouldApplySafeDefault) {
        final dynamic safeDefault = await _resolveSafeDefault(
          definition,
          filter,
        );
        if (_hasFilterValue(safeDefault)) {
          resolved[filter.fieldname] = safeDefault;
          continue;
        }
      }

      if (filter.required) {
        _logger.warning(
          'Report required filter unresolved -> ${definition.reportName} field=${filter.fieldname} label=${filter.label}. Continuing without an app-side default and letting the server resolve it.',
        );
      }
    }

    if (overrideFilters != null) {
      overrideFilters.forEach((String key, dynamic value) {
        if (_hasFilterValue(value)) {
          resolved[key] = value;
        }
      });
    }

    return resolved;
  }

  Future<FrappeReportResult> _runReport(
    String reportName, {
    required FrappeReportMetadata metadata,
    required Map<String, dynamic> filters,
  }) async {
    final Map<String, dynamic> args = <String, dynamic>{
      'report_name': reportName,
      'filters': jsonEncode(filters),
      'ignore_prepared_report': 1,
      if (metadata.areDefaultFilters != null)
        'are_default_filters': metadata.areDefaultFilters! ? 1 : 0,
      if (metadata.isTree) 'is_tree': 1,
      if ((metadata.parentField ?? '').trim().isNotEmpty)
        'parent_field': metadata.parentField!.trim(),
    };

    await _traceReportRequest(
      reportName,
      stage: 'run_get',
      method: 'GET',
      path: ApiConstants.queryReportRunPath,
      queryParameters: args,
    );

    try {
      final Response<dynamic> response = await _apiClient.getRaw(
        ApiConstants.queryReportRunPath,
        queryParameters: args,
        receiveTimeout: const Duration(seconds: 90),
      );
      final Map<String, dynamic> json =
          _asStringDynamicMap(response.data) ?? <String, dynamic>{};
      await _traceReportEvent(
        reportName,
        stage: 'run_get_success',
        extra: <String, dynamic>{
          'status': response.statusCode,
          'snippet': _payloadSnippet(response.data),
        },
      );
      return _parseReportResult(_selectRunReportPayload(json));
    } on DioException catch (getError) {
      await _traceReportEvent(
        reportName,
        stage: 'run_get_failed',
        extra: <String, dynamic>{
          'status': getError.response?.statusCode,
          'message':
              extractUsefulServerMessage(getError) ?? getError.toString(),
          'snippet': _payloadSnippet(getError.response?.data),
        },
      );

      await _traceReportRequest(
        reportName,
        stage: 'run_post_fallback',
        method: 'POST',
        path: ApiConstants.queryReportRunPath,
        data: args,
      );
      try {
        final Response<dynamic> response = await _apiClient.postRaw(
          ApiConstants.queryReportRunPath,
          data: args,
          receiveTimeout: const Duration(seconds: 90),
        );
        final Map<String, dynamic> json =
            _asStringDynamicMap(response.data) ?? <String, dynamic>{};
        await _traceReportEvent(
          reportName,
          stage: 'run_post_success',
          extra: <String, dynamic>{
            'status': response.statusCode,
            'snippet': _payloadSnippet(response.data),
          },
        );
        return _parseReportResult(_selectRunReportPayload(json));
      } on DioException catch (postError) {
        final String message =
            extractUsefulServerMessage(postError) ??
            extractUsefulServerMessage(getError) ??
            'Unable to load the report from the server.';
        await _traceReportEvent(
          reportName,
          stage: 'run_post_failed',
          extra: <String, dynamic>{
            'status': postError.response?.statusCode,
            'message': message,
            'snippet': _payloadSnippet(postError.response?.data),
          },
        );
        throw AppException(
          message: message,
          statusCode:
              postError.response?.statusCode ?? getError.response?.statusCode,
        );
      }
    }
  }

  AppException _toReportException(Object error) {
    if (error is AppException) {
      return error;
    }
    if (error is DioException) {
      return AppException(
        message:
            extractUsefulServerMessage(error) ??
            'Unable to load the report from the server.',
        statusCode: error.response?.statusCode,
      );
    }
    return AppException(message: error.toString());
  }

  void _ensureRequiredFiltersResolved(
    AppReportDefinition definition,
    FrappeReportMetadata metadata,
    Map<String, dynamic> filters,
  ) {
    for (final FrappeReportFilterMetadata filter in metadata.filters) {
      if (!filter.required) {
        continue;
      }
      if (_hasFilterValue(filters[filter.fieldname])) {
        continue;
      }
      throw AppException(
        message:
            'Missing required report filter: ${filter.label.isNotEmpty ? filter.label : filter.fieldname}.',
      );
    }

    _logger.debug(
      'Report hidden filters resolved -> ${definition.reportName} filters=${jsonEncode(filters)}',
    );
  }

  FrappeReportMetadata _parseReportMetadata(
    String reportName,
    dynamic payload,
  ) {
    if (payload is! Map) {
      return FrappeReportMetadata(
        reportName: reportName,
        filters: const <FrappeReportFilterMetadata>[],
      );
    }

    final List<FrappeReportFilterMetadata> filters = _parseFilterMetadata(
      payload['filters'] ?? payload['report_filters'],
    );

    return FrappeReportMetadata(
      reportName: reportName,
      filters: filters,
      isTree: _asBool(payload['is_tree']) || _asBool(payload['tree']),
      parentField: _asTrimmedString(payload['parent_field']),
      areDefaultFilters: _asNullableBool(payload['are_default_filters']),
    );
  }

  List<FrappeReportFilterMetadata> _parseFilterMetadata(dynamic raw) {
    dynamic payload = raw;
    if (payload is String) {
      final String trimmed = payload.trim();
      if (trimmed.startsWith('[') && trimmed.endsWith(']')) {
        try {
          payload = jsonDecode(trimmed);
        } catch (_) {
          return const <FrappeReportFilterMetadata>[];
        }
      } else {
        return const <FrappeReportFilterMetadata>[];
      }
    }

    if (payload is! List) {
      return const <FrappeReportFilterMetadata>[];
    }

    final List<FrappeReportFilterMetadata> filters =
        <FrappeReportFilterMetadata>[];
    for (final dynamic entry in payload) {
      final Map<String, dynamic>? row = _asStringDynamicMap(entry);
      if (row == null) {
        continue;
      }
      final String fieldname = _asTrimmedString(row['fieldname']);
      if (fieldname.isEmpty) {
        continue;
      }
      filters.add(
        FrappeReportFilterMetadata(
          fieldname: fieldname,
          label: _asTrimmedString(row['label']).isNotEmpty
              ? _asTrimmedString(row['label'])
              : fieldname,
          fieldtype: _asTrimmedString(row['fieldtype']),
          options: _asTrimmedString(row['options']),
          required: _asBool(row['reqd']) || _asBool(row['required']),
          hidden: _asBool(row['hidden']),
          defaultValue: row.containsKey('default') ? row['default'] : null,
        ),
      );
    }
    return filters;
  }

  FrappeReportMetadata _buildCompatibilityMetadata(String reportName) {
    switch (reportName) {
      case 'Available Batch Report':
        return const FrappeReportMetadata(
          reportName: 'Available Batch Report',
          filters: <FrappeReportFilterMetadata>[
            FrappeReportFilterMetadata(
              fieldname: 'company',
              label: 'Company',
              fieldtype: 'Link',
              options: 'Company',
              required: true,
              hidden: true,
            ),
            FrappeReportFilterMetadata(
              fieldname: 'date',
              label: 'Date',
              fieldtype: 'Date',
              required: true,
              hidden: true,
            ),
            FrappeReportFilterMetadata(
              fieldname: 'item_code',
              label: 'Item',
              fieldtype: 'Link',
              options: 'Item',
            ),
            FrappeReportFilterMetadata(
              fieldname: 'warehouse',
              label: 'Warehouse',
              fieldtype: 'Link',
              options: 'Warehouse',
            ),
            FrappeReportFilterMetadata(
              fieldname: 'warehouse_type',
              label: 'Warehouse Type',
              fieldtype: 'Link',
              options: 'Warehouse Type',
            ),
            FrappeReportFilterMetadata(
              fieldname: 'batch_no',
              label: 'Batch No',
              fieldtype: 'Link',
              options: 'Batch',
            ),
            FrappeReportFilterMetadata(
              fieldname: 'include_expired_batches',
              label: 'Include Expired Batches',
              fieldtype: 'Check',
              defaultValue: 0,
            ),
            FrappeReportFilterMetadata(
              fieldname: 'show_item_name',
              label: 'Show Item Name',
              fieldtype: 'Check',
              defaultValue: 0,
            ),
          ],
        );
      case 'BCN Sales Analysis by Qty':
      case 'BCN Sales Summary by Item':
      case 'BCN Sales Summary V2':
        return FrappeReportMetadata(
          reportName: reportName,
          filters: const <FrappeReportFilterMetadata>[
            FrappeReportFilterMetadata(
              fieldname: 'company',
              label: 'Company',
              fieldtype: 'Link',
              options: 'Company',
              required: true,
              hidden: true,
            ),
            FrappeReportFilterMetadata(
              fieldname: 'from_date',
              label: 'From Date',
              fieldtype: 'Date',
              required: true,
              hidden: true,
            ),
            FrappeReportFilterMetadata(
              fieldname: 'to_date',
              label: 'To Date',
              fieldtype: 'Date',
              required: true,
              hidden: true,
            ),
          ],
        );
      case 'BCN Payment Ledger':
        return const FrappeReportMetadata(
          reportName: 'BCN Payment Ledger',
          filters: <FrappeReportFilterMetadata>[
            FrappeReportFilterMetadata(
              fieldname: 'company',
              label: 'Company',
              fieldtype: 'Link',
              options: 'Company',
              required: true,
              hidden: true,
            ),
            FrappeReportFilterMetadata(
              fieldname: 'from_date',
              label: 'From Date',
              fieldtype: 'Date',
              required: true,
              hidden: true,
            ),
            FrappeReportFilterMetadata(
              fieldname: 'to_date',
              label: 'To Date',
              fieldtype: 'Date',
              required: true,
              hidden: true,
            ),
            FrappeReportFilterMetadata(
              fieldname: 'mode_of_payment',
              label: 'Mode of Payment',
              fieldtype: 'MultiSelectList',
              options: 'Mode of Payment',
              required: true,
            ),
            FrappeReportFilterMetadata(
              fieldname: 'options',
              label: 'Views',
              fieldtype: 'Select',
              options: '\nCategorized By Mode of Payment',
            ),
          ],
        );
      case 'BCN Stock Balance with Prices':
        return const FrappeReportMetadata(
          reportName: 'BCN Stock Balance with Prices',
          filters: <FrappeReportFilterMetadata>[
            FrappeReportFilterMetadata(
              fieldname: 'company',
              label: 'Company',
              fieldtype: 'Link',
              options: 'Company',
              required: true,
              hidden: true,
            ),
          ],
        );
      case 'BCN Sales Total by Customer with Invoice':
        return const FrappeReportMetadata(
          reportName: 'BCN Sales Total by Customer with Invoice',
          filters: <FrappeReportFilterMetadata>[
            FrappeReportFilterMetadata(
              fieldname: 'company',
              label: 'Company',
              fieldtype: 'Link',
              options: 'Company',
              required: true,
              hidden: true,
            ),
            FrappeReportFilterMetadata(
              fieldname: 'from_date',
              label: 'From Date',
              fieldtype: 'Date',
              required: true,
              hidden: true,
            ),
            FrappeReportFilterMetadata(
              fieldname: 'to_date',
              label: 'To Date',
              fieldtype: 'Date',
              required: true,
              hidden: true,
            ),
          ],
        );
    }

    return FrappeReportMetadata(
      reportName: reportName,
      filters: const <FrappeReportFilterMetadata>[],
    );
  }

  dynamic _resolveServerDefault(FrappeReportFilterMetadata filter) {
    if (!filter.hasDefaultValue) {
      return null;
    }

    final dynamic raw = filter.defaultValue;
    if (raw is bool) {
      return raw ? 1 : 0;
    }
    if (raw is num) {
      return raw;
    }
    if (raw is! String) {
      return raw;
    }

    final String text = raw.trim();
    if (text.isEmpty) {
      return null;
    }

    final String lower = text.toLowerCase();
    if (lower == 'today' ||
        lower.contains('get_today') ||
        lower.contains('today()')) {
      return _formatDate(DateTime.now());
    }
    if (lower.contains('month_start')) {
      return _formatDate(_firstDayOfCurrentMonth());
    }
    if (lower.contains('month_end')) {
      return _formatDate(_lastDayOfCurrentMonth());
    }
    return text;
  }

  Future<dynamic> _resolveSafeDefault(
    AppReportDefinition definition,
    FrappeReportFilterMetadata filter,
  ) async {
    final String fieldname = filter.fieldname.trim().toLowerCase();
    final String fieldtype = (filter.fieldtype ?? '').trim().toLowerCase();
    final String options = (filter.options ?? '').trim().toLowerCase();

    if (fieldname == 'company' || options == 'company') {
      final _ReportRuntimeDefaults defaults = await _fetchRuntimeDefaults(
        reportName: definition.reportName,
      );
      if (_hasFilterValue(defaults.company)) {
        return defaults.company;
      }
      final List<String> companies = await _fetchCompanyOptions(
        reportName: definition.reportName,
      );
      if (companies.isNotEmpty) {
        return companies.first;
      }
      return null;
    }

    if (fieldname == 'warehouse' ||
        fieldname.endsWith('_warehouse') ||
        options == 'warehouse') {
      final _ReportRuntimeDefaults defaults = await _fetchRuntimeDefaults(
        reportName: definition.reportName,
      );
      if (_hasFilterValue(defaults.warehouse)) {
        return defaults.warehouse;
      }
      final List<String> warehouses = await _fetchWarehouseOptions(
        reportName: definition.reportName,
      );
      if (warehouses.isNotEmpty) {
        return warehouses.first;
      }
      return null;
    }

    if (filter.hidden && fieldname == 'item_group' && fieldtype == 'select') {
      return 'All';
    }

    if (fieldtype == 'date' || fieldname.contains('date')) {
      if (fieldname == 'from_date' || fieldname.startsWith('from_')) {
        return _formatDate(_firstDayOfCurrentMonth());
      }
      if (fieldname == 'to_date' || fieldname.startsWith('to_')) {
        return _formatDate(DateTime.now());
      }
      if (fieldname == 'date' ||
          fieldname.endsWith('_date') ||
          fieldname == 'for_date' ||
          fieldname == 'posting_date' ||
          fieldname == 'as_on_date') {
        return _formatDate(DateTime.now());
      }
    }

    _logger.debug(
      'Report safe default skipped -> ${definition.reportName} field=${filter.fieldname}',
    );
    return null;
  }

  Future<_ReportRuntimeDefaults> _fetchRuntimeDefaults({
    required String reportName,
  }) async {
    final _CachedReportRuntimeDefaultsValue? cached = _runtimeDefaultsCache;
    if (cached != null && !cached.isExpired(const Duration(minutes: 10))) {
      return cached.value;
    }

    try {
      final _ReportRuntimeDefaults defaults = await _loadRuntimeDefaults(
        reportName: reportName,
      );
      await _traceReportEvent(
        reportName,
        stage: 'runtime_defaults_loaded',
        extra: <String, dynamic>{
          'company': defaults.company,
          'warehouse': defaults.warehouse,
        },
      );
      _runtimeDefaultsCache = _CachedReportRuntimeDefaultsValue(defaults);
      return defaults;
    } catch (error) {
      await _traceReportEvent(
        reportName,
        stage: 'runtime_defaults_failed',
        extra: <String, dynamic>{
          'message': extractUsefulServerMessage(error) ?? error.toString(),
        },
      );
      return const _ReportRuntimeDefaults();
    }
  }

  Future<_ReportRuntimeDefaults> _loadRuntimeDefaults({
    required String reportName,
  }) async {
    final session = await _storageService.getSession();
    final String username = session?.username.trim() ?? '';
    if (username.isEmpty) {
      return const _ReportRuntimeDefaults();
    }

    const int pageSize = 200;
    int offset = 0;
    final List<Map<String, dynamic>> profiles = <Map<String, dynamic>>[];

    while (true) {
      final Map<String, dynamic> queryParameters = <String, dynamic>{
        'fields': jsonEncode(<String>[
          'name',
          'company',
          'warehouse',
          'applicable_for_users',
        ]),
        'order_by': 'modified desc',
        'limit_start': offset,
        'limit_page_length': pageSize,
      };
      await _traceReportRequest(
        reportName,
        stage: 'pos_profile_lookup',
        method: 'GET',
        path: ApiConstants.posProfilePath,
        queryParameters: queryParameters,
      );
      final Map<String, dynamic> json = await _apiClient.get(
        ApiConstants.posProfilePath,
        queryParameters: queryParameters,
      );

      final List<Map<String, dynamic>> rows = _extractMapRows(json['data']);
      profiles.addAll(rows);

      if (rows.length < pageSize) {
        break;
      }
      offset += pageSize;
    }

    for (final Map<String, dynamic> row in profiles) {
      final List<String> users = _extractApplicableUsers(
        row['applicable_for_users'],
      );
      if (users.isNotEmpty && !users.contains(username)) {
        continue;
      }
      return _ReportRuntimeDefaults(
        company: _asTrimmedString(row['company']),
        warehouse: _asTrimmedString(row['warehouse']),
      );
    }

    if (profiles.isNotEmpty) {
      return _ReportRuntimeDefaults(
        company: _asTrimmedString(profiles.first['company']),
        warehouse: _asTrimmedString(profiles.first['warehouse']),
      );
    }

    return const _ReportRuntimeDefaults();
  }

  Future<List<String>> _fetchCompanyOptions({
    required String reportName,
  }) async {
    try {
      await _traceReportRequest(
        reportName,
        stage: 'company_lookup',
        method: 'GET',
        path: ApiConstants.companyPath,
        queryParameters: const <String, dynamic>{
          'order_by': 'name asc',
          'limit_page_length': 100,
          'fields': '["name"]',
        },
      );
      final List<Map<String, dynamic>> rows =
          await _getResourceListWithFieldFallback(
            path: ApiConstants.companyPath,
            fields: const <String>['name'],
            queryParameters: const <String, dynamic>{
              'order_by': 'name asc',
              'limit_page_length': 100,
            },
          );
      return rows
          .map((Map<String, dynamic> row) => _asTrimmedString(row['name']))
          .where((String value) => value.isNotEmpty)
          .toList(growable: false);
    } catch (error) {
      await _traceReportEvent(
        reportName,
        stage: 'company_lookup_failed',
        extra: <String, dynamic>{
          'message': extractUsefulServerMessage(error) ?? error.toString(),
        },
      );
      return const <String>[];
    }
  }

  Future<List<String>> _fetchWarehouseOptions({
    required String reportName,
  }) async {
    try {
      await _traceReportRequest(
        reportName,
        stage: 'warehouse_lookup',
        method: 'GET',
        path: ApiConstants.warehousePath,
        queryParameters: <String, dynamic>{
          'filters': jsonEncode(<List<dynamic>>[
            <dynamic>['Warehouse', 'is_group', '=', 0],
            <dynamic>['Warehouse', 'disabled', '=', 0],
          ]),
          'order_by': 'name asc',
          'limit_page_length': 200,
          'fields': '["name"]',
        },
      );
      final List<Map<String, dynamic>> rows =
          await _getResourceListWithFieldFallback(
            path: ApiConstants.warehousePath,
            fields: const <String>['name'],
            queryParameters: <String, dynamic>{
              'filters': jsonEncode(<List<dynamic>>[
                <dynamic>['Warehouse', 'is_group', '=', 0],
                <dynamic>['Warehouse', 'disabled', '=', 0],
              ]),
              'order_by': 'name asc',
              'limit_page_length': 200,
            },
          );
      return rows
          .map((Map<String, dynamic> row) => _asTrimmedString(row['name']))
          .where((String value) => value.isNotEmpty)
          .toList(growable: false);
    } catch (error) {
      await _traceReportEvent(
        reportName,
        stage: 'warehouse_lookup_failed',
        extra: <String, dynamic>{
          'message': extractUsefulServerMessage(error) ?? error.toString(),
        },
      );
      return const <String>[];
    }
  }

  Future<List<String>> _fetchItemOptions({
    required String reportName,
  }) async {
    try {
      await _traceReportRequest(
        reportName,
        stage: 'item_lookup',
        method: 'GET',
        path: ApiConstants.itemPath,
        queryParameters: const <String, dynamic>{
          'filters': '[["Item","disabled","=",0]]',
          'order_by': 'name asc',
          'limit_page_length': 500,
          'fields': '["name"]',
        },
      );
      final List<Map<String, dynamic>> rows =
          await _getResourceListWithFieldFallback(
            path: ApiConstants.itemPath,
            fields: const <String>['name'],
            queryParameters: const <String, dynamic>{
              'filters': '[["Item","disabled","=",0]]',
              'order_by': 'name asc',
              'limit_page_length': 500,
            },
          );
      return rows
          .map((Map<String, dynamic> row) => _asTrimmedString(row['name']))
          .where((String value) => value.isNotEmpty)
          .toList(growable: false);
    } catch (error) {
      await _traceReportEvent(
        reportName,
        stage: 'item_lookup_failed',
        extra: <String, dynamic>{
          'message': extractUsefulServerMessage(error) ?? error.toString(),
        },
      );
      return const <String>[];
    }
  }

  Future<List<String>> _fetchBrandOptions({
    required String reportName,
  }) async {
    try {
      await _traceReportRequest(
        reportName,
        stage: 'brand_lookup',
        method: 'GET',
        path: ApiConstants.brandPath,
        queryParameters: const <String, dynamic>{
          'order_by': 'name asc',
          'limit_page_length': 500,
          'fields': '["name"]',
        },
      );
      final List<Map<String, dynamic>> rows =
          await _getResourceListWithFieldFallback(
            path: ApiConstants.brandPath,
            fields: const <String>['name'],
            queryParameters: const <String, dynamic>{
              'order_by': 'name asc',
              'limit_page_length': 500,
            },
          );
      return rows
          .map((Map<String, dynamic> row) => _asTrimmedString(row['name']))
          .where((String value) => value.isNotEmpty)
          .toList(growable: false);
    } catch (error) {
      await _traceReportEvent(
        reportName,
        stage: 'brand_lookup_failed',
        extra: <String, dynamic>{
          'message': extractUsefulServerMessage(error) ?? error.toString(),
        },
      );
      return const <String>[];
    }
  }

  Future<List<String>> _fetchCustomerGroupOptions({
    required String reportName,
  }) async {
    try {
      await _traceReportRequest(
        reportName,
        stage: 'customer_group_lookup',
        method: 'GET',
        path: ApiConstants.customerGroupPath,
        queryParameters: <String, dynamic>{
          'filters': jsonEncode(<List<dynamic>>[
            <dynamic>['Customer Group', 'is_group', '=', 0],
          ]),
          'order_by': 'name asc',
          'limit_page_length': 500,
          'fields': '["name"]',
        },
      );
      final List<Map<String, dynamic>> rows =
          await _getResourceListWithFieldFallback(
            path: ApiConstants.customerGroupPath,
            fields: const <String>['name'],
            queryParameters: <String, dynamic>{
              'filters': jsonEncode(<List<dynamic>>[
                <dynamic>['Customer Group', 'is_group', '=', 0],
              ]),
              'order_by': 'name asc',
              'limit_page_length': 500,
            },
          );
      return rows
          .map((Map<String, dynamic> row) => _asTrimmedString(row['name']))
          .where((String value) => value.isNotEmpty)
          .toList(growable: false);
    } catch (error) {
      await _traceReportEvent(
        reportName,
        stage: 'customer_group_lookup_failed',
        extra: <String, dynamic>{
          'message': extractUsefulServerMessage(error) ?? error.toString(),
        },
      );
      return const <String>[];
    }
  }

  Future<List<String>> _fetchCustomerOptions({
    required String reportName,
  }) async {
    try {
      await _traceReportRequest(
        reportName,
        stage: 'customer_lookup',
        method: 'GET',
        path: ApiConstants.customerPath,
        queryParameters: const <String, dynamic>{
          'filters': '[["Customer","disabled","=",0]]',
          'order_by': 'name asc',
          'limit_page_length': 1000,
          'fields': '["name"]',
        },
      );
      final List<Map<String, dynamic>> rows =
          await _getResourceListWithFieldFallback(
            path: ApiConstants.customerPath,
            fields: const <String>['name'],
            queryParameters: const <String, dynamic>{
              'filters': '[["Customer","disabled","=",0]]',
              'order_by': 'name asc',
              'limit_page_length': 1000,
            },
          );
      return rows
          .map((Map<String, dynamic> row) => _asTrimmedString(row['name']))
          .where((String value) => value.isNotEmpty)
          .toList(growable: false);
    } catch (error) {
      await _traceReportEvent(
        reportName,
        stage: 'customer_lookup_failed',
        extra: <String, dynamic>{
          'message': extractUsefulServerMessage(error) ?? error.toString(),
        },
      );
      return const <String>[];
    }
  }

  Future<List<String>> _fetchPriceListOptions({
    required String reportName,
    required bool selling,
  }) async {
    final String stage = selling
        ? 'selling_price_list_lookup'
        : 'buying_price_list_lookup';
    final String failStage = selling
        ? 'selling_price_list_lookup_failed'
        : 'buying_price_list_lookup_failed';
    final String filterField = selling ? 'selling' : 'buying';
    try {
      await _traceReportRequest(
        reportName,
        stage: stage,
        method: 'GET',
        path: ApiConstants.priceListPath,
        queryParameters: <String, dynamic>{
          'filters': jsonEncode(<List<dynamic>>[
            <dynamic>['Price List', filterField, '=', 1],
            <dynamic>['Price List', 'enabled', '=', 1],
          ]),
          'order_by': 'name asc',
          'limit_page_length': 200,
          'fields': '["name"]',
        },
      );
      final List<Map<String, dynamic>> rows =
          await _getResourceListWithFieldFallback(
            path: ApiConstants.priceListPath,
            fields: const <String>['name'],
            queryParameters: <String, dynamic>{
              'filters': jsonEncode(<List<dynamic>>[
                <dynamic>['Price List', filterField, '=', 1],
                <dynamic>['Price List', 'enabled', '=', 1],
              ]),
              'order_by': 'name asc',
              'limit_page_length': 200,
            },
          );
      return rows
          .map((Map<String, dynamic> row) => _asTrimmedString(row['name']))
          .where((String value) => value.isNotEmpty)
          .toList(growable: false);
    } catch (error) {
      await _traceReportEvent(
        reportName,
        stage: failStage,
        extra: <String, dynamic>{
          'message': extractUsefulServerMessage(error) ?? error.toString(),
        },
      );
      return const <String>[];
    }
  }

  Future<List<String>> _fetchItemGroupOptions({
    required String reportName,
  }) async {
    try {
      await _traceReportRequest(
        reportName,
        stage: 'item_group_lookup',
        method: 'GET',
        path: ApiConstants.itemGroupPath,
        queryParameters: const <String, dynamic>{
          'order_by': 'name asc',
          'limit_page_length': 200,
          'fields': '["name"]',
        },
      );
      final List<Map<String, dynamic>> rows =
          await _getResourceListWithFieldFallback(
            path: ApiConstants.itemGroupPath,
            fields: const <String>['name'],
            queryParameters: const <String, dynamic>{
              'order_by': 'name asc',
              'limit_page_length': 200,
            },
          );
      return rows
          .map((Map<String, dynamic> row) => _asTrimmedString(row['name']))
          .where((String value) => value.isNotEmpty)
          .toList(growable: false);
    } catch (error) {
      await _traceReportEvent(
        reportName,
        stage: 'item_group_lookup_failed',
        extra: <String, dynamic>{
          'message': extractUsefulServerMessage(error) ?? error.toString(),
        },
      );
      return const <String>[];
    }
  }

  Future<List<String>> _fetchAccountOptions({
    required String reportName,
  }) async {
    try {
      await _traceReportRequest(
        reportName,
        stage: 'account_lookup',
        method: 'GET',
        path: ApiConstants.accountPath,
        queryParameters: <String, dynamic>{
          'filters': jsonEncode(<List<dynamic>>[
            <dynamic>['Account', 'is_group', '=', 0],
            <dynamic>['Account', 'disabled', '=', 0],
          ]),
          'order_by': 'name asc',
          'limit_page_length': 300,
          'fields': '["name"]',
        },
      );
      final List<Map<String, dynamic>> rows =
          await _getResourceListWithFieldFallback(
            path: ApiConstants.accountPath,
            fields: const <String>['name'],
            queryParameters: <String, dynamic>{
              'filters': jsonEncode(<List<dynamic>>[
                <dynamic>['Account', 'is_group', '=', 0],
                <dynamic>['Account', 'disabled', '=', 0],
              ]),
              'order_by': 'name asc',
              'limit_page_length': 300,
            },
          );
      return rows
          .map((Map<String, dynamic> row) => _asTrimmedString(row['name']))
          .where((String value) => value.isNotEmpty)
          .toList(growable: false);
    } catch (error) {
      await _traceReportEvent(
        reportName,
        stage: 'account_lookup_failed',
        extra: <String, dynamic>{
          'message': extractUsefulServerMessage(error) ?? error.toString(),
        },
      );
      return const <String>[];
    }
  }

  Future<List<String>> _fetchModeOfPaymentOptions({
    required String reportName,
    String? company,
  }) async {
    try {
      final Map<String, dynamic> filters = <String, dynamic>{
        'type': <dynamic>[
          'in',
          <String>['Cash', 'Bank'],
        ],
      };
      final String normalizedCompany = (company ?? '').trim();
      if (normalizedCompany.isNotEmpty) {
        filters['company'] = normalizedCompany;
      }
      await _traceReportRequest(
        reportName,
        stage: 'mode_of_payment_lookup',
        method: 'GET',
        path: _searchLinkPath,
        queryParameters: <String, dynamic>{
          'doctype': 'Mode of Payment',
          'txt': '',
          'page_length': 200,
          'ignore_user_permissions': 0,
          'filters': jsonEncode(filters),
        },
      );
      final Map<String, dynamic> response = await _apiClient.get(
        _searchLinkPath,
        queryParameters: <String, dynamic>{
          'doctype': 'Mode of Payment',
          'txt': '',
          'page_length': 200,
          'ignore_user_permissions': 0,
          'filters': jsonEncode(filters),
        },
      );
      final List<String> searchLinkOptions = _parseSearchLinkOptions(response);
      if (searchLinkOptions.isNotEmpty) {
        return searchLinkOptions;
      }

      final List<Map<String, dynamic>> rows =
          await _getResourceListWithFieldFallback(
            path: ApiConstants.modeOfPaymentPath,
            fields: const <String>[
              'name',
              'mode_of_payment',
              'type',
              'enabled',
            ],
            queryParameters: <String, dynamic>{
              'order_by': 'name asc',
              'limit_page_length': 200,
            },
          );
      return rows
          .where((Map<String, dynamic> row) {
            final String type = _asTrimmedString(row['type']);
            if (type.isNotEmpty && type != 'Cash' && type != 'Bank') {
              return false;
            }
            final dynamic enabled = row['enabled'];
            if (enabled == null) {
              return true;
            }
            return _asBool(enabled);
          })
          .map((Map<String, dynamic> row) {
            final String modeOfPayment = _asTrimmedString(
              row['mode_of_payment'],
            );
            if (modeOfPayment.isNotEmpty) {
              return modeOfPayment;
            }
            return _asTrimmedString(row['name']);
          })
          .where((String value) => value.isNotEmpty)
          .toList(growable: false);
    } catch (error) {
      await _traceReportEvent(
        reportName,
        stage: 'mode_of_payment_lookup_failed',
        extra: <String, dynamic>{
          'message': extractUsefulServerMessage(error) ?? error.toString(),
        },
      );
      return const <String>[];
    }
  }

  List<String> _parseSearchLinkOptions(Map<String, dynamic> json) {
    final dynamic root = json['message'] ?? json['results'] ?? json['data'];
    if (root is! List) {
      return const <String>[];
    }

    final Set<String> values = <String>{};
    for (final dynamic row in root) {
      if (row is Map<String, dynamic>) {
        final String primary = _cleanSearchLinkText(
          row['value'] as String? ?? row['name'] as String?,
        );
        if (primary.isNotEmpty) {
          values.add(primary);
        }
        continue;
      }
      if (row is List && row.isNotEmpty) {
        final String primary = _cleanSearchLinkText('${row.first}');
        if (primary.isNotEmpty) {
          values.add(primary);
        }
      }
    }
    return values.toList(growable: false);
  }

  String _cleanSearchLinkText(String? value) {
    return (value ?? '')
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll('&nbsp;', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  bool _shouldTraceReport(String reportName) =>
      _tracedReports.contains(reportName.trim());

  Future<void> _traceReportRequest(
    String reportName, {
    required String stage,
    required String method,
    required String path,
    Map<String, dynamic>? queryParameters,
    Object? data,
  }) async {
    if (!_shouldTraceReport(reportName)) {
      return;
    }
    final String url = await _buildRequestUrl(
      path,
      queryParameters: method.toUpperCase() == 'GET' ? queryParameters : null,
    );
    appTraceInfo(
      _logger,
      AppTraceDomain.report,
      scope: reportName,
      stage: stage,
      details: <String, dynamic>{
        'method': method,
        'url': url,
        'params': queryParameters,
        'body': data,
      },
    );
  }

  Future<void> _traceReportEvent(
    String reportName, {
    required String stage,
    Map<String, dynamic>? extra,
  }) async {
    if (!_shouldTraceReport(reportName)) {
      return;
    }
    appTraceInfo(
      _logger,
      AppTraceDomain.report,
      scope: reportName,
      stage: stage,
      details: extra,
    );
  }

  Future<String> _buildRequestUrl(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    final session = await _storageService.getSession();
    final String? preferredBaseUrl = await _storageService
        .getPreferredBaseUrl();
    final String baseUrl = (session?.baseUrl ?? preferredBaseUrl ?? '').trim();
    final Map<String, String> query = <String, String>{};
    queryParameters?.forEach((String key, dynamic value) {
      if (value != null) {
        query[key] = value.toString();
      }
    });

    if (baseUrl.isEmpty) {
      return Uri(
        path: path,
        queryParameters: query.isEmpty ? null : query,
      ).toString();
    }

    final Uri baseUri = Uri.parse(baseUrl);
    final Uri resolved = baseUri
        .resolve(path)
        .replace(queryParameters: query.isEmpty ? null : query);
    return resolved.toString();
  }

  FrappeReportResult _parseReportResult(dynamic payload) {
    final Map<String, dynamic> map =
        _asStringDynamicMap(payload) ?? <String, dynamic>{};
    final List<FrappeReportColumn> columns = _parseColumns(map['columns']);
    final List<List<dynamic>> rows = _parseRows(
      map['result'] ?? map['data'] ?? map['rows'],
      columns,
    );
    final List<FrappeReportSummaryItem> summary = _parseSummary(
      map['report_summary'] ?? map['summary'],
    );

    return FrappeReportResult(
      columns: columns.isNotEmpty ? columns : _deriveColumnsFromRows(rows),
      rows: rows,
      summary: summary,
      statusMessage: _asTrimmedString(map['message']).isNotEmpty
          ? _asTrimmedString(map['message'])
          : null,
    );
  }

  List<FrappeReportColumn> _parseColumns(dynamic raw) {
    if (raw is! List) {
      return const <FrappeReportColumn>[];
    }
    final List<FrappeReportColumn> columns = <FrappeReportColumn>[];
    for (final dynamic entry in raw) {
      if (entry is String) {
        final String label = entry.trim();
        if (label.isEmpty) {
          continue;
        }
        columns.add(FrappeReportColumn(label: label, fieldname: label));
        continue;
      }
      final Map<String, dynamic>? row = _asStringDynamicMap(entry);
      if (row == null) {
        continue;
      }
      final String label = _asTrimmedString(row['label']);
      final String fieldname = _asTrimmedString(row['fieldname']).isNotEmpty
          ? _asTrimmedString(row['fieldname'])
          : label;
      if (label.isEmpty && fieldname.isEmpty) {
        continue;
      }
      columns.add(
        FrappeReportColumn(
          label: label.isNotEmpty ? label : fieldname,
          fieldname: fieldname.isNotEmpty ? fieldname : label,
          fieldtype: _asTrimmedString(row['fieldtype']),
          options: _asTrimmedString(row['options']),
        ),
      );
    }
    return columns;
  }

  List<List<dynamic>> _parseRows(
    dynamic rawRows,
    List<FrappeReportColumn> columns,
  ) {
    if (rawRows is! List) {
      return const <List<dynamic>>[];
    }

    final List<List<dynamic>> rows = <List<dynamic>>[];
    for (final dynamic entry in rawRows) {
      if (entry is List) {
        rows.add(List<dynamic>.from(entry, growable: false));
        continue;
      }
      final Map<String, dynamic>? row = _asStringDynamicMap(entry);
      if (row == null) {
        continue;
      }
      final List<dynamic> values = columns
          .map(
            (FrappeReportColumn column) =>
                row[column.fieldname] ?? row[column.label],
          )
          .toList(growable: false);
      rows.add(values);
    }
    return rows;
  }

  List<FrappeReportColumn> _deriveColumnsFromRows(List<List<dynamic>> rows) {
    if (rows.isEmpty) {
      return const <FrappeReportColumn>[];
    }
    final int width = rows.first.length;
    return List<FrappeReportColumn>.generate(
      width,
      (int index) => FrappeReportColumn(
        label: 'Column ${index + 1}',
        fieldname: 'column_${index + 1}',
      ),
      growable: false,
    );
  }

  List<FrappeReportSummaryItem> _parseSummary(dynamic raw) {
    if (raw is! List) {
      return const <FrappeReportSummaryItem>[];
    }

    final List<FrappeReportSummaryItem> summary = <FrappeReportSummaryItem>[];
    for (final dynamic entry in raw) {
      final Map<String, dynamic>? row = _asStringDynamicMap(entry);
      if (row == null) {
        continue;
      }
      final String label = _asTrimmedString(row['label']);
      if (label.isEmpty) {
        continue;
      }
      summary.add(
        FrappeReportSummaryItem(
          label: label,
          value: row['value'],
          indicator: _asTrimmedString(row['indicator']),
        ),
      );
    }
    return summary;
  }

  Future<String> _buildCacheKeyAsync(
    String reportName,
    Map<String, dynamic> filters,
  ) async {
    final String username =
        (await _storageService.getSession())?.username.trim() ?? '__anon__';
    return '$username::$reportName::${jsonEncode(filters)}';
  }

  // Evict oldest entries when a cache exceeds the size cap.
  static void _evictIfNeeded<V>(Map<String, V> cache) {
    while (cache.length > _kMaxCacheEntries) {
      cache.remove(cache.keys.first);
    }
  }

  Future<List<Map<String, dynamic>>> _getResourceListWithFieldFallback({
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
        final Map<String, dynamic> json = await _apiClient.get(
          path,
          queryParameters: params,
        );
        return _extractMapRows(json['data']);
      } on DioException catch (error) {
        final String? blockedField = _extractBlockedField(error);
        if (blockedField != null && activeFields.remove(blockedField)) {
          continue;
        }
        if (blockedField != null &&
            orderBy != null &&
            orderBy.toLowerCase().contains(blockedField.toLowerCase())) {
          orderBy = null;
          continue;
        }
        rethrow;
      }
    }
  }

  List<Map<String, dynamic>> _extractMapRows(dynamic payload) {
    if (payload is List<dynamic>) {
      return payload
          .map(_asStringDynamicMap)
          .whereType<Map<String, dynamic>>()
          .toList(growable: false);
    }
    if (payload is Map<String, dynamic>) {
      return _extractMapRows(payload['data'] ?? payload['message']);
    }
    return const <Map<String, dynamic>>[];
  }

  Map<String, dynamic>? _asStringDynamicMap(dynamic raw) {
    if (raw is Map<String, dynamic>) {
      return raw;
    }
    if (raw is Map) {
      return raw.map(
        (dynamic key, dynamic value) =>
            MapEntry<String, dynamic>(key.toString(), value),
      );
    }
    return null;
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
      return value.values.map((dynamic entry) => entry.toString()).join(' ');
    }
    return value.toString();
  }

  String _payloadSnippet(dynamic value) {
    final String text = _toText(value).replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.length <= 240) {
      return text;
    }
    return '${text.substring(0, 240)}...';
  }

  String _asTrimmedString(dynamic value) => value?.toString().trim() ?? '';

  String? _firstNonEmpty(Iterable<String?> values) {
    for (final String? value in values) {
      if ((value ?? '').trim().isNotEmpty) {
        return value!.trim();
      }
    }
    return null;
  }

  bool _hasFilterValue(dynamic value) {
    if (value == null) {
      return false;
    }
    if (value is String) {
      return value.trim().isNotEmpty;
    }
    if (value is Iterable) {
      return value.isNotEmpty;
    }
    if (value is Map) {
      return value.isNotEmpty;
    }
    return true;
  }

  @visibleForTesting
  static dynamic selectRunReportPayload(Map<String, dynamic> json) {
    final dynamic message = json['message'];
    if (_looksLikeReportPayload(message)) {
      return message;
    }

    final dynamic data = json['data'];
    if (_looksLikeReportPayload(data)) {
      return data;
    }

    if (_looksLikeReportPayload(json)) {
      return json;
    }

    return message ?? data ?? json;
  }

  dynamic _selectRunReportPayload(Map<String, dynamic> json) {
    return selectRunReportPayload(json);
  }

  static bool _looksLikeReportPayload(dynamic payload) {
    if (payload is! Map) {
      return false;
    }
    return payload.containsKey('columns') ||
        payload.containsKey('result') ||
        payload.containsKey('rows') ||
        payload.containsKey('report_summary') ||
        payload.containsKey('summary');
  }

  bool _asBool(dynamic value) {
    if (value is bool) {
      return value;
    }
    if (value is num) {
      return value != 0;
    }
    final String text = _asTrimmedString(value).toLowerCase();
    return text == '1' || text == 'true' || text == 'yes';
  }

  bool? _asNullableBool(dynamic value) {
    if (value == null) {
      return null;
    }
    return _asBool(value);
  }

  DateTime _firstDayOfCurrentMonth() {
    final DateTime now = DateTime.now();
    return DateTime(now.year, now.month, 1);
  }

  DateTime _lastDayOfCurrentMonth() {
    final DateTime now = DateTime.now();
    return DateTime(now.year, now.month + 1, 0);
  }

  String _formatDate(DateTime value) {
    final String month = value.month.toString().padLeft(2, '0');
    final String day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$month-$day';
  }

  DateTime? _resolveSeedDate(FrappeReportFilterMetadata filter) {
    final dynamic value = _resolveServerDefault(filter);
    if (value is! String || value.trim().isEmpty) {
      return null;
    }
    return DateTime.tryParse(value.trim());
  }

  List<String> _extractApplicableUsers(dynamic value) {
    final List<Map<String, dynamic>> rows = _normalizeChildTableRows(value);
    if (rows.isEmpty) {
      return const <String>[];
    }

    final List<String> users = <String>[];
    for (final Map<String, dynamic> row in rows) {
      final String user = _asTrimmedString(row['user']);
      if (user.isNotEmpty) {
        users.add(user);
      }
    }
    return users.toSet().toList(growable: false);
  }

  List<Map<String, dynamic>> _normalizeChildTableRows(dynamic value) {
    if (value is List<dynamic>) {
      return value
          .map(_asStringDynamicMap)
          .whereType<Map<String, dynamic>>()
          .toList(growable: false);
    }

    if (value is String) {
      final String normalized = value.trim();
      if (normalized.isEmpty) {
        return const <Map<String, dynamic>>[];
      }
      try {
        final dynamic decoded = jsonDecode(normalized);
        if (decoded is List<dynamic>) {
          return decoded
              .map(_asStringDynamicMap)
              .whereType<Map<String, dynamic>>()
              .toList(growable: false);
        }
      } catch (_) {
        return const <Map<String, dynamic>>[];
      }
    }

    return const <Map<String, dynamic>>[];
  }
}

class _CachedReportMetadataValue {
  _CachedReportMetadataValue(this.value) : storedAt = DateTime.now();

  final FrappeReportMetadata value;
  final DateTime storedAt;

  bool isExpired(Duration ttl) => DateTime.now().difference(storedAt) > ttl;
}

class _CachedReportResultValue {
  _CachedReportResultValue(this.result) : storedAt = DateTime.now();

  final FrappeReportResult result;
  final DateTime storedAt;

  bool isExpired(Duration ttl) => DateTime.now().difference(storedAt) > ttl;
}

class _CachedReportRuntimeDefaultsValue {
  _CachedReportRuntimeDefaultsValue(this.value) : storedAt = DateTime.now();

  final _ReportRuntimeDefaults value;
  final DateTime storedAt;

  bool isExpired(Duration ttl) => DateTime.now().difference(storedAt) > ttl;
}

class _ReportRuntimeDefaults {
  const _ReportRuntimeDefaults({this.company, this.warehouse});

  final String? company;
  final String? warehouse;
}
