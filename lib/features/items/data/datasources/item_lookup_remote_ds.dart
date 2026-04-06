import 'dart:convert';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/frappe_api_client.dart';

enum ItemLookupScope { sales, purchase }

class ItemLookupOption {
  const ItemLookupOption({
    required this.value,
    required this.label,
    required this.itemCode,
    this.stockUom = '',
    this.barcode,
    this.itemGroup = '',
    this.image,
    this.standardRate,
    this.valuationRate,
  });

  final String value;
  final String label;
  final String itemCode;
  final String stockUom;
  final String? barcode;
  final String itemGroup;
  final String? image;
  final double? standardRate;
  final double? valuationRate;

  ItemLookupOption copyWith({
    String? value,
    String? label,
    String? itemCode,
    String? stockUom,
    String? barcode,
    String? itemGroup,
    String? image,
    double? standardRate,
    double? valuationRate,
  }) {
    return ItemLookupOption(
      value: value ?? this.value,
      label: label ?? this.label,
      itemCode: itemCode ?? this.itemCode,
      stockUom: stockUom ?? this.stockUom,
      barcode: barcode ?? this.barcode,
      itemGroup: itemGroup ?? this.itemGroup,
      image: image ?? this.image,
      standardRate: standardRate ?? this.standardRate,
      valuationRate: valuationRate ?? this.valuationRate,
    );
  }
}

class ItemLookupRemoteDataSource {
  ItemLookupRemoteDataSource(this._apiClient);

  final FrappeApiClient _apiClient;
  static const String _searchLinkPath =
      '/api/method/frappe.desk.search.search_link';

  static const Duration _cacheTtl = Duration(minutes: 5);
  static final Map<String, _CacheEntry<List<ItemLookupOption>>> _searchCache =
      <String, _CacheEntry<List<ItemLookupOption>>>{};
  static final Map<String, _CacheEntry<ItemLookupOption?>> _barcodeCache =
      <String, _CacheEntry<ItemLookupOption?>>{};
  static final Map<String, _CacheEntry<List<ItemLookupOption>>> _catalogCache =
      <String, _CacheEntry<List<ItemLookupOption>>>{};

  static void clearRuntimeCache() {
    _searchCache.clear();
    _barcodeCache.clear();
    _catalogCache.clear();
  }

  Future<void> prefetchTopItems({
    required ItemLookupScope scope,
    int limit = 10,
  }) async {
    await fetchTopItems(scope: scope, limit: limit);
  }

  Future<List<ItemLookupOption>> fetchTopItems({
    required ItemLookupScope scope,
    int limit = 10,
  }) async {
    final List<ItemLookupOption>? cachedCatalog = _freshCatalog(scope);
    if (cachedCatalog != null && cachedCatalog.isNotEmpty) {
      return cachedCatalog.take(limit.clamp(1, 50)).toList(growable: false);
    }
    return searchItems(scope: scope, query: '', limit: limit);
  }

  Future<List<ItemLookupOption>> fetchCatalog({
    required ItemLookupScope scope,
  }) async {
    final List<ItemLookupOption>? cachedCatalog = _freshCatalog(scope);
    if (cachedCatalog != null) {
      return cachedCatalog;
    }
    return searchItems(scope: scope, query: '', limit: 50);
  }

  Future<void> warmCatalog({
    required ItemLookupScope scope,
  }) async {
    await fetchTopItems(scope: scope, limit: 50);
  }

