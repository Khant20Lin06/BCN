import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:convert';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exception_mapper.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/frappe_error_message.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/network/dio_factory.dart';
import '../../../../core/network/frappe_api_client.dart';
import '../../../../core/network/frappe_document_action_service.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../domain/entities/sale_order_entity.dart';

final salesOrdersApiClientProvider = Provider<FrappeApiClient>((Ref ref) {
  return FrappeApiClient(
    storageService: ref.watch(secureStorageServiceProvider),
    dioFactory: DioFactory(ref.watch(appLoggerProvider)),
  );
});

final salesOrdersControllerProvider = Provider<SalesOrdersController>((
  Ref ref,
) {
  return SalesOrdersController(ref.watch(salesOrdersApiClientProvider));
});

class SalesOrdersController {
  SalesOrdersController(this._apiClient)
    : _documentActionService = FrappeDocumentActionService(_apiClient);

  final FrappeApiClient _apiClient;
  final FrappeDocumentActionService _documentActionService;

  Future<Failure?> createSalesOrder({
    required String customer,
    required String transactionDate,
    required String company,
    required String currency,
    required String priceList,
    required List<SaleOrderLineInput> lines,
    String? deliveryDate,
    String? sourceWarehouse,
    String? referenceCode,
    String? note,
  }) async {
    final SaleOrderCreateResult result = await createSalesOrderWithResult(
      customer: customer,
      transactionDate: transactionDate,
      company: company,
      currency: currency,
      priceList: priceList,
      lines: lines,
      deliveryDate: deliveryDate,
      sourceWarehouse: sourceWarehouse,
      referenceCode: referenceCode,
      note: note,
    );
    return result.failure;
  }

  Future<SaleOrderCreateResult> createSalesOrderWithResult({
    required String customer,
    required String transactionDate,
    required String company,
    required String currency,
    required String priceList,
    required List<SaleOrderLineInput> lines,
    String? deliveryDate,
    String? sourceWarehouse,
    String? referenceCode,
    String? note,
  }) async {
    try {
      final String normalizedCustomer = customer.trim();
      final String normalizedTransactionDate = transactionDate.trim();
      final String normalizedDeliveryDate = (deliveryDate ?? '').trim().isEmpty
          ? normalizedTransactionDate
          : deliveryDate!.trim();
      final String normalizedWarehouse = (sourceWarehouse ?? '').trim();
      final String normalizedReferenceCode = (referenceCode ?? '').trim();
      final String normalizedNote = (note ?? '').trim();

      final List<Map<String, dynamic>> linePayload = lines
          .map(
            (SaleOrderLineInput line) => line.toPayload(
              defaultWarehouse: normalizedWarehouse,
              defaultDeliveryDate: normalizedDeliveryDate,
            ),
          )
          .toList(growable: false);

      final Map<String, dynamic> payload = <String, dynamic>{
        'customer': normalizedCustomer,
        'transaction_date': normalizedTransactionDate,
        'delivery_date': normalizedDeliveryDate,
        'company': company.trim(),
        'currency': currency.trim(),
        'selling_price_list': priceList.trim(),
        'order_type': 'Sales',
        if (normalizedWarehouse.isNotEmpty)
          'set_warehouse': normalizedWarehouse,
        if (normalizedReferenceCode.isNotEmpty)
          'po_no': normalizedReferenceCode,
        if (normalizedNote.isNotEmpty) 'note': normalizedNote,
        'items': linePayload,
      };

      final Map<String, dynamic> created = await _apiClient.post(
        ApiConstants.salesOrderPath,
        data: payload,
      );
      final String orderId = _extractDocumentName(created);
      if (orderId.isEmpty) {
        throw const ValidationFailure(
          message:
              'ERPNext created the Sales Order, but no document ID was returned.',
        );
      }
      return SaleOrderCreateResult(orderId: orderId);
    } catch (error) {
      return SaleOrderCreateResult(
        failure: _toFailure(
          error,
          fallbackMessage:
              'ERPNext rejected Sales Order. Please check customer, POS Profile defaults, item warehouse, rate, and Sales Order setup.',
        ),
      );
    }
  }

  Future<Failure?> submitSalesOrder(String id) async {
    try {
      await _documentActionService.applyDocAction(
        resourcePath: ApiConstants.salesOrderPath,
        id: id,
        action: 'submit',
        fetchDocument: _fetchSalesOrderDoc,
        enableDeskFallback: true,
      );
      return null;
    } catch (error) {
      return _toFailure(
        error,
        fallbackMessage:
            'ERPNext could not submit this Sales Order. Please review stock, customer, and company setup.',
      );
    }
  }

  Future<Failure?> cancelSalesOrder(String id) async {
    try {
      await _documentActionService.applyDocAction(
        resourcePath: ApiConstants.salesOrderPath,
        id: id,
        action: 'cancel',
        fetchDocument: _fetchSalesOrderDoc,
        enableDeskFallback: true,
      );
      return null;
    } catch (error) {
      return _toFailure(
        error,
        fallbackMessage:
            'ERPNext could not cancel this Sales Order. It may be linked to stock or other downstream documents.',
      );
    }
  }

  Future<Failure?> deleteSalesOrder(String id) async {
    try {
      await _documentActionService.deleteDocument(
        resourcePath: ApiConstants.salesOrderPath,
        id: id,
      );
      return null;
    } catch (error) {
      return _toFailure(
        error,
        fallbackMessage:
            'ERPNext could not delete this Sales Order. Only draft or cancelled orders can be deleted.',
      );
    }
  }

