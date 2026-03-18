import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exception_mapper.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/network/dio_factory.dart';
import '../../../../core/network/frappe_api_client.dart';
import '../../../../core/network/frappe_document_action_service.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../../core/utils/number_display.dart';
import '../../domain/entities/sales_invoice_entity.dart';
import '../state/sales_invoices_state.dart';

final salesInvoicesApiClientProvider = Provider<FrappeApiClient>((Ref ref) {
  return FrappeApiClient(
    storageService: ref.watch(secureStorageServiceProvider),
    dioFactory: DioFactory(ref.watch(appLoggerProvider)),
  );
});

final salesInvoicesControllerProvider =
    StateNotifierProvider<SalesInvoicesController, SalesInvoicesState>((
      Ref ref,
    ) {
      return SalesInvoicesController(ref.watch(salesInvoicesApiClientProvider));
    });

final salesInvoiceDetailProvider =
    FutureProvider.family<SalesInvoiceEntity, String>((Ref ref, String id) {
      return ref
          .watch(salesInvoicesControllerProvider.notifier)
          .getSalesInvoiceDetail(id);
    });

class SalesInvoicesController extends StateNotifier<SalesInvoicesState> {
  SalesInvoicesController(this._apiClient)
    : _documentActionService = FrappeDocumentActionService(_apiClient),
      super(const SalesInvoicesState.initial());

  final FrappeApiClient _apiClient;
  final FrappeDocumentActionService _documentActionService;
  Timer? _searchDebounce;
  static const Duration _optionsCacheTtl = Duration(minutes: 5);
  static _TimedCacheEntry<List<SalesInvoiceCustomerOption>>?
  _customerOptionsCache;
  static _TimedCacheEntry<List<String>>? _currencyOptionsCache;
  static _TimedCacheEntry<List<String>>? _priceListOptionsCache;
  static _TimedCacheEntry<Map<String, String>>? _priceListCurrencyMapCache;
  static _TimedCacheEntry<List<String>>? _warehouseOptionsCache;
  static _TimedCacheEntry<List<String>>? _modeOfPaymentOptionsCache;
  static _TimedCacheEntry<List<SalesInvoiceItemOption>>? _itemOptionsCache;

  Future<void> loadSalesInvoices() async {
    state = state.copyWith(
      status: SalesInvoicesStatus.loading,
      errorMessage: null,
    );

    try {
      final Map<String, dynamic> params = <String, dynamic>{
        'fields': jsonEncode(ApiConstants.salesInvoiceFields),
        'order_by': 'modified desc',
        'limit_page_length': 100,
      };

      final String search = state.searchQuery.trim();
      if (search.isNotEmpty) {
        params['or_filters'] = jsonEncode(<List<dynamic>>[
          <dynamic>['name', 'like', '%$search%'],
          <dynamic>['customer', 'like', '%$search%'],
          <dynamic>['status', 'like', '%$search%'],
        ]);
      }

      final Map<String, dynamic> json = await _apiClient.get(
        ApiConstants.salesInvoicePath,
        queryParameters: params,
      );

      final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
      final List<SalesInvoiceEntity> salesInvoices = raw
          .whereType<Map<String, dynamic>>()
          .map(_mapSalesInvoice)
          .toList(growable: false);

      state = state.copyWith(
        status: salesInvoices.isEmpty
            ? SalesInvoicesStatus.empty
            : SalesInvoicesStatus.success,
        salesInvoices: salesInvoices,
      );
    } catch (error) {
      state = state.copyWith(
        status: SalesInvoicesStatus.error,
        errorMessage: _toFailure(error).message,
      );
    }
  }

