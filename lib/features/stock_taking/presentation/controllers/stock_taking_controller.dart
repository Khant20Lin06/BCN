import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/frappe_error_message.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/network/dio_factory.dart';
import '../../../../core/network/frappe_api_client.dart';
import '../../../../core/network/frappe_document_action_service.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../items/domain/utils/item_uom_support.dart';
import '../../domain/entities/stock_taking_entity.dart';
import '../state/stock_takings_state.dart';

final stockTakingApiClientProvider = Provider<FrappeApiClient>((Ref ref) {
  return FrappeApiClient(
    storageService: ref.watch(secureStorageServiceProvider),
    dioFactory: DioFactory(ref.watch(appLoggerProvider)),
  );
});

final stockTakingControllerProvider = Provider<StockTakingController>((Ref ref) {
  return StockTakingController(ref.watch(stockTakingApiClientProvider));
});

final stockTakingsListControllerProvider =
    StateNotifierProvider<StockTakingsListController, StockTakingsState>((
      Ref ref,
    ) {
      return StockTakingsListController(ref.watch(stockTakingControllerProvider));
    });

final stockTakingDetailProvider = FutureProvider.family<StockTakingEntity, String>((
  Ref ref,
  String id,
) async {
  return ref.watch(stockTakingControllerProvider).getStockTakingDetail(id);
});

class StockTakingController {
  StockTakingController(this._apiClient)
      : _documentActionService = FrappeDocumentActionService(_apiClient);

  final FrappeApiClient _apiClient;
  final FrappeDocumentActionService _documentActionService;

  Future<List<StockTakingEntity>> fetchStockTakings({String search = ''}) async {
    final Map<String, dynamic> response = await _apiClient.get(
      ApiConstants.stockTakingPath,
      queryParameters: <String, dynamic>{
        'fields': jsonEncode(ApiConstants.stockTakingFields),
        'order_by': 'modified desc',
        'limit_page_length': 200,
        ..._searchParams(search),
      },
    );

    final List<dynamic> raw =
        (response['data'] as List<dynamic>?) ?? const <dynamic>[];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(_mapStockTaking)
        .toList(growable: false);
  }