  Future<List<ItemLookupOption>> searchItems({
    required ItemLookupScope scope,
    required String query,
    int limit = 25,
  }) async {
    final String normalizedQuery = query.trim();
    final int normalizedLimit = limit.clamp(1, 50);
    final String cacheKey =
        '${scope.name}|$normalizedLimit|${normalizedQuery.toLowerCase()}';
    if (normalizedQuery.isEmpty) {
      final List<ItemLookupOption>? cachedCatalog = _freshCatalog(scope);
      if (cachedCatalog != null && cachedCatalog.isNotEmpty) {
        return cachedCatalog
            .take(normalizedLimit)
            .toList(growable: false);
      }
    }
    final _CacheEntry<List<ItemLookupOption>>? cached = _searchCache[cacheKey];
    if (cached != null && !cached.isExpired(_cacheTtl)) {
      return cached.value;
    }

    final List<ItemLookupOption> results =
        await _searchItemsViaWebsiteLinkField(
          scope: scope,
          query: normalizedQuery,
          limit: normalizedLimit,
        );
    final List<ItemLookupOption> enriched = await _enrichOptionsFromItems(
      scope: scope,
      options: results,
    );
    final List<ItemLookupOption> immutable = List<ItemLookupOption>.unmodifiable(
      enriched,
    );
    _searchCache[cacheKey] = _CacheEntry<List<ItemLookupOption>>(immutable);
    if (normalizedQuery.isEmpty && immutable.isNotEmpty) {
      _catalogCache[scope.name] = _CacheEntry<List<ItemLookupOption>>(immutable);
    }
    return immutable;
  }

  Future<List<ItemLookupOption>> fetchItemsPage({
    required ItemLookupScope scope,
    String query = '',
    int limit = 25,
    int offset = 0,
  }) async {
    final String normalizedQuery = query.trim();
    final int normalizedLimit = limit.clamp(1, 100);
    return _fetchItems(
      scope: scope,
      filters: _baseFilters(scope),
      search: normalizedQuery,
      limit: normalizedLimit,
      offset: offset,
    );
  }

  Future<ItemLookupOption?> findItemByBarcode({
    required ItemLookupScope scope,
    required String barcode,
  }) async {
    final String normalized = barcode.trim();
    if (normalized.isEmpty) {
      return null;
    }

    final String cacheKey = '${scope.name}|${normalized.toLowerCase()}';
    final _CacheEntry<ItemLookupOption?>? cached = _barcodeCache[cacheKey];
    if (cached != null && !cached.isExpired(_cacheTtl)) {
      return cached.value;
    }

    final ItemLookupOption? matched = await _findExactLookupOptionViaSearchLink(
      scope: scope,
      search: normalized,
    );

    _barcodeCache[cacheKey] = _CacheEntry<ItemLookupOption?>(matched);
    return matched;
  }

  List<List<dynamic>> _baseFilters(ItemLookupScope scope) {
    return <List<dynamic>>[
      <dynamic>['Item', 'disabled', '=', 0],
      <dynamic>[
        'Item',
        scope == ItemLookupScope.sales ? 'is_sales_item' : 'is_purchase_item',
        '=',
        1,
      ],
    ];
  }

  Future<List<ItemLookupOption>> _fetchItems({
    required ItemLookupScope scope,
    required List<List<dynamic>> filters,
    required String search,
    required int limit,
    int offset = 0,
  }) async {
    final Map<String, dynamic> json = await _apiClient.get(
      ApiConstants.itemPath,
      queryParameters: <String, dynamic>{
        'fields': jsonEncode(<String>[
          'name',
          'item_code',
          'item_name',
          'item_group',
          'stock_uom',
          'barcode',
          'image',
          'valuation_rate',
          'standard_rate',
        ]),
        'filters': jsonEncode(filters),
        if (search.trim().isNotEmpty)
          'or_filters': jsonEncode(<List<dynamic>>[
            <dynamic>['Item', 'item_name', 'like', '%$search%'],
            <dynamic>['Item', 'item_code', 'like', '%$search%'],
            <dynamic>['Item', 'barcode', 'like', '%$search%'],
          ]),
        'order_by': search.trim().isEmpty ? 'item_name asc' : 'modified desc',
        'limit_page_length': limit,
        if (offset > 0) 'limit_start': offset,
      },
    );
    return _parseItemsFromListResponse(json);
  }

