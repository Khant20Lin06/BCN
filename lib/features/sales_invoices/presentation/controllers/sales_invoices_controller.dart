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
import '../../../../core/storage/secure_storage_service.dart';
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
    : super(const SalesInvoicesState.initial());

  static const List<String> _defaultStatusOptions = <String>[
    'Draft',
    'Submitted',
    'Paid',
  ];

  final FrappeApiClient _apiClient;
  Timer? _searchDebounce;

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
    return _fetchAllCustomerOptions(orderBy: 'customer_name asc, name asc');
  }

  Future<List<String>> fetchCurrencyOptions() async {
    try {
      return _fetchAllFieldOptions(
        endpoint: ApiConstants.currencyPath,
        fieldName: 'name',
        orderBy: 'name asc',
        filters: const <List<dynamic>>[
          <dynamic>['Currency', 'enabled', '=', 1],
        ],
      );
    } catch (_) {
      return _fetchAllFieldOptions(
        endpoint: ApiConstants.currencyPath,
        fieldName: 'name',
        orderBy: 'name asc',
      );
    }
  }

  Future<List<String>> fetchPriceListOptions() async {
    try {
      return _fetchAllFieldOptions(
        endpoint: ApiConstants.priceListPath,
        fieldName: 'name',
        orderBy: 'name asc',
        filters: const <List<dynamic>>[
          <dynamic>['Price List', 'selling', '=', 1],
          <dynamic>['Price List', 'enabled', '=', 1],
        ],
      );
    } catch (_) {
      return _fetchAllFieldOptions(
        endpoint: ApiConstants.priceListPath,
        fieldName: 'name',
        orderBy: 'name asc',
      );
    }
  }

  Future<Map<String, String>> fetchPriceListCurrencyMap() async {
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
        return sellingEnabled;
      }
    } catch (_) {
      // Fallback to unfiltered list below.
    }

    return _fetchAllFieldValueMap(
      endpoint: ApiConstants.priceListPath,
      keyField: 'name',
      valueField: 'currency',
      orderBy: 'name asc',
    );
  }

  Future<List<String>> fetchWarehouseOptions() async {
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
    return all
        .where(
          (String name) =>
              !name.trim().toLowerCase().startsWith('all warehouses'),
        )
        .toList(growable: false);
  }

  Future<List<String>> fetchModeOfPaymentOptions() async {
    try {
      return _fetchAllFieldOptions(
        endpoint: ApiConstants.modeOfPaymentPath,
        fieldName: 'name',
        orderBy: 'name asc',
        filters: const <List<dynamic>>[
          <dynamic>['Mode of Payment', 'enabled', '=', 1],
        ],
      );
    } catch (_) {
      return _fetchAllFieldOptions(
        endpoint: ApiConstants.modeOfPaymentPath,
        fieldName: 'name',
        orderBy: 'name asc',
      );
    }
  }

  Future<List<SalesInvoiceItemOption>> fetchItemOptions() async {
    try {
      return _fetchAllItemOptions(
        fields: <String>['name', 'item_code', 'item_name'],
        orderBy: 'item_name asc',
      );
    } catch (_) {
      // Fallback for sites where item_name/item_code field access is restricted.
      final List<String> names = await _fetchAllFieldOptions(
        endpoint: ApiConstants.itemPath,
        fieldName: 'name',
        orderBy: 'name asc',
      );
      return names
          .map(
            (String name) => SalesInvoiceItemOption(value: name, label: name),
          )
          .toList(growable: false);
    }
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

  Future<List<String>> fetchStatusOptions() async {
    return List<String>.from(_defaultStatusOptions);
  }

  Future<Failure?> createSalesInvoice({
    String? salesInvoiceId,
    required String customer,
    required String postingDate,
    required String currency,
    required String priceList,
    String? sourceWarehouse,
    required bool isPos,
    String? paymentMode,
    double? paymentAmount,
    String? requestedStatus,
    required List<SalesInvoiceLineInput> lines,
  }) async {
    try {
      final String id = (salesInvoiceId ?? '').trim();
      final String normalizedWarehouse = (sourceWarehouse ?? '').trim();
      final List<Map<String, dynamic>> linePayload = lines
          .map(
            (SalesInvoiceLineInput line) =>
                line.toPayload(defaultWarehouse: normalizedWarehouse),
          )
          .toList(growable: false);

      final Map<String, dynamic> payload = <String, dynamic>{
        if (id.isNotEmpty) 'name': id,
        'customer': customer.trim(),
        'posting_date': postingDate.trim(),
        'due_date': postingDate.trim(),
        'currency': currency.trim(),
        'selling_price_list': priceList.trim(),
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
      final String targetId = _extractDocumentName(created, fallback: id);
      if (_shouldSubmitForStatus(requestedStatus)) {
        await _submitSalesInvoice(targetId);
      }
      await loadSalesInvoices();
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Future<Failure?> updateSalesInvoice({
    required String id,
    required String customer,
    required String postingDate,
    required String currency,
    required String priceList,
    String? sourceWarehouse,
    required bool isPos,
    String? paymentMode,
    double? paymentAmount,
    String? requestedStatus,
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
      if (_shouldSubmitForStatus(requestedStatus)) {
        await _submitSalesInvoice(id);
      }
      await loadSalesInvoices();
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Future<Failure?> deleteSalesInvoice(String id) async {
    try {
      await _apiClient.delete(
        '${ApiConstants.salesInvoicePath}/${Uri.encodeComponent(id)}',
      );
      await loadSalesInvoices();
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Failure _toFailure(Object error) {
    final Failure failure = error is Failure
        ? error
        : mapExceptionToFailure(error);

    final String message = failure.message.trim().toLowerCase();
    if (failure is ServerFailure &&
        (message.isEmpty ||
            message == 'server error' ||
            message.contains('status code of 500'))) {
      return const ValidationFailure(
        message:
            'ERPNext rejected Sales Invoice. Please check currency, item price/rate, POS payment details, receivable account, and tax/company setup.',
      );
    }
    return failure;
  }

  bool _shouldSubmitForStatus(String? requestedStatus) {
    final String normalized = (requestedStatus ?? '').trim().toLowerCase();
    return normalized == 'submitted' || normalized == 'paid';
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

  Future<void> _submitSalesInvoice(String name) async {
    final String normalized = name.trim();
    if (normalized.isEmpty) {
      return;
    }

    for (int attempt = 0; attempt < 3; attempt++) {
      final Map<String, dynamic> doc = await _fetchSalesInvoiceDoc(normalized);
      if (_toInt(doc['docstatus']) == 1) {
        return;
      }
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

  Future<Map<String, dynamic>> _fetchSalesInvoiceDoc(String name) async {
    final Map<String, dynamic> json = await _apiClient.get(
      '${ApiConstants.salesInvoicePath}/${Uri.encodeComponent(name)}',
    );
    return (json['data'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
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

  Future<List<SalesInvoiceItemOption>> _fetchAllItemOptions({
    required List<String> fields,
    required String orderBy,
  }) async {
    const int pageSize = 200;
    int offset = 0;
    final Map<String, SalesInvoiceItemOption> byValue =
        <String, SalesInvoiceItemOption>{};

    while (true) {
      final Map<String, dynamic> json = await _apiClient.get(
        ApiConstants.itemPath,
        queryParameters: <String, dynamic>{
          'fields': jsonEncode(fields),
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

        final String itemCode = (row['item_code'] as String? ?? '').trim();
        final String itemName = (row['item_name'] as String? ?? '').trim();
        final String lead = itemCode.isNotEmpty ? itemCode : value;
        final String label = itemName.isNotEmpty && itemName != lead
            ? '$lead - $itemName'
            : lead;

        byValue[value] = SalesInvoiceItemOption(value: value, label: label);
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
  const SalesInvoiceItemOption({required this.value, required this.label});

  final String value;
  final String label;
}

class SalesInvoiceCustomerOption {
  const SalesInvoiceCustomerOption({required this.value, required this.label});

  final String value;
  final String label;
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
    isPos: _toBool(data['is_pos']),
    paymentMode: paymentMode,
    paymentAmount: paymentAmount,
    grandTotal: _toDouble(data['grand_total']) ?? 0,
    status: status,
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