  void onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      final String normalized = value.trim();
      state = state.copyWith(searchQuery: normalized);
      unawaited(loadSalesInvoices());
    });
  }

  Future<SalesInvoiceEntity> getSalesInvoiceDetail(String id) async {
    final Map<String, dynamic> json = await _apiClient.get(
      '${ApiConstants.salesInvoicePath}/${Uri.encodeComponent(id)}',
      queryParameters: <String, dynamic>{
        'fields': jsonEncode(<String>[
          ...ApiConstants.salesInvoiceFields,
          'items',
          'payments',
        ]),
      },
    );
    final Map<String, dynamic> data =
        (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    return _mapSalesInvoice(data);
  }

  Future<List<SalesInvoiceCustomerOption>> fetchCustomerOptions() async {
    final List<SalesInvoiceCustomerOption>? cached = _freshCustomerCache(
      _customerOptionsCache,
    );
    if (cached != null) {
      return cached;
    }

    final List<SalesInvoiceCustomerOption> values =
        await _fetchAllCustomerOptions(orderBy: 'customer_name asc, name asc');
    _customerOptionsCache = _TimedCacheEntry<List<SalesInvoiceCustomerOption>>(
      List<SalesInvoiceCustomerOption>.unmodifiable(values),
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

  Future<List<SalesInvoiceItemOption>> fetchItemOptions() async {
    final List<SalesInvoiceItemOption>? cached = _freshItemCache(
      _itemOptionsCache,
    );
    if (cached != null) {
      return cached;
    }

    List<SalesInvoiceItemOption> options = const <SalesInvoiceItemOption>[];
    const List<List<dynamic>> sellableItemFilters = <List<dynamic>>[
      <dynamic>['Item', 'disabled', '=', 0],
      <dynamic>['Item', 'is_sales_item', '=', 1],
    ];

    try {
      options = await _fetchAllItemOptions(
        fields: <String>['name', 'item_code', 'item_name'],
        orderBy: 'item_name asc',
        filters: sellableItemFilters,
      );
    } catch (_) {
      options = const <SalesInvoiceItemOption>[];
    }

    if (options.isEmpty) {
      try {
        options = await _fetchAllItemOptions(
          fields: <String>['name', 'item_code'],
          orderBy: 'item_code asc',
          filters: sellableItemFilters,
        );
      } catch (_) {
        options = const <SalesInvoiceItemOption>[];
      }
    }

    if (options.isEmpty) {
      try {
        final List<String> names = await _fetchAllFieldOptions(
          endpoint: ApiConstants.itemPath,
          fieldName: 'name',
          orderBy: 'name asc',
          filters: sellableItemFilters,
        );
        options = names
            .map(
              (String name) => SalesInvoiceItemOption(
                value: name,
                label: name,
                itemCode: name,
              ),
            )
            .toList(growable: false);
      } catch (_) {
        options = const <SalesInvoiceItemOption>[];
      }
    }

    if (options.isEmpty) {
      return const <SalesInvoiceItemOption>[];
    }

    Map<String, String> barcodeByItem = const <String, String>{};
    try {
      barcodeByItem = await _fetchAllItemBarcodes(filters: sellableItemFilters);
    } catch (_) {
      barcodeByItem = const <String, String>{};
    }

    if (barcodeByItem.isEmpty) {
      _itemOptionsCache = _TimedCacheEntry<List<SalesInvoiceItemOption>>(
        List<SalesInvoiceItemOption>.unmodifiable(options),
      );
      return options;
    }

    final List<SalesInvoiceItemOption> values = options
        .map((SalesInvoiceItemOption option) {
          final String barcode =
              barcodeByItem[option.itemCode] ??
              barcodeByItem[option.value] ??
              (option.barcode ?? '');
          return SalesInvoiceItemOption(
            value: option.value,
            label: option.label,
            itemCode: option.itemCode,
            barcode: barcode.trim().isEmpty ? null : barcode.trim(),
          );
        })
        .toList(growable: false);
    _itemOptionsCache = _TimedCacheEntry<List<SalesInvoiceItemOption>>(
      List<SalesInvoiceItemOption>.unmodifiable(values),
    );
    return values;
  }

  Future<Map<String, double>> fetchItemRateMap({
    required String priceList,
    required Iterable<String> itemCodes,
  }) async {
    final String normalizedPriceList = priceList.trim();
    final List<String> normalizedCodes = itemCodes
        .map((String value) => value.trim())
        .where((String value) => value.isNotEmpty)
        .toSet()
        .toList(growable: false);

    if (normalizedPriceList.isEmpty || normalizedCodes.isEmpty) {
      return const <String, double>{};
    }

    try {
      final Map<String, dynamic> json = await _apiClient.get(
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

      final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
      final Map<String, double> result = <String, double>{};

      for (final Map<String, dynamic> row
          in raw.whereType<Map<String, dynamic>>()) {
        final String code = (row['item_code'] as String? ?? '').trim();
        if (code.isEmpty || result.containsKey(code)) {
          continue;
        }
        final double? rate = _toDouble(row['price_list_rate']);
        if (rate == null) {
          continue;
        }
        result[code] = rate;
      }

      return result;
    } catch (_) {
      return const <String, double>{};
    }
  }

  Future<Failure?> createSalesInvoice({
    String? salesInvoiceId,
    String? amendedFrom,
    required String customer,
    required String postingDate,
    required String currency,
    required String priceList,
    String? sourceWarehouse,
    required bool updateStock,
    required bool isPos,
    String? paymentMode,
    double? paymentAmount,
    required List<SalesInvoiceLineInput> lines,
  }) async {
    try {
      final String id = (salesInvoiceId ?? '').trim();
      final String normalizedAmendedFrom = (amendedFrom ?? '').trim();
      final String normalizedWarehouse = (sourceWarehouse ?? '').trim();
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
        'customer': customer.trim(),
        'posting_date': postingDate.trim(),
        'due_date': postingDate.trim(),
        'currency': currency.trim(),
        'selling_price_list': priceList.trim(),
        'update_stock': updateStock ? 1 : 0,
        'is_pos': isPos ? 1 : 0,
        if (normalizedWarehouse.isNotEmpty)
          'set_warehouse': normalizedWarehouse,
        if (isPos)
          'payments': _buildPaymentsPayload(paymentMode, paymentAmount),
        'items': linePayload,
      };

      final Map<String, dynamic> created = await _apiClient.post(
        ApiConstants.salesInvoicePath,
        data: payload,
      );
      _extractDocumentName(created, fallback: id);
      await loadSalesInvoices();
      return null;
    } catch (error) {
      return _toFailure(
        error,
        fallbackMessage:
            'ERPNext rejected Sales Invoice. Please check currency, item price/rate, POS payment details, receivable account, and tax/company setup.',
      );
    }
  }

  Future<Failure?> updateSalesInvoice({
    required String id,
    required String customer,
    required String postingDate,
    required String currency,
    required String priceList,
    String? sourceWarehouse,
    required bool updateStock,
    required bool isPos,
    String? paymentMode,
    double? paymentAmount,
    required List<SalesInvoiceLineInput> lines,
  }) async {
    try {
      final String normalizedWarehouse = (sourceWarehouse ?? '').trim();
      final List<Map<String, dynamic>> linePayload = lines
          .map(
            (SalesInvoiceLineInput line) =>
                line.toPayload(defaultWarehouse: normalizedWarehouse),
          )
          .toList(growable: false);

      final Map<String, dynamic> payload = <String, dynamic>{
        'customer': customer.trim(),
        'posting_date': postingDate.trim(),
        'due_date': postingDate.trim(),
        'currency': currency.trim(),
        'selling_price_list': priceList.trim(),
        'update_stock': updateStock ? 1 : 0,
        'is_pos': isPos ? 1 : 0,
        if (normalizedWarehouse.isNotEmpty)
          'set_warehouse': normalizedWarehouse,
        'payments': isPos
            ? _buildPaymentsPayload(paymentMode, paymentAmount)
            : <Map<String, dynamic>>[],
        'items': linePayload,
      };

      await _apiClient.put(
        '${ApiConstants.salesInvoicePath}/${Uri.encodeComponent(id)}',
        data: payload,
      );
      await loadSalesInvoices();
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
      await loadSalesInvoices();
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
      await loadSalesInvoices();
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
      await loadSalesInvoices();
      return null;
    } catch (error) {
      return _toFailure(
        error,
        fallbackMessage:
            'ERPNext could not delete this Sales Invoice. Only draft or cancelled invoices can be deleted, and linked records must be removed first.',
      );
    }
  }

  Failure _toFailure(Object error, {String? fallbackMessage}) {
    final Failure failure = error is Failure
        ? error
        : mapExceptionToFailure(error);

    final String message = failure.message.trim().toLowerCase();
    if (failure is ServerFailure &&
        (message.isEmpty ||
            message == 'server error' ||
            message.contains('status code of 500'))) {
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
    return (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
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
    final String normalizedWarehouse = warehouse.trim();
    if (normalizedWarehouse.isEmpty || lines.isEmpty) {
      return const SalesInvoiceStockValidationResult.valid();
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
      return const SalesInvoiceStockValidationResult.valid();
    }

    final Map<String, _SalesInvoiceItemStockMeta> itemMetaByCode =
        await _fetchItemStockMetaMap(requiredByItem.keys);
    final List<String> stockItemCodes = requiredByItem.keys
        .where(
          (String itemCode) => (itemMetaByCode[itemCode]?.isStockItem ?? true),
        )
        .toList(growable: false);

    if (stockItemCodes.isEmpty) {
      return const SalesInvoiceStockValidationResult.valid();
    }

    final Map<String, double> availableByItem = await _fetchWarehouseActualQtyMap(
      warehouse: normalizedWarehouse,
      itemCodes: stockItemCodes,
    );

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
      return SalesInvoiceStockValidationResult.invalid(
        'Insufficient stock for $label. Required: ${NumberDisplay.decimal(requiredQty)}. Available: ${NumberDisplay.decimal(availableQty)}.',
      );
    }

    return const SalesInvoiceStockValidationResult.valid();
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

  Future<List<SalesInvoiceItemOption>> _fetchAllItemOptions({
    required List<String> fields,
    required String orderBy,
    List<List<dynamic>>? filters,
  }) async {
    const int pageSize = 200;
    int offset = 0;
    final Map<String, SalesInvoiceItemOption> byValue =
        <String, SalesInvoiceItemOption>{};

    while (true) {
      final Map<String, dynamic> json = await _getWithFieldFallback(
        path: ApiConstants.itemPath,
        fields: fields,
        queryParameters: <String, dynamic>{
          'fields': jsonEncode(fields),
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
        final String value = (row['name'] as String? ?? '').trim();
        if (value.isEmpty) {
          continue;
        }

        final String itemCode = (row['item_code'] as String? ?? '').trim();
        final String itemName = (row['item_name'] as String? ?? '').trim();
        final String barcode = _resolveBarcodeFromRow(row);
        final String lead = itemCode.isNotEmpty ? itemCode : value;
        final String label = itemName.isNotEmpty && itemName != lead
            ? '$lead - $itemName'
            : lead;

        byValue[lead] = SalesInvoiceItemOption(
          value: lead,
          label: label,
          itemCode: lead,
          barcode: barcode,
        );
      }

      if (rows.length < pageSize) {
        break;
      }
      offset += pageSize;
    }

    final List<SalesInvoiceItemOption> result = byValue.values.toList(
      growable: false,
    );
    result.sort(
      (SalesInvoiceItemOption a, SalesInvoiceItemOption b) =>
          a.label.toLowerCase().compareTo(b.label.toLowerCase()),
    );
    return result;
  }

  Future<Map<String, String>> _fetchAllItemBarcodes({
    List<List<dynamic>>? filters,
  }) async {
    const int pageSize = 200;
    int offset = 0;
    final Map<String, String> byItem = <String, String>{};

    while (true) {
      final Map<String, dynamic> json = await _getWithFieldFallback(
        path: ApiConstants.itemPath,
        fields: <String>['name', 'item_code', 'barcode', 'barcodes'],
        queryParameters: <String, dynamic>{
          'order_by': 'modified desc',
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
        final String barcode = _resolveBarcodeFromRow(row);
        if (barcode.isEmpty) {
          continue;
        }
        final String name = (row['name'] as String? ?? '').trim();
        final String itemCode = (row['item_code'] as String? ?? '').trim();
        if (itemCode.isNotEmpty) {
          byItem[itemCode] = barcode;
        }
        if (name.isNotEmpty) {
          byItem[name] = barcode;
        }
      }

      if (rows.length < pageSize) {
        break;
      }
      offset += pageSize;
    }

    return byItem;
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

  Future<List<SalesInvoiceCustomerOption>> _fetchAllCustomerOptions({
    required String orderBy,
  }) async {
    const int pageSize = 200;
    int offset = 0;
    final Map<String, SalesInvoiceCustomerOption> byValue =
        <String, SalesInvoiceCustomerOption>{};

    while (true) {
      final Map<String, dynamic> json = await _apiClient.get(
        ApiConstants.customerPath,
        queryParameters: <String, dynamic>{
          'fields': jsonEncode(<String>['name', 'customer_name']),
          'order_by': orderBy,
          'limit_start': offset,
          'limit_page_length': pageSize,
        },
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
        final String customerName =
            (row['customer_name'] as String? ?? '').trim();
        final String label = customerName.isNotEmpty && customerName != value
            ? '$customerName - $value'
            : value;
        byValue[value] = SalesInvoiceCustomerOption(
          value: value,
          label: label,
        );
      }

      if (rows.length < pageSize) {
        break;
      }
      offset += pageSize;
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

  String _resolveBarcodeFromRow(Map<String, dynamic> row) {
    final String direct = (row['barcode'] as String? ?? '').trim();
    if (direct.isNotEmpty) {
      return direct;
    }

    final dynamic childRows = row['barcodes'];
    if (childRows is List) {
      for (final dynamic child in childRows) {
        if (child is Map<String, dynamic>) {
          final String value = (child['barcode'] as String? ?? '').trim();
          if (value.isNotEmpty) {
            return value;
          }
        } else if (child is Map) {
          final String value = (child['barcode'] as String? ?? '').trim();
          if (value.isNotEmpty) {
            return value;
          }
        }
      }
    }

    return '';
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

  List<SalesInvoiceItemOption>? _freshItemCache(
    _TimedCacheEntry<List<SalesInvoiceItemOption>>? cache,
  ) {
    if (cache == null || cache.isExpired(_optionsCacheTtl)) {
      return null;
    }
    return List<SalesInvoiceItemOption>.from(cache.value, growable: false);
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
}

List<Map<String, dynamic>> _buildPaymentsPayload(
  String? paymentMode,
  double? paymentAmount,
) {
  final String normalizedMode = (paymentMode ?? '').trim();
  if (normalizedMode.isEmpty || paymentAmount == null || paymentAmount <= 0) {
    return const <Map<String, dynamic>>[];
  }
  return <Map<String, dynamic>>[
    <String, dynamic>{
      'mode_of_payment': normalizedMode,
      'amount': paymentAmount,
    },
  ];
}

class SalesInvoiceItemOption {
  const SalesInvoiceItemOption({
    required this.value,
    required this.label,
    required this.itemCode,
    this.barcode,
  });

  final String value;
  final String label;
  final String itemCode;
  final String? barcode;
}

class SalesInvoiceStockValidationResult {
  const SalesInvoiceStockValidationResult._({
    required this.isValid,
    this.message,
  });

  const SalesInvoiceStockValidationResult.valid()
    : this._(isValid: true);

  const SalesInvoiceStockValidationResult.invalid(String message)
    : this._(isValid: false, message: message);

  final bool isValid;
  final String? message;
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
    this.rate,
    this.warehouse,
  });

  final String itemCode;
  final double qty;
  final double? rate;
  final String? warehouse;

  Map<String, dynamic> toPayload({String? defaultWarehouse}) {
    final String normalizedWarehouse = (warehouse ?? defaultWarehouse ?? '')
        .trim();
    return <String, dynamic>{
      'item_code': itemCode.trim(),
      'qty': qty,
      if (rate case final double lineRate) 'rate': lineRate,
      if (normalizedWarehouse.isNotEmpty) 'warehouse': normalizedWarehouse,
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
          qty: _toDouble(row['qty']) ?? 1,
          rate: _toDouble(row['rate']),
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
  );

  return SalesInvoiceEntity(
    id: (data['name'] as String?) ?? '',
    docstatus: docstatus,
    customer: (data['customer'] as String?) ?? '',
    postingDate: _toDate(data['posting_date']),
    currency: (data['currency'] as String? ?? '').trim(),
    priceList: (data['selling_price_list'] as String? ?? '').trim(),
    sourceWarehouse: (data['set_warehouse'] as String? ?? '').trim(),
    updateStock: _toBool(data['update_stock']),
    isPos: _toBool(data['is_pos']),
    paymentMode: paymentMode,
    paymentAmount: paymentAmount,
    grandTotal: _toDouble(data['grand_total']) ?? 0,
    status: status,
    amendedFrom: (data['amended_from'] as String? ?? '').trim(),
    items: items,
    creation: _toDate(data['creation']),
    modified: _toDate(data['modified']),
  );
}

String _resolveSalesInvoiceStatus(String rawStatus, int docstatus) {
  final String normalized = rawStatus.trim();
  if (docstatus == 2) {
    return 'Cancelled';
  }
  if (docstatus == 1) {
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