  Future<StockTakingEntity> getStockTakingDetail(String id) async {
    final Map<String, dynamic> response = await _apiClient.get(
      '${ApiConstants.stockTakingPath}/${Uri.encodeComponent(id)}',
      queryParameters: <String, dynamic>{
        'fields': jsonEncode(ApiConstants.stockTakingFields),
      },
    );
    final Map<String, dynamic> data =
        (response['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    return _mapStockTaking(data);
  }

  Future<StockTakingSaveResult> createStockTaking({
    required String warehouse,
    required String itemCode,
    required String uom,
    required String groundUom,
    required double stockBalance,
    required double groundQty,
    required String transactionDate,
    required String transactionTime,
  }) async {
    try {
      final Map<String, dynamic> response = await _apiClient.post(
        ApiConstants.stockTakingPath,
        data: _payload(
          warehouse: warehouse,
          itemCode: itemCode,
          uom: uom,
          groundUom: groundUom,
          stockBalance: stockBalance,
          groundQty: groundQty,
          transactionDate: transactionDate,
          transactionTime: transactionTime,
        ),
      );

      final String documentId = _extractDocumentId(response);
      return StockTakingSaveResult(documentId: documentId);
    } catch (error) {
      final Failure failure = toUserVisibleFailure(error);
      return StockTakingSaveResult(
        failure: isGenericServerMessage(failure.message)
            ? copyFailureWithMessage(
                failure,
                'ERPNext could not save Stock Taking. Please review the warehouse, item, and BCN Stock Taking setup.',
              )
            : failure,
      );
    }
  }

  Future<Failure?> updateStockTaking({
    required String id,
    required String warehouse,
    required String itemCode,
    required String uom,
    required String groundUom,
    required double stockBalance,
    required double groundQty,
    required String transactionDate,
    required String transactionTime,
  }) async {
    try {
      await _apiClient.put(
        '${ApiConstants.stockTakingPath}/${Uri.encodeComponent(id)}',
        data: _payload(
          warehouse: warehouse,
          itemCode: itemCode,
          uom: uom,
          groundUom: groundUom,
          stockBalance: stockBalance,
          groundQty: groundQty,
          transactionDate: transactionDate,
          transactionTime: transactionTime,
        ),
      );
      return null;
    } catch (error) {
      return _toFailure(
        error,
        fallbackMessage:
            'ERPNext could not update Stock Taking. Please review the warehouse, item, and counted quantity.',
      );
    }
  }

  Future<Failure?> submitStockTaking(String id) async {
    try {
      await _documentActionService.applyDocAction(
        resourcePath: ApiConstants.stockTakingPath,
        id: id,
        action: 'submit',
        fetchDocument: _fetchStockTakingDoc,
        enableDeskFallback: true,
      );
      return null;
    } catch (error) {
      return _toFailure(
        error,
        fallbackMessage:
            'ERPNext could not submit this Stock Taking. Please review warehouse, item, and quantity setup.',
      );
    }
  }

  Future<Failure?> cancelStockTaking(String id) async {
    try {
      await _documentActionService.applyDocAction(
        resourcePath: ApiConstants.stockTakingPath,
        id: id,
        action: 'cancel',
        fetchDocument: _fetchStockTakingDoc,
        enableDeskFallback: true,
      );
      return null;
    } catch (error) {
      return _toFailure(
        error,
        fallbackMessage:
            'ERPNext could not cancel this Stock Taking. It may be linked to stock or other documents.',
      );
    }
  }

  Future<List<String>> fetchItemUomOptions(String itemCode) async {
    try {
      final Map<String, dynamic> response = await _apiClient.get(
        '${ApiConstants.itemPath}/${Uri.encodeComponent(itemCode)}',
        queryParameters: <String, dynamic>{
          'fields': jsonEncode(<String>['stock_uom', 'uoms']),
        },
      );
      final Map<String, dynamic> data =
          (response['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
      final String stockUom = (data['stock_uom'] as String? ?? '').trim();
      final rows = normalizeItemUomRows(
        stockUom: stockUom,
        rawRows: data['uoms'] as Iterable<dynamic>?,
      );
      return rows
          .map((row) => row.uom.trim())
          .where((uom) => uom.isNotEmpty)
          .toList(growable: false);
    } catch (_) {
      return const <String>[];
    }
  }

  Future<Map<String, dynamic>> _fetchStockTakingDoc(String id) async {
    final Map<String, dynamic> json = await _apiClient.get(
      '${ApiConstants.stockTakingPath}/${Uri.encodeComponent(id)}',
    );
    return (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
  }

  Future<Failure?> deleteStockTaking(String id) async {
    try {
      await _apiClient.delete(
        '${ApiConstants.stockTakingPath}/${Uri.encodeComponent(id)}',
      );
      return null;
    } catch (error) {
      return _toFailure(
        error,
        fallbackMessage:
            'ERPNext could not delete this Stock Taking record. It may be submitted or linked to other documents.',
      );
    }
  }

  Map<String, dynamic> _payload({
    required String warehouse,
    required String itemCode,
    required String uom,
    required String groundUom,
    required double stockBalance,
    required double groundQty,
    required String transactionDate,
    required String transactionTime,
  }) {
    return <String, dynamic>{
      'warehouse': warehouse.trim(),
      'item': itemCode.trim(),
      'ground_uom': groundUom.trim(),
      'stock_balance': stockBalance,
      'ground_qty': groundQty,
      'transaction_date': transactionDate.trim(),
      'transaction_time': transactionTime.trim(),
    };
  }

  Map<String, dynamic> _searchParams(String search) {
    final String normalized = search.trim();
    if (normalized.isEmpty) {
      return const <String, dynamic>{};
    }
    return <String, dynamic>{
      'or_filters': jsonEncode(<List<dynamic>>[
        <dynamic>['BCN Stock Taking', 'name', 'like', '%$normalized%'],
        <dynamic>['BCN Stock Taking', 'item', 'like', '%$normalized%'],
        <dynamic>['BCN Stock Taking', 'warehouse', 'like', '%$normalized%'],
      ]),
    };
  }

  String _extractDocumentId(Map<String, dynamic> response) {
    final Map<String, dynamic> data =
        (response['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    return <String>[
      data['name']?.toString() ?? '',
      response['name']?.toString() ?? '',
    ].firstWhere(
      (String value) => value.trim().isNotEmpty,
      orElse: () => '',
    );
  }

  Failure _toFailure(Object error, {required String fallbackMessage}) {
    final Failure failure = toUserVisibleFailure(error);
    if (isGenericServerMessage(failure.message)) {
      return copyFailureWithMessage(failure, fallbackMessage);
    }
    return failure;
  }
}

class StockTakingsListController extends StateNotifier<StockTakingsState> {
  StockTakingsListController(this._stockTakingController)
    : super(const StockTakingsState.initial());

  final StockTakingController _stockTakingController;
  Timer? _searchDebounce;

  Future<void> loadStockTakings({bool resetSearch = true}) async {
    if (resetSearch) {
      _searchDebounce?.cancel();
      state = state.copyWith(searchQuery: '');
    }
    state = state.copyWith(
      status: StockTakingsStatus.loading,
      errorMessage: null,
    );

    try {
      final List<StockTakingEntity> stockTakings = await _stockTakingController
          .fetchStockTakings(search: state.searchQuery);
      state = state.copyWith(
        status: stockTakings.isEmpty
            ? StockTakingsStatus.empty
            : StockTakingsStatus.success,
        stockTakings: stockTakings,
      );
    } catch (error) {
      state = state.copyWith(
        status: StockTakingsStatus.error,
        errorMessage: toUserVisibleFailure(error).message,
      );
    }
  }

  void onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      state = state.copyWith(searchQuery: value.trim());
      unawaited(loadStockTakings(resetSearch: false));
    });
  }

  Future<void> searchNow(String value) async {
    _searchDebounce?.cancel();
    state = state.copyWith(searchQuery: value.trim());
    await loadStockTakings(resetSearch: false);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }
}

class StockTakingSaveResult {
  const StockTakingSaveResult({
    this.documentId,
    this.failure,
  });

  final String? documentId;
  final Failure? failure;
}

StockTakingEntity _mapStockTaking(Map<String, dynamic> data) {
  final int docstatus = _toInt(data['docstatus']);
  return StockTakingEntity(
    id: _toText(data['name']),
    warehouse: _toText(data['warehouse']),
    itemCode: _toText(data['item']),
    uom: _toText(data['uom']),
    groundUom: _toText(data['ground_uom']),
    stockBalance: _toDouble(data['stock_balance']),
    groundQty: _toDouble(data['ground_qty']),
    docstatus: docstatus,
    status: _toText(data['status'], fallback: _fallbackStatus(docstatus)),
    transactionDate: _toDate(data['transaction_date']),
    transactionTime: _toNullableText(data['transaction_time']),
    creation: _toDate(data['creation']),
    modified: _toDate(data['modified']),
  );
}

String _fallbackStatus(int docstatus) {
  switch (docstatus) {
    case 1:
      return 'Submitted';
    case 2:
      return 'Cancelled';
    default:
      return 'Draft';
  }
}

double? _toDouble(dynamic value) {
  if (value == null) {
    return null;
  }
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse(value.toString());
}

int _toInt(dynamic value) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse(value.toString()) ?? 0;
}

String _toText(dynamic value, {String fallback = ''}) {
  final String normalized = value?.toString().trim() ?? '';
  if (normalized.isEmpty) {
    return fallback.trim();
  }
  return normalized;
}

String? _toNullableText(dynamic value) {
  final String normalized = value?.toString().trim() ?? '';
  if (normalized.isEmpty) {
    return null;
  }
  return normalized;
}

DateTime? _toDate(dynamic value) {
  if (value is DateTime) {
    return value;
  }
  final String normalized = value?.toString().trim() ?? '';
  if (normalized.isEmpty) {
    return null;
  }
  return DateTime.tryParse(normalized) ??
      DateTime.tryParse(normalized.replaceFirst(' ', 'T'));
}
