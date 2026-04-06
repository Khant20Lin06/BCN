import 'dart:convert';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/frappe_api_client.dart';
import '../../domain/entities/item_transaction_meta.dart';
import '../../domain/entities/item_uom_row.dart';
import '../../domain/utils/item_uom_support.dart';

class ItemUomRemoteDataSource {
  ItemUomRemoteDataSource(this._apiClient);

  final FrappeApiClient _apiClient;

  static const Duration _cacheTtl = Duration(minutes: 10);
  static final Map<String, _CacheEntry<ItemTransactionMeta>> _metaCache =
      <String, _CacheEntry<ItemTransactionMeta>>{};

  static void clearRuntimeCache() {
    _metaCache.clear();
  }

  Future<List<ItemUomRow>> fetchItemUomRows(String itemCode) async {
    final ItemTransactionMeta meta = await fetchItemTransactionMeta(itemCode);
    return List<ItemUomRow>.from(meta.uomRows, growable: false);
  }

  Future<ItemTransactionMeta> fetchItemTransactionMeta(String itemCode) async {
    final String normalizedItemCode = itemCode.trim();
    if (normalizedItemCode.isEmpty) {
      return const ItemTransactionMeta(
        itemCode: '',
        uomRows: <ItemUomRow>[],
        hasBatchNo: false,
        createNewBatch: false,
        hasSerialNo: false,
        hasExpiryDate: false,
      );
    }

    final _CacheEntry<ItemTransactionMeta>? cached = _metaCache[normalizedItemCode];
    if (cached != null && !cached.isExpired(_cacheTtl)) {
      return cached.value;
    }

    final String? itemName = await _resolveItemName(normalizedItemCode);
    if (itemName == null || itemName.isEmpty) {
      return ItemTransactionMeta(
        itemCode: normalizedItemCode,
        uomRows: const <ItemUomRow>[],
        hasBatchNo: false,
        createNewBatch: false,
        hasSerialNo: false,
        hasExpiryDate: false,
      );
    }

    final Map<String, dynamic> json = await _apiClient.get(
      '${ApiConstants.itemPath}/${Uri.encodeComponent(itemName)}',
      queryParameters: <String, dynamic>{
        'fields': jsonEncode(<String>[
          'name',
          'item_code',
          'stock_uom',
          'uoms',
          'has_batch_no',
          'create_new_batch',
          'has_serial_no',
          'has_expiry_date',
        ]),
      },
    );

    final Map<String, dynamic> data =
        (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final List<ItemUomRow> rows = normalizeItemUomRows(
      stockUom: (data['stock_uom'] as String? ?? '').trim(),
      rawRows: data['uoms'] as List<dynamic>?,
    );
    final ItemTransactionMeta meta = ItemTransactionMeta(
      itemCode: (data['item_code'] as String? ?? normalizedItemCode).trim(),
      uomRows: List<ItemUomRow>.unmodifiable(rows),
      hasBatchNo: _toBool(data['has_batch_no']),
      createNewBatch: _toBool(data['create_new_batch']),
      hasSerialNo: _toBool(data['has_serial_no']),
      hasExpiryDate: _toBool(data['has_expiry_date']),
    );

    _metaCache[normalizedItemCode] = _CacheEntry<ItemTransactionMeta>(meta);
    final String resolvedItemCode = meta.itemCode;
    final String resolvedName = (data['name'] as String? ?? '').trim();
    if (resolvedItemCode.isNotEmpty) {
      _metaCache[resolvedItemCode] = _CacheEntry<ItemTransactionMeta>(meta);
    }
    if (resolvedName.isNotEmpty) {
      _metaCache[resolvedName] = _CacheEntry<ItemTransactionMeta>(meta);
    }

    return meta;
  }

  Future<String?> _resolveItemName(String itemCode) async {
    final Map<String, dynamic> json = await _apiClient.get(
      ApiConstants.itemPath,
      queryParameters: <String, dynamic>{
        'fields': jsonEncode(<String>['name', 'item_code']),
        'or_filters': jsonEncode(<List<dynamic>>[
          <dynamic>['Item', 'name', '=', itemCode],
          <dynamic>['Item', 'item_code', '=', itemCode],
        ]),
        'order_by': 'modified desc',
        'limit_page_length': 1,
      },
    );

    final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
    Map<String, dynamic>? row;
    for (final dynamic value in raw) {
      if (value is Map<String, dynamic>) {
        row = value;
        break;
      }
    }
    final String resolved = (row?['name'] as String? ?? '').trim();
    if (resolved.isNotEmpty) {
      return resolved;
    }
    return itemCode;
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
}

class _CacheEntry<T> {
  _CacheEntry(this.value) : cachedAt = DateTime.now();

  final T value;
  final DateTime cachedAt;

  bool isExpired(Duration ttl) => DateTime.now().difference(cachedAt) > ttl;
}