  Future<List<ItemLookupOption>> _searchItemsViaWebsiteLinkField({
    required ItemLookupScope scope,
    required String query,
    required int limit,
  }) async {
    final Map<String, dynamic> json = await _apiClient.get(
      _searchLinkPath,
      queryParameters: <String, dynamic>{
        'doctype': 'Item',
        'txt': query,
        'page_length': limit,
        'reference_doctype': scope == ItemLookupScope.sales
            ? 'Sales Invoice'
            : 'Purchase Invoice',
        'ignore_user_permissions': 0,
        'filters': jsonEncode(_searchLinkFilters(scope)),
      },
    );

    final List<ItemLookupOption> parsed = _parseSearchLinkResponse(json);
    if (parsed.isNotEmpty) {
      return parsed.take(limit).toList(growable: false);
    }

    return _fetchItems(
      scope: scope,
      filters: _baseFilters(scope),
      search: query,
      limit: limit,
    );
  }

  Map<String, dynamic> _searchLinkFilters(ItemLookupScope scope) {
    return <String, dynamic>{
      'disabled': 0,
      scope == ItemLookupScope.sales ? 'is_sales_item' : 'is_purchase_item': 1,
    };
  }

  Future<ItemLookupOption?> _findExactLookupOptionViaSearchLink({
    required ItemLookupScope scope,
    required String search,
  }) async {
    final String lowered = search.trim().toLowerCase();
    final String normalizedKey = _normalizeLooseIdentifier(search);
    if (lowered.isEmpty) {
      return null;
    }

    final ItemLookupOption? localMatch = _findCachedExactMatch(
      scope: scope,
      lowered: lowered,
      normalizedKey: normalizedKey,
    );
    if (localMatch != null) {
      return localMatch;
    }

    final List<String> variants = _buildExactLookupVariants(search);
    for (final _SearchLinkAttempt attempt in _buildSearchLinkAttempts(scope)) {
      for (final String candidate in variants) {
        try {
          final Map<String, dynamic> json = await _apiClient.get(
            _searchLinkPath,
            queryParameters: <String, dynamic>{
              'doctype': 'Item',
              'txt': candidate,
              'page_length': 10,
              'reference_doctype': attempt.referenceDoctype,
              'ignore_user_permissions': 0,
              if (attempt.query != null) 'query': attempt.query,
              if (attempt.filters.isNotEmpty)
                'filters': jsonEncode(attempt.filters),
            },
          );
          final _SearchLinkItemKeys keys = _parseSearchLinkItemKeys(json);
          final String? itemId = await _resolveSearchLinkItemId(
            scope: scope,
            keys: keys,
            lowered: lowered,
            normalizedKey: normalizedKey,
          );
          if (itemId == null || itemId.trim().isEmpty) {
            continue;
          }
          final List<ItemLookupOption> matches = await _fetchItemsByIdsForExactLookup(
            scope: scope,
            ids: <String>{itemId},
            limit: 1,
          );
          if (matches.isNotEmpty) {
            return matches.first;
          }
        } catch (_) {
          continue;
        }
      }
    }

    return null;
  }

  ItemLookupOption? _findCachedExactMatch({
    required ItemLookupScope scope,
    required String lowered,
    required String normalizedKey,
  }) {
    final Iterable<List<ItemLookupOption>> cachedPools = <List<ItemLookupOption>>[
      ..._catalogCache.entries
          .where((MapEntry<String, _CacheEntry<List<ItemLookupOption>>> entry) {
            return entry.key == scope.name && !entry.value.isExpired(_cacheTtl);
          })
          .map((MapEntry<String, _CacheEntry<List<ItemLookupOption>>> entry) {
            return entry.value.value;
          }),
      ..._searchCache.entries
          .where((MapEntry<String, _CacheEntry<List<ItemLookupOption>>> entry) {
            return entry.key.startsWith('${scope.name}|') &&
                !entry.value.isExpired(_cacheTtl);
          })
          .map((MapEntry<String, _CacheEntry<List<ItemLookupOption>>> entry) {
            return entry.value.value;
          }),
    ];

    for (final List<ItemLookupOption> pool in cachedPools) {
      for (final ItemLookupOption option in pool) {
        final List<String> exactCandidates = <String>[
          option.value,
          option.itemCode,
          option.barcode ?? '',
        ];
        for (final String candidate in exactCandidates) {
          final String normalizedCandidate = candidate.trim().toLowerCase();
          if (normalizedCandidate == lowered) {
            return option;
          }
          if (normalizedKey.isNotEmpty) {
            final String looseCandidate = _normalizeLooseIdentifier(candidate);
            if (looseCandidate.isNotEmpty && looseCandidate == normalizedKey) {
              return option;
            }
          }
        }
      }
    }

    return null;
  }