  Future<SaleOrderPageResult> fetchSaleOrdersPage({
    required int offset,
    required int limit,
    String? search,
  }) async {
    final Map<String, dynamic> params = <String, dynamic>{
      'order_by': 'modified desc',
      'limit_start': offset,
      'limit_page_length': limit,
      'fields': jsonEncode(ApiConstants.salesOrderFields),
    };

    final String normalizedSearch = (search ?? '').trim();
    if (normalizedSearch.isNotEmpty) {
      params['or_filters'] = jsonEncode(<List<dynamic>>[
        <dynamic>['name', 'like', '%$normalizedSearch%'],
        <dynamic>['customer', 'like', '%$normalizedSearch%'],
        <dynamic>['customer_name', 'like', '%$normalizedSearch%'],
        <dynamic>['status', 'like', '%$normalizedSearch%'],
      ]);
    }

    final Map<String, dynamic> json = await _apiClient.get(
      ApiConstants.salesOrderPath,
      queryParameters: params,
    );
    final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
    final List<SaleOrderEntity> items = raw
        .whereType<Map<String, dynamic>>()
        .map(_mapSaleOrder)
        .toList(growable: false);
    return SaleOrderPageResult(
      items: items,
      hasMore: items.length == limit,
      nextOffset: offset + items.length,
    );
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
            'ERPNext rejected Sales Order. Please review the submitted fields.',
      );
    }
    return failure;
  }

  Future<Map<String, dynamic>> _fetchSalesOrderDoc(String id) async {
    final Map<String, dynamic> json = await _apiClient.get(
      '${ApiConstants.salesOrderPath}/${Uri.encodeComponent(id)}',
    );
    return (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
  }

  SaleOrderEntity _mapSaleOrder(Map<String, dynamic> data) {
    return SaleOrderEntity(
      id: (data['name'] as String? ?? '').trim(),
      docstatus: _toInt(data['docstatus']),
      customer: (data['customer'] as String? ?? '').trim(),
      customerName: (data['customer_name'] as String? ?? '').trim(),
      company: (data['company'] as String? ?? '').trim(),
      transactionDate: _parseDate(data['transaction_date']),
      deliveryDate: _parseDate(data['delivery_date']),
      currency: (data['currency'] as String? ?? '').trim(),
      priceList: (data['selling_price_list'] as String? ?? '').trim(),
      sourceWarehouse: (data['set_warehouse'] as String? ?? '').trim(),
      grandTotal: _toDouble(data['grand_total']) ?? 0,
      status: (data['status'] as String? ?? '').trim(),
      creation: _parseDate(data['creation']),
      modified: _parseDate(data['modified']),
    );
  }

  int _toInt(dynamic value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse('$value') ?? 0;
  }

  double? _toDouble(dynamic value) {
    if (value == null) {
      return null;
    }
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse('$value');
  }

  DateTime? _parseDate(dynamic value) {
    final String normalized = (value ?? '').toString().trim();
    if (normalized.isEmpty) {
      return null;
    }
    return DateTime.tryParse(normalized);
  }

  String _extractDocumentName(Map<String, dynamic> response) {
    final List<String> candidates = <String>[
      (response['name'] as String? ?? '').trim(),
      ((response['data'] as Map<String, dynamic>?)?['name'] as String? ?? '')
          .trim(),
      ((response['message'] as Map<String, dynamic>?)?['name'] as String? ?? '')
          .trim(),
    ];
    for (final String candidate in candidates) {
      if (candidate.isNotEmpty) {
        return candidate;
      }
    }
    return '';
  }
}

class SaleOrderPageResult {
  const SaleOrderPageResult({
    required this.items,
    required this.hasMore,
    required this.nextOffset,
  });

  final List<SaleOrderEntity> items;
  final bool hasMore;
  final int nextOffset;
}

class SaleOrderCreateResult {
  const SaleOrderCreateResult({this.orderId = '', this.failure});

  final String orderId;
  final Failure? failure;

  bool get isSuccess => failure == null && orderId.trim().isNotEmpty;
}

class SaleOrderLineInput {
  const SaleOrderLineInput({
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

  Map<String, dynamic> toPayload({
    String? defaultWarehouse,
    String? defaultDeliveryDate,
  }) {
    final String normalizedWarehouse = (warehouse ?? defaultWarehouse ?? '')
        .trim();
    final String normalizedDeliveryDate = (defaultDeliveryDate ?? '').trim();
    return <String, dynamic>{
      'item_code': itemCode.trim(),
      'qty': qty,
      if (uom.trim().isNotEmpty) 'uom': uom.trim(),
      'conversion_factor': conversionFactor,
      if (rate case final double lineRate) 'rate': lineRate,
      if (normalizedWarehouse.isNotEmpty) 'warehouse': normalizedWarehouse,
      if (normalizedDeliveryDate.isNotEmpty)
        'delivery_date': normalizedDeliveryDate,
      if (batchNo.trim().isNotEmpty) 'batch_no': batchNo.trim(),
      if (serialNo.trim().isNotEmpty) 'serial_no': serialNo.trim(),
      if ((expiryDate ?? '').trim().isNotEmpty)
        'expiry_date': expiryDate!.trim(),
    };
  }
}
