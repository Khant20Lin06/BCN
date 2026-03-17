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
    : super(const PurchaseInvoicesState.initial());

  final FrappeApiClient _apiClient;
  Timer? _searchDebounce;

  Future<void> loadPurchaseInvoices() async {
    state = state.copyWith(
      status: PurchaseInvoicesStatus.loading,
      errorMessage: null,
    );

    try {
      final Map<String, dynamic> params = <String, dynamic>{
        'fields': jsonEncode(ApiConstants.purchaseInvoiceFields),
        'order_by': 'modified desc',
        'limit_page_length': 100,
      };

      final String search = state.searchQuery.trim();
      if (search.isNotEmpty) {
        params['or_filters'] = jsonEncode(<List<dynamic>>[
          <dynamic>['name', 'like', '%$search%'],
          <dynamic>['supplier', 'like', '%$search%'],
          <dynamic>['company', 'like', '%$search%'],
          <dynamic>['status', 'like', '%$search%'],
        ]);
      }

      final Map<String, dynamic> json = await _apiClient.get(
        ApiConstants.purchaseInvoicePath,
        queryParameters: params,
      );

      final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
      final List<PurchaseInvoiceEntity> purchaseInvoices = raw
          .whereType<Map<String, dynamic>>()
          .map(_mapPurchaseInvoice)
          .toList(growable: false);

      state = state.copyWith(
        status: purchaseInvoices.isEmpty
            ? PurchaseInvoicesStatus.empty
            : PurchaseInvoicesStatus.success,
        purchaseInvoices: purchaseInvoices,
      );
    } catch (error) {
      state = state.copyWith(
        status: PurchaseInvoicesStatus.error,
        errorMessage: _toFailure(error).message,
      );
    }
  }

  void onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      state = state.copyWith(searchQuery: value.trim());
      unawaited(loadPurchaseInvoices());
    });
  }

  Future<PurchaseInvoiceEntity> getPurchaseInvoiceDetail(String id) async {
    final Map<String, dynamic> json = await _apiClient.get(
      '${ApiConstants.purchaseInvoicePath}/${Uri.encodeComponent(id)}',
      queryParameters: <String, dynamic>{
        'fields': jsonEncode(<String>[
          ...ApiConstants.purchaseInvoiceFields,
          'items',
          'docstatus',
        ]),
      },
    );

    final Map<String, dynamic> data =
        (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    return _mapPurchaseInvoice(data);
  }

  Future<List<String>> fetchSupplierOptions() async {
    return _fetchAllFieldOptions(
      endpoint: ApiConstants.supplierPath,
      fieldName: 'name',
      orderBy: 'name asc',
    );
  }

  Future<List<String>> fetchCompanyOptions() async {
    return _fetchAllFieldOptions(
      endpoint: ApiConstants.companyPath,
      fieldName: 'name',
      orderBy: 'name asc',
    );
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
      // Fall through to full list.
    }

    final List<String> all = await _fetchAllFieldOptions(
      endpoint: ApiConstants.warehousePath,
      fieldName: 'name',
      orderBy: 'name asc',
    );
    return all
        .where(
          (String value) =>
              !value.trim().toLowerCase().startsWith('all warehouses'),
        )
        .toList(growable: false);
  }

  Future<List<PurchaseInvoiceItemOption>> fetchItemOptions() async {
    List<PurchaseInvoiceItemOption> options =
        const <PurchaseInvoiceItemOption>[];

    try {
      options = await _fetchAllItemOptions(
        fields: <String>['name', 'item_code', 'item_name'],
        orderBy: 'item_name asc',
      );
    } catch (_) {
      options = const <PurchaseInvoiceItemOption>[];
    }

    if (options.isEmpty) {
      try {
        options = await _fetchAllItemOptions(
          fields: <String>['name', 'item_code'],
          orderBy: 'item_code asc',
        );
      } catch (_) {
        options = const <PurchaseInvoiceItemOption>[];
      }
    }

    if (options.isEmpty) {
      try {
        final List<String> names = await _fetchAllFieldOptions(
          endpoint: ApiConstants.itemPath,
          fieldName: 'name',
          orderBy: 'name asc',
        );
        options = names
            .map(
              (String name) => PurchaseInvoiceItemOption(
                value: name,
                label: name,
                itemCode: name,
              ),
            )
            .toList(growable: false);
      } catch (_) {
        options = const <PurchaseInvoiceItemOption>[];
      }
    }

    if (options.isEmpty) {
      return const <PurchaseInvoiceItemOption>[];
    }

    Map<String, String> barcodeByItem = const <String, String>{};
    try {
      barcodeByItem = await _fetchAllItemBarcodes();
    } catch (_) {
      barcodeByItem = const <String, String>{};
    }

    if (barcodeByItem.isEmpty) {
      return options;
    }

    return options
        .map((PurchaseInvoiceItemOption option) {
          final String barcode =
              barcodeByItem[option.itemCode] ??
              barcodeByItem[option.value] ??
              (option.barcode ?? '');
          return PurchaseInvoiceItemOption(
            value: option.value,
            label: option.label,
            itemCode: option.itemCode,
            barcode: barcode.trim().isEmpty ? null : barcode.trim(),
          );
        })
        .toList(growable: false);
  }

  Future<Failure?> createPurchaseInvoice({
    required String supplier,
    required String company,
    required String postingDate,
    required String dueDate,
    required String currency,
    String? warehouse,
    String? amendedFrom,
    required List<PurchaseInvoiceLineInput> lines,
  }) async {
    try {
      final String normalizedWarehouse = (warehouse ?? '').trim();
      final String normalizedAmendedFrom = (amendedFrom ?? '').trim();
      final Map<String, dynamic> payload = <String, dynamic>{
        'supplier': supplier.trim(),
        'company': company.trim(),
        'posting_date': postingDate.trim(),
        'due_date': dueDate.trim(),
        'currency': currency.trim(),
        if (normalizedWarehouse.isNotEmpty)
          'set_warehouse': normalizedWarehouse,
        if (normalizedAmendedFrom.isNotEmpty)
          'amended_from': normalizedAmendedFrom,
        'items': lines
            .map(
              (PurchaseInvoiceLineInput line) =>
                  line.toPayload(defaultWarehouse: normalizedWarehouse),
            )
            .toList(growable: false),
      };

      final Map<String, dynamic> created = await _apiClient.post(
        ApiConstants.purchaseInvoicePath,
        data: payload,
      );
      _extractDocumentName(created);
      await loadPurchaseInvoices();
      return null;
    } catch (error) {
      return _toFailure(
        error,
        fallbackMessage:
            'ERPNext rejected Purchase Invoice. Please check supplier, company defaults, payable account, warehouse, currency, and item lines.',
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
    String? warehouse,
    required List<PurchaseInvoiceLineInput> lines,
  }) async {
    try {
      final String normalizedWarehouse = (warehouse ?? '').trim();
      final Map<String, dynamic> payload = <String, dynamic>{
        'supplier': supplier.trim(),
        'company': company.trim(),
        'posting_date': postingDate.trim(),
        'due_date': dueDate.trim(),
        'currency': currency.trim(),
        'set_warehouse': normalizedWarehouse,
        'items': lines
            .map(
              (PurchaseInvoiceLineInput line) =>
                  line.toPayload(defaultWarehouse: normalizedWarehouse),
            )
            .toList(growable: false),
      };

      await _apiClient.put(
        '${ApiConstants.purchaseInvoicePath}/${Uri.encodeComponent(id)}',
        data: payload,
      );
      await loadPurchaseInvoices();
      return null;
    } catch (error) {
      return _toFailure(
        error,
        fallbackMessage:
            'ERPNext could not update this Purchase Invoice. Please review warehouse, currency, payable account, and item lines.',
      );
    }
  }

  Future<Failure?> submitPurchaseInvoice(String id) async {
    try {
      await _applyDocAction(id: id, action: 'submit');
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
      await _applyDocAction(id: id, action: 'cancel');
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

  Future<Failure?> deletePurchaseInvoice(String id) async {
    try {
      await _apiClient.delete(
        '${ApiConstants.purchaseInvoicePath}/${Uri.encodeComponent(id)}',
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

    if (failure is ServerFailure &&
        (normalized.isEmpty ||
            normalized == 'server error' ||
            normalized.contains('status code of 500'))) {
      return ValidationFailure(
        message:
            fallbackMessage ??
            'ERPNext rejected Purchase Invoice. Please check supplier, company defaults, payable account, warehouse, currency, and item lines.',
      );
    }

    return failure;
  }

  Future<void> _applyDocAction({
    required String id,
    required String action,
  }) async {
    final String normalizedId = id.trim();
    if (normalizedId.isEmpty) {
      throw const ValidationFailure(message: 'Purchase Invoice ID is missing.');
    }

    try {
      await _postResourceDocAction(id: normalizedId, action: action);
      return;
    } on DioException catch (error) {
      if (!_shouldFallbackToClientDocAction(error)) {
        rethrow;
      }
    }

    final String method = action == 'submit'
        ? '/api/method/frappe.client.submit'
        : '/api/method/frappe.client.cancel';

    for (int attempt = 0; attempt < 3; attempt++) {
      final Map<String, dynamic> doc = await _fetchPurchaseInvoiceDoc(
        normalizedId,
      );
      try {
        await _postClientDocAction(method, doc);
        return;
      } on DioException catch (error) {
        if (_isStaleDocumentError(error) && attempt < 2) {
          continue;
        }
        rethrow;
      }
    }
  }

  String _extractDocumentName(Map<String, dynamic> response) {
    final Map<String, dynamic> data =
        (response['data'] as Map<String, dynamic>?) ??
        const <String, dynamic>{};
    return (data['name'] as String? ?? '').trim();
  }

  Future<Map<String, dynamic>> _fetchPurchaseInvoiceDoc(String id) async {
    final Map<String, dynamic> json = await _apiClient.get(
      '${ApiConstants.purchaseInvoicePath}/${Uri.encodeComponent(id)}',
    );
    return (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
  }

  Future<void> _postResourceDocAction({
    required String id,
    required String action,
  }) async {
    await _apiClient.postRaw(
      '${ApiConstants.purchaseInvoicePath}/${Uri.encodeComponent(id)}',
      data: <String, dynamic>{'run_method': action},
    );
  }

  Future<void> _postClientDocAction(
    String method,
    Map<String, dynamic> doc,
  ) async {
    try {
      await _apiClient.postRaw(method, data: <String, dynamic>{'doc': doc});
    } on DioException {
      await _apiClient.postRaw(
        method,
        data: <String, dynamic>{'doc': jsonEncode(doc)},
      );
    }
  }

  bool _shouldFallbackToClientDocAction(DioException error) {
    final int? statusCode = error.response?.statusCode;
    if (statusCode == 404 || statusCode == 405) {
      return true;
    }

    final String payload = <String>[
      error.message ?? '',
      _toText(error.response?.data),
    ].join(' ').toLowerCase();
    return payload.contains('run_method') ||
        payload.contains('unknown method') ||
        payload.contains('not permitted in resource');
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

  Future<List<PurchaseInvoiceItemOption>> _fetchAllItemOptions({
    required List<String> fields,
    required String orderBy,
  }) async {
    const int pageSize = 200;
    int offset = 0;
    final Map<String, PurchaseInvoiceItemOption> byValue =
        <String, PurchaseInvoiceItemOption>{};

    while (true) {
      final Map<String, dynamic> json = await _getWithFieldFallback(
        path: ApiConstants.itemPath,
        fields: fields,
        queryParameters: <String, dynamic>{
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
        final String name = (row['name'] as String? ?? '').trim();
        if (name.isEmpty) {
          continue;
        }

        final String itemCode = (row['item_code'] as String? ?? '').trim();
        final String itemName = (row['item_name'] as String? ?? '').trim();
        final String barcode = _resolveBarcodeFromRow(row);
        final String lead = itemCode.isNotEmpty ? itemCode : name;
        final String label = itemName.isNotEmpty && itemName != lead
            ? '$lead - $itemName'
            : lead;

        byValue[lead] = PurchaseInvoiceItemOption(
          value: lead,
          label: label,
          itemCode: lead,
          barcode: barcode.trim().isEmpty ? null : barcode.trim(),
        );
      }

      if (rows.length < pageSize) {
        break;
      }
      offset += pageSize;
    }

    final List<PurchaseInvoiceItemOption> result = byValue.values.toList(
      growable: false,
    );
    result.sort(
      (PurchaseInvoiceItemOption a, PurchaseInvoiceItemOption b) =>
          a.label.toLowerCase().compareTo(b.label.toLowerCase()),
    );
    return result;
  }

  Future<Map<String, String>> _fetchAllItemBarcodes() async {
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
}

class PurchaseInvoiceItemOption {
  const PurchaseInvoiceItemOption({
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

class PurchaseInvoiceLineInput {
  const PurchaseInvoiceLineInput({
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
        ),
      )
      .where((PurchaseInvoiceLineEntity line) => line.itemCode.isNotEmpty)
      .toList(growable: false);

  return PurchaseInvoiceEntity(
    id: (data['name'] as String? ?? '').trim(),
    supplier: (data['supplier'] as String? ?? '').trim(),
    company: (data['company'] as String? ?? '').trim(),
    currency: (data['currency'] as String? ?? '').trim(),
    warehouse: (data['set_warehouse'] as String? ?? '').trim(),
    status: (data['status'] as String? ?? '').trim(),
    docStatus: _toInt(data['docstatus']) ?? 0,
    amendedFrom: (data['amended_from'] as String? ?? '').trim(),
    postingDate: _toDate(data['posting_date']),
    dueDate: _toDate(data['due_date']),
    grandTotal: _toDouble(data['grand_total']) ?? 0,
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