  Future<String?> _resolveSearchLinkItemId({
    required ItemLookupScope scope,
    required _SearchLinkItemKeys keys,
    required String lowered,
    required String normalizedKey,
  }) async {
    if (keys.names.isNotEmpty) {
      final String? itemId = await _fetchSingleResolvedItemIdByField(
        scope: scope,
        fieldName: 'name',
        values: keys.names,
        lowered: lowered,
        normalizedKey: normalizedKey,
      );
      if (itemId != null) {
        return itemId;
      }
    }
    if (keys.itemCodes.isNotEmpty) {
      final String? itemId = await _fetchSingleResolvedItemIdByField(
        scope: scope,
        fieldName: 'item_code',
        values: keys.itemCodes,
        lowered: lowered,
        normalizedKey: normalizedKey,
      );
      if (itemId != null) {
        return itemId;
      }
    }
    return null;
  }

  Future<String?> _fetchSingleResolvedItemIdByField({
    required ItemLookupScope scope,
    required String fieldName,
    required Set<String> values,
    required String lowered,
    required String normalizedKey,
  }) async {
    if (values.isEmpty) {
      return null;
    }

    final List<String> valueList = values.toList(growable: false);
    const int chunkSize = 50;
    for (int index = 0; index < valueList.length; index += chunkSize) {
      final List<String> chunk = valueList
          .skip(index)
          .take(chunkSize)
          .toList(growable: false);
      try {
        final Map<String, dynamic> json = await _apiClient.get(
          ApiConstants.itemPath,
          queryParameters: <String, dynamic>{
            'fields': jsonEncode(<String>['name', 'item_code']),
            'filters': jsonEncode(<List<dynamic>>[
              ..._baseFilters(scope),
              <dynamic>['Item', fieldName, 'in', chunk],
            ]),
            'order_by': 'modified desc',
            'limit_page_length': chunk.length,
          },
        );
        final List<Map<String, dynamic>> rows =
            ((json['data'] as List<dynamic>?) ?? const <dynamic>[])
                .whereType<Map<String, dynamic>>()
                .toList(growable: false);
        if (rows.length == 1) {
          final String id = (rows.first['name'] as String? ?? '').trim();
          if (id.isNotEmpty) {
            return id;
          }
        }
        final String? itemId = _pickExactItemIdFromRows(
          rows,
          lowered,
          normalizedKey,
        );
        if (itemId != null) {
          return itemId;
        }
      } catch (_) {
        continue;
      }
    }
    return null;
  }

  Future<List<ItemLookupOption>> _fetchItemsByIdsForExactLookup({
    required ItemLookupScope scope,
    required Set<String> ids,
    required int limit,
  }) async {
    if (ids.isEmpty || limit <= 0) {
      return const <ItemLookupOption>[];
    }

    final Map<String, dynamic> json = await _apiClient.get(
      ApiConstants.itemPath,
      queryParameters: <String, dynamic>{
        'fields': jsonEncode(<String>[
          'name',
          'item_code',
          'item_name',
          'item_group',
          'stock_uom',
          'image',
          'valuation_rate',
          'standard_rate',
        ]),
        'filters': jsonEncode(<List<dynamic>>[
          ..._baseFilters(scope),
          <dynamic>['Item', 'name', 'in', ids.toList(growable: false)],
        ]),
        'order_by': 'modified desc',
        'limit_page_length': limit,
      },
    );
    return _parseItemsFromListResponse(json);
  }

