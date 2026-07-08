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
import '../../../items/data/datasources/item_uom_remote_ds.dart';
import '../../../items/domain/entities/item_uom_row.dart';
import '../../domain/entities/item_price_entity.dart';
import '../state/item_prices_state.dart';

final itemPricesApiClientProvider = Provider<FrappeApiClient>((Ref ref) {
  return FrappeApiClient(
    storageService: ref.watch(secureStorageServiceProvider),
    dioFactory: DioFactory(ref.watch(appLoggerProvider)),
  );
});

final itemPricesControllerProvider =
    StateNotifierProvider<ItemPricesController, ItemPricesState>((Ref ref) {
      return ItemPricesController(ref.watch(itemPricesApiClientProvider));
    });

final itemPriceDetailProvider = FutureProvider.family<ItemPriceEntity, String>((
  Ref ref,
  String id,
) async {
  return ref
      .watch(itemPricesControllerProvider.notifier)
      .getItemPriceDetail(id);
});

class ItemPricesController extends StateNotifier<ItemPricesState> {
  ItemPricesController(this._apiClient)
    : _itemUomRemoteDataSource = ItemUomRemoteDataSource(_apiClient),
      super(const ItemPricesState.initial());

  static const String _searchLinkPath =
      '/api/method/frappe.desk.search.search_link';
  final FrappeApiClient _apiClient;
  final ItemUomRemoteDataSource _itemUomRemoteDataSource;
  Timer? _searchDebounce;

  Future<void> loadItemPrices({bool resetSearch = true}) async {
    if (resetSearch) {
      _searchDebounce?.cancel();
      state = state.copyWith(searchQuery: '');
    }
    state = state.copyWith(
      status: ItemPricesStatus.loading,
      errorMessage: null,
    );

    try {
      final Map<String, dynamic> json = await _getWithFieldFallback(
        path: ApiConstants.itemPricePath,
        fields: ApiConstants.itemPriceFields,
        queryParameters: <String, dynamic>{
          'order_by': 'modified desc',
          'limit_page_length': 100,
          ..._searchParams(state.searchQuery),
        },
      );

      final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
      final List<ItemPriceEntity> itemPrices = raw
          .whereType<Map<String, dynamic>>()
          .map(_mapItemPrice)
          .toList(growable: false);

      state = state.copyWith(
        status: itemPrices.isEmpty
            ? ItemPricesStatus.empty
            : ItemPricesStatus.success,
        itemPrices: itemPrices,
      );
    } catch (error) {
      state = state.copyWith(
        status: ItemPricesStatus.error,
        errorMessage: _toFailure(error).message,
      );
    }
  }

