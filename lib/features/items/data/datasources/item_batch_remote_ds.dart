import 'dart:convert';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/frappe_api_client.dart';
import '../../domain/entities/item_batch_option.dart';

class ItemBatchRemoteDataSource {
  ItemBatchRemoteDataSource(this._apiClient);

  final FrappeApiClient _apiClient;

  static const String _searchLinkPath =
      '/api/method/frappe.desk.search.search_link';
  static const String _getBatchNoQuery = 'erpnext.controllers.queries.get_batch_no';
  static const Duration _cacheTtl = Duration(minutes: 2);
  static final Map<String, _CacheEntry<List<ItemBatchOption>>> _cache =
      <String, _CacheEntry<List<ItemBatchOption>>>{};

  static void clearRuntimeCache() {
    _cache.clear();
  }

  Future<List<ItemBatchOption>> fetchValidBatches({
    required String itemCode,
    required String warehouse,
    required String postingDate,
    required double qty,
    String referenceDoctype = 'Sales Invoice',
    int limit = 10,
  }) async {
    final String normalizedItemCode = itemCode.trim();
    final String normalizedWarehouse = warehouse.trim();
    final String normalizedPostingDate = postingDate.trim();
    final double normalizedQty = qty.abs();
    final int normalizedLimit = limit.clamp(1, 50);
    if (normalizedItemCode.isEmpty ||
        normalizedWarehouse.isEmpty ||
        normalizedPostingDate.isEmpty ||
        normalizedQty <= 0) {
      return const <ItemBatchOption>[];
    }

    final String cacheKey =
        '$normalizedItemCode|$normalizedWarehouse|$normalizedPostingDate|$normalizedQty|$normalizedLimit';
    final _CacheEntry<List<ItemBatchOption>>? cached = _cache[cacheKey];
    if (cached != null && !cached.isExpired(_cacheTtl)) {
      return cached.value;
    }

    final Map<String, dynamic> json = await _apiClient.get(
      _searchLinkPath,
      queryParameters: <String, dynamic>{
        'doctype': 'Batch',
        'txt': '',
        'query': _getBatchNoQuery,
        'reference_doctype': referenceDoctype.trim().isEmpty
            ? 'Sales Invoice'
            : referenceDoctype.trim(),
        'ignore_user_permissions': 0,
        'page_length': normalizedLimit,
        'filters': jsonEncode(<String, dynamic>{
          'item_code': normalizedItemCode,
          'warehouse': normalizedWarehouse,
          'posting_date': normalizedPostingDate,
          'qty': normalizedQty,
        }),
      },
    );

    final List<String> batchNames = _parseBatchNames(json);
    if (batchNames.isEmpty) {
      const List<ItemBatchOption> empty = <ItemBatchOption>[];
      _cache[cacheKey] = _CacheEntry<List<ItemBatchOption>>(empty);
      return empty;
    }

    final Map<String, DateTime?> expiryByBatch = await _fetchBatchExpiries(
      batchNames,
    );
    final List<ItemBatchOption> options = List<ItemBatchOption>.unmodifiable(
      batchNames
          .map(
            (String batchName) => ItemBatchOption(
              batchNo: batchName,
              expiryDate: expiryByBatch[batchName],
            ),
          )
          .toList(growable: false),
    );
    _cache[cacheKey] = _CacheEntry<List<ItemBatchOption>>(options);
    return options;
  }

  Future<List<ItemBatchOption>> fetchRecentBatchesForItem({
    required String itemCode,
    String itemId = '',
    int limit = 10,
  }) async {
    final List<String> itemCandidates = <String>[
      itemId.trim(),
      itemCode.trim(),
    ].where((String value) => value.isNotEmpty).toSet().toList(growable: false);
    if (itemCandidates.isEmpty) {
      return const <ItemBatchOption>[];
    }

    final int normalizedLimit = limit.clamp(1, 50);
    final Map<String, dynamic> json = await _apiClient.get(
      ApiConstants.batchPath,
      queryParameters: <String, dynamic>{
        'fields': jsonEncode(<String>['name', 'batch_id', 'expiry_date', 'item']),
        'filters': jsonEncode(<List<dynamic>>[
          <dynamic>['Batch', 'item', 'in', itemCandidates],
        ]),
        'order_by': 'modified desc',
        'limit_page_length': normalizedLimit,
      },
    );

    final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
    final List<ItemBatchOption> options = <ItemBatchOption>[];
    final Set<String> seen = <String>{};
    for (final Map<String, dynamic> row in raw.whereType<Map<String, dynamic>>()) {
      final String batchNo =
          (row['batch_id'] as String? ?? row['name'] as String? ?? '').trim();
      if (batchNo.isEmpty || !seen.add(batchNo.toLowerCase())) {
        continue;
      }
      options.add(
        ItemBatchOption(
          batchNo: batchNo,
          expiryDate: DateTime.tryParse(
            (row['expiry_date'] as String? ?? '').trim(),
          ),
        ),
      );
    }
    return List<ItemBatchOption>.unmodifiable(options);
  }

  List<String> _parseBatchNames(Map<String, dynamic> json) {
    final dynamic root =
        json['message'] ?? json['results'] ?? json['data'] ?? <dynamic>[];
    final List<dynamic> raw = root is List ? root : <dynamic>[];
    final Set<String> seen = <String>{};
    final List<String> names = <String>[];

    for (final dynamic row in raw) {
      String batchName = '';
      if (row is Map<String, dynamic>) {
        batchName =
            (row['value'] as String? ??
                    row['name'] as String? ??
                    row['batch_id'] as String? ??
                    '')
                .trim();
      } else if (row is List && row.isNotEmpty) {
        batchName = '${row.first}'.trim();
      }

      if (batchName.isEmpty || !seen.add(batchName)) {
        continue;
      }
      names.add(batchName);
    }

    return names;
  }

  Future<Map<String, DateTime?>> _fetchBatchExpiries(List<String> batchNames) async {
    final Map<String, dynamic> json = await _apiClient.get(
      ApiConstants.batchPath,
      queryParameters: <String, dynamic>{
        'fields': jsonEncode(<String>['name', 'expiry_date']),
        'filters': jsonEncode(<List<dynamic>>[
          <dynamic>['Batch', 'name', 'in', batchNames],
        ]),
        'limit_page_length': batchNames.length,
      },
    );

    final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
    final Map<String, DateTime?> expiryByBatch = <String, DateTime?>{};
    for (final Map<String, dynamic> row in raw.whereType<Map<String, dynamic>>()) {
      final String name = (row['name'] as String? ?? '').trim();
      if (name.isEmpty) {
        continue;
      }
      expiryByBatch[name] = DateTime.tryParse(
        (row['expiry_date'] as String? ?? '').trim(),
      );
    }
    return expiryByBatch;
  }
}

class _CacheEntry<T> {
  _CacheEntry(this.value) : cachedAt = DateTime.now();

  final T value;
  final DateTime cachedAt;

  bool isExpired(Duration ttl) => DateTime.now().difference(cachedAt) > ttl;
}