  String? _pickExactItemIdFromRows(
    List<Map<String, dynamic>> rows,
    String lowered,
    String normalizedKey,
  ) {
    for (final Map<String, dynamic> row in rows) {
      final String name = (row['name'] as String? ?? '').trim();
      final String itemCode = (row['item_code'] as String? ?? '').trim();
      final String normalizedItemCode = _normalizeLooseIdentifier(itemCode);
      if (name.toLowerCase() == lowered ||
          itemCode.toLowerCase() == lowered ||
          (normalizedKey.isNotEmpty &&
              normalizedItemCode.isNotEmpty &&
              normalizedItemCode == normalizedKey)) {
        if (name.isNotEmpty) {
          return name;
        }
        if (itemCode.isNotEmpty) {
          return itemCode;
        }
      }
    }
    if (rows.length == 1) {
      final String onlyName = (rows.first['name'] as String? ?? '').trim();
      if (onlyName.isNotEmpty) {
        return onlyName;
      }
      final String onlyItemCode =
          (rows.first['item_code'] as String? ?? '').trim();
      if (onlyItemCode.isNotEmpty) {
        return onlyItemCode;
      }
    }
    return null;
  }

  List<String> _buildExactLookupVariants(String search) {
    final String raw = search.trim();
    final String normalized = _normalizeLooseIdentifier(search);
    if (raw.isEmpty) {
      return const <String>[];
    }
    final List<String> variants = <String>[raw];
    if (normalized.isNotEmpty &&
        normalized.toLowerCase() != raw.toLowerCase()) {
      variants.add(normalized);
    }
    return variants;
  }

  List<_SearchLinkAttempt> _buildSearchLinkAttempts(ItemLookupScope scope) {
    final Map<String, dynamic> sharedFilters = _searchLinkFilters(scope);
    return <_SearchLinkAttempt>[
      _SearchLinkAttempt(
        referenceDoctype: 'Item',
        query: 'erpnext.controllers.queries.item_query',
        filters: sharedFilters,
      ),
      _SearchLinkAttempt(
        referenceDoctype: scope == ItemLookupScope.sales
            ? 'Sales Invoice'
            : 'Purchase Invoice',
        query: 'erpnext.controllers.queries.item_query',
        filters: sharedFilters,
      ),
    ];
  }

  _SearchLinkItemKeys _parseSearchLinkItemKeys(Map<String, dynamic> json) {
    final dynamic root =
        json['message'] ?? json['results'] ?? json['data'] ?? <dynamic>[];
    final List<dynamic> raw = root is List ? root : <dynamic>[];
    final Set<String> names = <String>{};
    final Set<String> itemCodes = <String>{};

    for (final dynamic row in raw) {
      if (row is Map<String, dynamic>) {
        final String primary = _cleanLinkFieldText(
          row['value'] as String? ?? row['name'] as String?,
        );
        final String itemCode = _cleanLinkFieldText(
          row['item_code'] as String? ?? primary,
        );
        if (primary.isNotEmpty) {
          names.add(primary);
        }
        if (itemCode.isNotEmpty) {
          itemCodes.add(itemCode);
        }
        continue;
      }

      if (row is List && row.isNotEmpty) {
        final String primary = _cleanLinkFieldText('${row.first}');
        if (primary.isNotEmpty) {
          names.add(primary);
          itemCodes.add(primary);
        }
        for (final dynamic cell in row.skip(1)) {
          final String candidate = _cleanLinkFieldText('$cell');
          if (_looksLikeSearchLinkIdentifier(candidate)) {
            itemCodes.add(candidate);
          }
        }
      }
    }

    return _SearchLinkItemKeys(names: names, itemCodes: itemCodes);
  }

  bool _looksLikeSearchLinkIdentifier(String value) {
    if (value.isEmpty || value.contains(',')) {
      return false;
    }
    return RegExp(r'[0-9]').hasMatch(value) || RegExp(r'[-_/]').hasMatch(value);
  }