  void onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      state = state.copyWith(searchQuery: value.trim());
      unawaited(loadItemPrices(resetSearch: false));
    });
  }

  Future<ItemPriceEntity> getItemPriceDetail(String id) async {
    final Map<String, dynamic> json = await _getWithFieldFallback(
      path: '${ApiConstants.itemPricePath}/${Uri.encodeComponent(id)}',
      fields: ApiConstants.itemPriceFields,
    );

    final Map<String, dynamic> data =
        (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    return _mapItemPrice(data);
  }

  Future<List<ItemPriceItemOption>> fetchItemOptions({
    String query = '',
    int limit = 20,
  }) async {
    final String normalizedQuery = query.trim();
    if (normalizedQuery.isEmpty) {
      return fetchInitialItemOptions(limit: limit);
    }

    final Map<String, dynamic> json = await _apiClient.get(
      _searchLinkPath,
      queryParameters: <String, dynamic>{
        'doctype': 'Item',
        'txt': normalizedQuery,
        'page_length': limit.clamp(1, 100),
        'reference_doctype': 'Item Price',
        'ignore_user_permissions': 0,
        'query': 'erpnext.controllers.queries.item_query',
        'filters': jsonEncode(<String, dynamic>{
          'disabled': 0,
        }),
      },
    );

    final List<_SearchLinkCandidate> candidates = _parseSearchLinkCandidates(
      json,
    );
    if (candidates.isEmpty) {
      return const <ItemPriceItemOption>[];
    }

    final List<String> identifiers = candidates
        .map((_SearchLinkCandidate candidate) => candidate.value.trim())
        .where((String value) => value.isNotEmpty)
        .toSet()
        .toList(growable: false);

    return _fetchItemOptionsByIds(identifiers);
  }

  Future<List<ItemPriceItemOption>> fetchInitialItemOptions({
    int limit = 20,
  }) async {
    final Map<String, dynamic> json = await _getWithFieldFallback(
      path: ApiConstants.itemPath,
      fields: const <String>['name', 'item_code', 'item_name', 'stock_uom'],
      queryParameters: <String, dynamic>{
        'order_by': 'item_name asc',
        'limit_page_length': limit.clamp(1, 100),
        'filters': jsonEncode(<List<dynamic>>[
          <dynamic>['Item', 'disabled', '=', 0],
        ]),
      },
    );
    return _mapItemOptionsFromRows(
      (json['data'] as List<dynamic>?) ?? const <dynamic>[],
    );
  }

  Future<List<String>> fetchPriceListOptions() async {
    return _fetchAllNameOptions(
      endpoint: ApiConstants.priceListPath,
      fallbackWhenEmpty: const <String>['Standard Selling'],
    );
  }

  Future<List<String>> fetchCurrencyOptions() async {
    try {
      return _fetchAllNameOptions(
        endpoint: ApiConstants.currencyPath,
        filters: const <List<dynamic>>[
          <dynamic>['Currency', 'enabled', '=', 1],
        ],
      );
    } catch (_) {
      return _fetchAllNameOptions(endpoint: ApiConstants.currencyPath);
    }
  }

  Future<List<String>> fetchUomOptions() async {
    return _fetchAllNameOptions(endpoint: ApiConstants.uomPath);
  }

  Future<List<ItemUomRow>> fetchItemUomRows(String itemCode) {
    return _itemUomRemoteDataSource.fetchItemUomRows(itemCode);
  }

  Future<List<ItemPriceItemOption>> _fetchItemOptionsByIds(
    List<String> ids,
  ) async {
    if (ids.isEmpty) {
      return const <ItemPriceItemOption>[];
    }

    final Map<String, dynamic> json = await _getWithFieldFallback(
      path: ApiConstants.itemPath,
      fields: const <String>['name', 'item_code', 'item_name', 'stock_uom'],
      queryParameters: <String, dynamic>{
        'filters': jsonEncode(<List<dynamic>>[
          <dynamic>['Item', 'disabled', '=', 0],
        ]),
        'or_filters': jsonEncode(<List<dynamic>>[
          <dynamic>['Item', 'name', 'in', ids],
          <dynamic>['Item', 'item_code', 'in', ids],
        ]),
        'limit_page_length': ids.length * 2,
        'order_by': 'modified desc',
      },
    );

    final List<ItemPriceItemOption> resolved = _mapItemOptionsFromRows(
      (json['data'] as List<dynamic>?) ?? const <dynamic>[],
    );
    return resolved;
  }

  List<ItemPriceItemOption> _mapItemOptionsFromRows(List<dynamic> raw) {
    final Map<String, ItemPriceItemOption> byCode =
        <String, ItemPriceItemOption>{};
    for (final Map<String, dynamic> row in raw.whereType<Map<String, dynamic>>()) {
      final String itemCode = (row['item_code'] as String? ?? '').trim();
      final String itemName = (row['item_name'] as String? ?? '').trim();
      final String stockUom = (row['stock_uom'] as String? ?? '').trim();
      final String fallbackName = (row['name'] as String? ?? '').trim();
      final String value = itemCode.isNotEmpty ? itemCode : fallbackName;
      if (value.isEmpty) {
        continue;
      }

      final String lead = itemCode.isNotEmpty ? itemCode : fallbackName;
      final String label = itemName.isNotEmpty && itemName != lead
          ? '$lead - $itemName'
          : lead;
      byCode[value] = ItemPriceItemOption(
        value: value,
        label: label,
        itemName: itemName.isNotEmpty ? itemName : lead,
        stockUom: stockUom,
      );
    }

    final List<ItemPriceItemOption> options = byCode.values.toList(
      growable: false,
    );
    options.sort(
      (ItemPriceItemOption a, ItemPriceItemOption b) =>
          a.label.toLowerCase().compareTo(b.label.toLowerCase()),
    );
    return options;
  }

  List<_SearchLinkCandidate> _parseSearchLinkCandidates(
    Map<String, dynamic> json,
  ) {
    final dynamic root =
        json['message'] ?? json['results'] ?? json['data'] ?? <dynamic>[];
    final List<dynamic> raw = root is List ? root : <dynamic>[];
    final Set<String> seen = <String>{};
    final List<_SearchLinkCandidate> candidates = <_SearchLinkCandidate>[];

    for (final dynamic row in raw) {
      String value = '';
      String label = '';

      if (row is Map<String, dynamic>) {
        value = (row['value'] as String? ?? row['name'] as String? ?? '').trim();
        label = _stripHtml(
          (row['label'] as String? ??
                  row['description'] as String? ??
                  row['value'] as String? ??
                  row['name'] as String? ??
                  '')
              .trim(),
        );
      } else if (row is List && row.isNotEmpty) {
        value = '${row.first}'.trim();
        if (row.length > 1) {
          label = _stripHtml('${row[1]}'.trim());
        }
      }

      if (value.isEmpty || !seen.add(value.toLowerCase())) {
        continue;
      }

      candidates.add(
        _SearchLinkCandidate(
          value: value,
          label: label.isEmpty ? value : label,
        ),
      );
    }

    return candidates;
  }

  String _stripHtml(String value) {
    return value.replaceAll(RegExp(r'<[^>]*>'), '').trim();
  }

  Future<Failure?> createItemPrice({
    String? priceId,
    required String itemCode,
    required String itemName,
    required String uom,
    required String priceList,
    required String currency,
    required String validFrom,
    required double rate,
  }) async {
    try {
      final String id = (priceId ?? '').trim();
      final Map<String, dynamic> payload = <String, dynamic>{
        if (id.isNotEmpty) 'name': id,
        'item_code': itemCode.trim(),
        if (itemName.trim().isNotEmpty) 'item_name': itemName.trim(),
        if (uom.trim().isNotEmpty) 'uom': uom.trim(),
        'price_list': priceList.trim(),
        'currency': currency.trim(),
        'valid_from': validFrom.trim(),
        'price_list_rate': rate,
      };

      await _apiClient.post(ApiConstants.itemPricePath, data: payload);
      await loadItemPrices(resetSearch: false);
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Future<Failure?> updateItemPrice({
    required String id,
    required String itemName,
    required String uom,
    required String priceList,
    required String currency,
    required String validFrom,
    required double rate,
  }) async {
    try {
      final Map<String, dynamic> payload = <String, dynamic>{
        if (itemName.trim().isNotEmpty) 'item_name': itemName.trim(),
        if (uom.trim().isNotEmpty) 'uom': uom.trim(),
        'price_list': priceList.trim(),
        'currency': currency.trim(),
        'valid_from': validFrom.trim(),
        'price_list_rate': rate,
      };

      await _apiClient.put(
        '${ApiConstants.itemPricePath}/${Uri.encodeComponent(id)}',
        data: payload,
      );
      await loadItemPrices(resetSearch: false);
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Future<Failure?> deleteItemPrice(String id) async {
    try {
      await _apiClient.delete(
        '${ApiConstants.itemPricePath}/${Uri.encodeComponent(id)}',
      );
      await loadItemPrices(resetSearch: false);
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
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

  Future<List<String>> _fetchAllNameOptions({
    required String endpoint,
    List<String> fallbackWhenEmpty = const <String>[],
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
          'order_by': 'name asc',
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

    if (values.isEmpty) {
      values.addAll(fallbackWhenEmpty);
    }

    final List<String> result = values.toList(growable: false);
    result.sort(
      (String a, String b) => a.toLowerCase().compareTo(b.toLowerCase()),
    );
    return result;
  }

  Map<String, dynamic> _searchParams(String search) {
    final String value = search.trim();
    if (value.isEmpty) {
      return const <String, dynamic>{};
    }
    return <String, dynamic>{
      'or_filters': jsonEncode(<List<dynamic>>[
        <dynamic>['name', 'like', '%$value%'],
        <dynamic>['item_code', 'like', '%$value%'],
        <dynamic>['item_name', 'like', '%$value%'],
        <dynamic>['price_list', 'like', '%$value%'],
        <dynamic>['currency', 'like', '%$value%'],
      ]),
    };
  }

  ItemPriceEntity _mapItemPrice(Map<String, dynamic> data) {
    return ItemPriceEntity(
      id: (data['name'] as String? ?? '').trim(),
      itemCode: (data['item_code'] as String? ?? '').trim(),
      itemName: (data['item_name'] as String? ?? '').trim(),
      uom: (data['uom'] as String? ?? '').trim(),
      priceList: (data['price_list'] as String? ?? '').trim(),
      currency: (data['currency'] as String? ?? '').trim(),
      validFrom: _toDate(data['valid_from']),
      priceListRate: _toDouble(data['price_list_rate']),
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
}

class ItemPriceItemOption {
  const ItemPriceItemOption({
    required this.value,
    required this.label,
    required this.itemName,
    required this.stockUom,
  });

  final String value;
  final String label;
  final String itemName;
  final String stockUom;
}

class _SearchLinkCandidate {
  const _SearchLinkCandidate({required this.value, required this.label});

  final String value;
  final String label;
}