  String _normalizeLooseIdentifier(String? value) {
    final String normalized = (value ?? '').trim().toLowerCase();
    if (normalized.isEmpty) {
      return '';
    }
    return normalized.replaceAll(RegExp(r'[\s\-_\/]+'), '');
  }

  List<ItemLookupOption> _parseItemsFromListResponse(Map<String, dynamic> json) {
    final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
    final Map<String, ItemLookupOption> items = <String, ItemLookupOption>{};
    for (final Map<String, dynamic> row in raw.whereType<Map<String, dynamic>>()) {
      final ItemLookupOption? option = _mapRow(row);
      if (option == null) {
        continue;
      }
      items[option.itemCode] = option;
    }
    return items.values.toList(growable: false);
  }

  List<ItemLookupOption> _parseSearchLinkResponse(Map<String, dynamic> json) {
    final dynamic root =
        json['message'] ?? json['results'] ?? json['data'] ?? <dynamic>[];
    final List<dynamic> raw = root is List ? root : <dynamic>[];
    final Map<String, ItemLookupOption> items = <String, ItemLookupOption>{};

    for (final dynamic row in raw) {
      final ItemLookupOption? option = _mapSearchLinkRow(row);
      if (option == null) {
        continue;
      }
      items[option.itemCode] = option;
    }

    return items.values.toList(growable: false);
  }

  ItemLookupOption? _mapSearchLinkRow(dynamic row) {
    if (row is Map<String, dynamic>) {
      final String value = _cleanLinkFieldText(
        row['value'] as String? ?? row['name'] as String? ?? row['item_code'] as String?,
      );
      if (value.isEmpty) {
        return null;
      }
      final String itemCode = _cleanLinkFieldText(
        row['item_code'] as String? ?? value,
      );
      final String description = _cleanLinkFieldText(
        row['description'] as String? ?? row['label'] as String? ?? row['item_name'] as String?,
      );
      final String label = description.isEmpty || description == itemCode
          ? itemCode
          : description.contains(itemCode)
          ? description
          : '$itemCode - $description';
      return ItemLookupOption(
        value: value,
        label: label,
        itemCode: itemCode,
        stockUom: _cleanLinkFieldText(row['stock_uom'] as String?),
        barcode: _cleanLinkFieldText(row['barcode'] as String?).isEmpty
            ? null
            : _cleanLinkFieldText(row['barcode'] as String?),
        itemGroup: _cleanLinkFieldText(row['item_group'] as String?),
        image: _cleanLinkFieldText(row['image'] as String?).isEmpty
            ? null
            : _cleanLinkFieldText(row['image'] as String?),
        standardRate: _toDouble(row['standard_rate']),
        valuationRate: _toDouble(row['valuation_rate']),
      );
    }

    if (row is List) {
      final String value = row.isNotEmpty ? _cleanLinkFieldText('${row[0]}') : '';
      if (value.isEmpty) {
        return null;
      }
      final String second = row.length > 1 ? _cleanLinkFieldText('${row[1]}') : '';
      final String third = row.length > 2 ? _cleanLinkFieldText('${row[2]}') : '';
      final String label = second.isNotEmpty
          ? second
          : third.isNotEmpty
          ? (third.contains(value) ? third : '$value - $third')
          : value;
      return ItemLookupOption(
        value: value,
        label: label,
        itemCode: value,
      );
    }

    return null;
  }

  ItemLookupOption? _mapRow(Map<String, dynamic> row) {
    final String name = (row['name'] as String? ?? '').trim();
    final String itemCode = (row['item_code'] as String? ?? name).trim();
    if (itemCode.isEmpty) {
      return null;
    }
    final String itemName = (row['item_name'] as String? ?? '').trim();
    final String label =
        itemName.isEmpty || itemName.toLowerCase() == itemCode.toLowerCase()
        ? itemCode
        : '$itemCode - $itemName';
    final String barcode = _resolveBarcodeFromRow(row);
    return ItemLookupOption(
      value: itemCode,
      label: label,
      itemCode: itemCode,
      stockUom: (row['stock_uom'] as String? ?? '').trim(),
      barcode: barcode.isEmpty ? null : barcode,
      itemGroup: (row['item_group'] as String? ?? '').trim(),
      image: (row['image'] as String? ?? '').trim().isEmpty
          ? null
          : (row['image'] as String? ?? '').trim(),
      standardRate: _toDouble(row['standard_rate']),
      valuationRate: _toDouble(row['valuation_rate']),
    );
  }

  Future<List<ItemLookupOption>> _enrichOptionsFromItems({
    required ItemLookupScope scope,
    required List<ItemLookupOption> options,
  }) async {
    if (options.isEmpty) {
      return options;
    }

    final Set<String> itemCodes = options
        .map((ItemLookupOption option) => option.itemCode.trim())
        .where((String value) => value.isNotEmpty)
        .toSet();
    if (itemCodes.isEmpty) {
      return options;
    }

    try {
      final Map<String, dynamic> json = await _apiClient.get(
        ApiConstants.itemPath,
        queryParameters: <String, dynamic>{
          'fields': jsonEncode(<String>[
            'name',
            'item_code',
            'item_name',
            'item_group',
            'stock_uom',
            'barcode',
            'image',
            'valuation_rate',
            'standard_rate',
          ]),
          'filters': jsonEncode(<List<dynamic>>[
            ..._baseFilters(scope),
            <dynamic>['Item', 'item_code', 'in', itemCodes.toList(growable: false)],
          ]),
          'order_by': 'item_name asc',
          'limit_page_length': itemCodes.length,
        },
      );
      final List<ItemLookupOption> rows = _parseItemsFromListResponse(json);
      if (rows.isEmpty) {
        return options;
      }
      final Map<String, ItemLookupOption> enrichedByCode = <String, ItemLookupOption>{
        for (final ItemLookupOption row in rows) row.itemCode.trim(): row,
      };
      return options
          .map((ItemLookupOption option) {
            final ItemLookupOption? enriched = enrichedByCode[option.itemCode.trim()];
            if (enriched == null) {
              return option;
            }
            return option.copyWith(
              label: enriched.label.isNotEmpty ? enriched.label : option.label,
              stockUom: enriched.stockUom.isNotEmpty
                  ? enriched.stockUom
                  : option.stockUom,
              barcode: (enriched.barcode ?? '').trim().isNotEmpty
                  ? enriched.barcode
                  : option.barcode,
              itemGroup: enriched.itemGroup,
              image: enriched.image,
              standardRate: enriched.standardRate,
              valuationRate: enriched.valuationRate,
            );
          })
          .toList(growable: false);
    } catch (_) {
      return options;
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

  String _cleanLinkFieldText(String? value) {
    final String normalized = (value ?? '')
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll('&nbsp;', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return normalized;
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

  List<ItemLookupOption>? _freshCatalog(ItemLookupScope scope) {
    final _CacheEntry<List<ItemLookupOption>>? cached = _catalogCache[scope.name];
    if (cached == null || cached.isExpired(_cacheTtl)) {
      return null;
    }
    return cached.value;
  }
}

class _CacheEntry<T> {
  _CacheEntry(this.value) : cachedAt = DateTime.now();

  final T value;
  final DateTime cachedAt;

  bool isExpired(Duration ttl) => DateTime.now().difference(cachedAt) > ttl;
}

class _SearchLinkItemKeys {
  const _SearchLinkItemKeys({
    required this.names,
    required this.itemCodes,
  });

  final Set<String> names;
  final Set<String> itemCodes;
}

class _SearchLinkAttempt {
  const _SearchLinkAttempt({
    required this.referenceDoctype,
    required this.filters,
    this.query,
  });

  final String referenceDoctype;
  final Map<String, dynamic> filters;
  final String? query;
}
