import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:talker_flutter/talker_flutter.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/logging/app_trace.dart';
import '../../../../core/network/frappe_api_client.dart';
import '../../domain/entities/create_item_input.dart';
import '../../domain/entities/update_item_input.dart';
import '../../domain/value_objects/item_query.dart';
import '../dtos/frappe_list_response_dto.dart';
import '../dtos/item_dto.dart';
import '../mappers/item_mapper.dart';

class ItemRemotePageResult {
  const ItemRemotePageResult({
    required this.items,
    required this.hasMore,
    required this.nextOffset,
  });

  final List<ItemDto> items;
  final bool hasMore;
  final int nextOffset;
}

class ItemRemoteDataSource {
  const ItemRemoteDataSource({
    required FrappeApiClient apiClient,
    required ItemMapper mapper,
    Talker? logger,
  }) : _apiClient = apiClient,
       _mapper = mapper,
       _logger = logger;

  static const String _searchLinkPath =
      '/api/method/frappe.desk.search.search_link';

  final FrappeApiClient _apiClient;
  final ItemMapper _mapper;
  final Talker? _logger;

  Future<List<ItemDto>> fetchItems(ItemQuery query) async {
    return fetchItemsWithContext(query);
  }

  Future<List<ItemDto>> fetchItemsWithContext(
    ItemQuery query, {
    String? priceList,
    String? warehouse,
  }) async {
    final ItemRemotePageResult page = await fetchItemsPageWithContext(
      query,
      priceList: priceList,
      warehouse: warehouse,
    );
    return page.items;
  }

  Future<ItemRemotePageResult> fetchItemsPageWithContext(
    ItemQuery query, {
    String? priceList,
    String? warehouse,
  }) async {
    final List<String> fields = List<String>.from(ApiConstants.itemListFields);
    final Set<String> blockedSearchFields = <String>{};
    while (true) {
      try {
        final String search = (query.search ?? '').trim();
        if (search.isEmpty) {
          return await _fetchPagedItemsPage(
            query,
            fields,
            priceList: priceList,
            warehouse: warehouse,
            blockedSearchFields: blockedSearchFields,
          );
        }
        return await _fetchSearchItemsPage(
          query,
          fields,
          search: search,
          priceList: priceList,
          warehouse: warehouse,
          blockedSearchFields: blockedSearchFields,
        );
      } on DioException catch (error) {
        final String? blockedField = _extractBlockedField(error);
        if (blockedField == null) {
          rethrow;
        }
        final bool hasActiveSearch = (query.search ?? '').trim().isNotEmpty;
        if (hasActiveSearch && blockedSearchFields.add(blockedField)) {
          continue;
        }
        if (fields.remove(blockedField)) {
          continue;
        }
        if (!hasActiveSearch && blockedSearchFields.add(blockedField)) {
          continue;
        }
        rethrow;
      }
    }
  }

  Future<ItemDto> fetchItemDetail(String id) async {
    return fetchItemDetailWithContext(id);
  }

  Future<ItemDto> fetchItemDetailWithContext(
    String id, {
    String? priceList,
    String? warehouse,
  }) async {
    final List<String> fields = List<String>.from(
      ApiConstants.itemDetailFields,
    );
    while (true) {
      try {
        final Map<String, dynamic> json = await _apiClient.get(
          '${ApiConstants.itemPath}/$id',
          queryParameters: <String, dynamic>{'fields': jsonEncode(fields)},
        );

        final Map<String, dynamic> data =
            (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
        final ItemDto dto = ItemDto.fromJson(_normalizeItemPayload(data));
        final _ItemStockLookupResult stockLookup = await _fetchActualQtyMap(
          <ItemDto>[dto],
          warehouse: warehouse,
        );
        final Map<String, _ItemPriceData> priceByCode =
            await _fetchItemPriceMap(<ItemDto>[dto], priceList: priceList);
        return _mergeItemStockQty(
          _mergeItemPrices(<ItemDto>[dto], priceByCode),
          stockLookup.qtyByCode,
          warehouseScoped: stockLookup.warehouseScoped,
        ).first;
      } on DioException catch (error) {
        final String? blockedField = _extractBlockedField(error);
        if (blockedField == null || !fields.remove(blockedField)) {
          rethrow;
        }
      }
    }
  }

  Future<ItemDto> createItem(CreateItemInput input) async {
    final Map<String, dynamic> json = await _apiClient.post(
      ApiConstants.itemPath,
      data: _mapper.createInputToPayload(input),
    );
    final Map<String, dynamic> data =
        (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    return ItemDto.fromJson(_normalizeItemPayload(data));
  }

  Future<ItemDto> updateItem(String id, UpdateItemInput input) async {
    final Map<String, dynamic> json = await _apiClient.put(
      '${ApiConstants.itemPath}/$id',
      data: _mapper.updateInputToPayload(input),
    );
    final Map<String, dynamic> data =
        (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    return ItemDto.fromJson(_normalizeItemPayload(data));
  }

  Future<void> softDeleteItem(String id) async {
    await _apiClient.put(
      '${ApiConstants.itemPath}/$id',
      data: <String, dynamic>{'disabled': 1},
    );
  }

  Future<void> hardDeleteItem(String id) async {
    await _apiClient.delete('${ApiConstants.itemPath}/$id');
  }

  Future<bool> hasLinkedHardDeleteRecords({
    required String id,
    String? itemCode,
  }) async {
    final Set<String> candidates = <String>{id.trim(), (itemCode ?? '').trim()}
      ..removeWhere((String value) => value.isEmpty);

    for (final String candidate in candidates) {
      if (await _hasLinkedRecord(
        doctype: 'Stock Ledger Entry',
        fieldName: 'item_code',
        value: candidate,
      )) {
        return true;
      }
      if (await _hasLinkedRecord(
        doctype: 'Bin',
        fieldName: 'item_code',
        value: candidate,
      )) {
        return true;
      }
    }

    return false;
  }

  Future<List<String>> fetchItemGroups() async {
    return _fetchAllNameOptions(ApiConstants.itemGroupPath);
  }

  Future<List<String>> fetchBrands() async {
    final Map<String, dynamic> json = await _apiClient.get(
      ApiConstants.brandPath,
      queryParameters: <String, dynamic>{
        'fields': jsonEncode(<String>['name', 'brand']),
        'order_by': 'brand asc',
        'limit_page_length': 20,
      },
    );

    final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
    final Set<String> values = <String>{};
    for (final Map<String, dynamic> row
        in raw.whereType<Map<String, dynamic>>()) {
      final String name = (row['name'] as String? ?? '').trim();
      final String brand = (row['brand'] as String? ?? '').trim();
      final String value = brand.isNotEmpty ? brand : name;
      if (value.isNotEmpty) {
        values.add(value);
      }
    }

    final List<String> sorted = values.toList(growable: false);
    sorted.sort(
      (String a, String b) => a.toLowerCase().compareTo(b.toLowerCase()),
    );
    return sorted;
  }

  Future<List<String>> fetchUoms() async {
    return _fetchAllNameOptions(ApiConstants.uomPath);
  }

  Future<List<String>> _fetchAllNameOptions(String endpoint) async {
    const int pageSize = 200;
    int offset = 0;
    final Set<String> values = <String>{};

    while (true) {
      final Map<String, dynamic> json = await _apiClient.get(
        endpoint,
        queryParameters: <String, dynamic>{
          'fields': jsonEncode(<String>['name']),
          'order_by': 'name asc',
          'limit_start': offset,
          'limit_page_length': pageSize,
        },
      );

      final FrappeListResponseDto response = FrappeListResponseDto.fromJson(
        json,
      );
      final List<String> batch = response.data
          .map(
            (Map<String, dynamic> row) => (row['name'] as String? ?? '').trim(),
          )
          .where((String name) => name.isNotEmpty)
          .toList(growable: false);
      values.addAll(batch);

      if (batch.length < pageSize) {
        break;
      }
      offset += pageSize;
    }

    final List<String> sorted = values.toList(growable: false);
    sorted.sort(
      (String a, String b) => a.toLowerCase().compareTo(b.toLowerCase()),
    );
    return sorted;
  }

  Future<List<ItemDto>> _fetchPagedItems(
    ItemQuery query,
    List<String> fields, {
    Set<String> blockedSearchFields = const <String>{},
  }) async {
    final Map<String, dynamic> json = await _apiClient.get(
      ApiConstants.itemPath,
      queryParameters: _buildListQueryParams(
        query,
        fields,
        blockedSearchFields: blockedSearchFields,
      ),
    );
    return _parseItemsFromListResponse(json);
  }

  Future<ItemRemotePageResult> _fetchPagedItemsPage(
    ItemQuery query,
    List<String> fields, {
    String? priceList,
    String? warehouse,
    Set<String> blockedSearchFields = const <String>{},
  }) async {
    final List<ItemDto> rawItems = await _fetchPagedItems(
      query,
      fields,
      blockedSearchFields: blockedSearchFields,
    );
    final List<ItemDto> visibleItems = await _buildVisibleItems(
      rawItems,
      query,
      priceList: priceList,
      warehouse: warehouse,
    );
    return ItemRemotePageResult(
      items: visibleItems,
      hasMore: rawItems.length == query.limit,
      nextOffset: query.offset + rawItems.length,
    );
  }

  Future<ItemRemotePageResult> _fetchSearchItemsPage(
    ItemQuery query,
    List<String> fields, {
    required String search,
    String? priceList,
    String? warehouse,
    Set<String> blockedSearchFields = const <String>{},
  }) async {
    final bool strictIdentifier = _shouldRestrictToExactIdentifierResults(
      search,
    );
    if (_shouldTryExactSearch(search)) {
      final List<ItemDto> exactMatches = await _fetchWebsiteExactSearchItems(
        query,
        search,
        fields,
      );
      if (exactMatches.isNotEmpty) {
        final List<ItemDto> visibleItems = await _buildVisibleItems(
          exactMatches,
          query,
          priceList: priceList,
          warehouse: warehouse,
        );
        return _paginateVisibleItems(visibleItems, query);
      }
      if (strictIdentifier) {
        final List<ItemDto> strictMatches = await _fetchStrictIdentifierItems(
          query,
          search,
          fields,
        );
        if (strictMatches.isNotEmpty) {
          final List<ItemDto> visibleItems = await _buildVisibleItems(
            strictMatches,
            query,
            priceList: priceList,
            warehouse: warehouse,
          );
          return _paginateVisibleItems(visibleItems, query);
        }
        return ItemRemotePageResult(
          items: const <ItemDto>[],
          hasMore: false,
          nextOffset: query.offset,
        );
      }
    }

    final Map<String, ItemDto> merged = <String, ItemDto>{};
    final List<ItemDto> websiteMatches = await _fetchSearchLinkMatchedItems(
      query,
      search,
      fields,
    );
    for (final ItemDto item in websiteMatches) {
      merged[item.id] = item;
    }

    List<ItemDto> visibleItems = await _buildVisibleItems(
      merged.values.toList(growable: false),
      query,
      priceList: priceList,
      warehouse: warehouse,
    );
    final int targetVisibleCount = query.offset + query.limit + 1;
    if (visibleItems.length >= targetVisibleCount) {
      return _paginateVisibleItems(visibleItems, query);
    }

    const int pageSize = 100;
    int offset = 0;
    while (true) {
      final Map<String, dynamic> json = await _apiClient.get(
        ApiConstants.itemPath,
        queryParameters: _buildListQueryParams(
          query.copyWith(offset: offset, limit: pageSize),
          fields,
          blockedSearchFields: blockedSearchFields,
        ),
      );
      final List<ItemDto> batch = _parseItemsFromListResponse(json);
      for (final ItemDto item in batch) {
        merged[item.id] = item;
      }
      visibleItems = await _buildVisibleItems(
        merged.values.toList(growable: false),
        query,
        priceList: priceList,
        warehouse: warehouse,
      );
      if (visibleItems.length >= targetVisibleCount || batch.length < pageSize) {
        break;
      }
      offset += batch.length;
    }

    return _paginateVisibleItems(visibleItems, query);
  }

  Future<List<ItemDto>> _buildVisibleItems(
    List<ItemDto> items,
    ItemQuery query, {
    String? priceList,
    String? warehouse,
  }) async {
    if (items.isEmpty) {
      return const <ItemDto>[];
    }
    final _ItemStockLookupResult stockLookup = await _fetchActualQtyMap(
      items,
      warehouse: warehouse,
    );
    final Map<String, _ItemPriceData> priceByCode = await _fetchItemPriceMap(
      items,
      priceList: priceList,
    );
    final List<ItemDto> merged = List<ItemDto>.from(
      _filterWarehouseVisibleItems(
        _mergeItemStockQty(
          _mergeItemPrices(items, priceByCode),
          stockLookup.qtyByCode,
          warehouseScoped: stockLookup.warehouseScoped,
        ),
        warehouseScoped: stockLookup.warehouseScoped,
      ),
    );
    _sortItems(merged, query);
    return merged;
  }

  ItemRemotePageResult _paginateVisibleItems(
    List<ItemDto> items,
    ItemQuery query,
  ) {
    if (items.length <= query.offset) {
      return ItemRemotePageResult(
        items: const <ItemDto>[],
        hasMore: false,
        nextOffset: query.offset,
      );
    }
    final List<ItemDto> pageItems = items
        .skip(query.offset)
        .take(query.limit)
        .toList(growable: false);
    return ItemRemotePageResult(
      items: pageItems,
      hasMore: items.length > query.offset + pageItems.length,
      nextOffset: query.offset + pageItems.length,
    );
  }

  Future<List<ItemDto>> _fetchStrictIdentifierItems(
    ItemQuery query,
    String search,
    List<String> fields,
  ) async {
    final String trimmed = search.trim();
    if (trimmed.isEmpty) {
      return const <ItemDto>[];
    }
    final List<List<dynamic>> orFilters = <List<dynamic>>[
      <dynamic>['Item', 'name', '=', trimmed],
      <dynamic>['Item', 'item_code', '=', trimmed],
      <dynamic>['Item', 'barcode', '=', trimmed],
    ];
    final Map<String, dynamic> params = <String, dynamic>{
      'fields': jsonEncode(fields),
      'limit_start': 0,
      'limit_page_length': query.limit,
      'order_by': query.orderBy,
      'or_filters': jsonEncode(orFilters),
    };
    final List<List<dynamic>> baseFilters = _buildBaseFilters(query);
    if (baseFilters.isNotEmpty) {
      params['filters'] = jsonEncode(baseFilters);
    }
    try {
      final Map<String, dynamic> json = await _apiClient.get(
        ApiConstants.itemPath,
        queryParameters: params,
      );
      return _parseItemsFromListResponse(json);
    } on DioException {
      return const <ItemDto>[];
    }
  }

  Future<List<ItemDto>> _fetchWebsiteExactSearchItems(
    ItemQuery query,
    String search,
    List<String> fields,
  ) async {
    final Map<String, ItemDto> merged = <String, ItemDto>{};
    final List<ItemDto> searchLinkMatches = await _fetchSearchLinkMatchedItems(
      query,
      search,
      fields,
    );
    for (final ItemDto item in searchLinkMatches) {
      merged[item.id] = item;
    }
    return merged.values.toList(growable: false);
  }

  Future<List<ItemDto>> _fetchSearchLinkMatchedItems(
    ItemQuery query,
    String search,
    List<String> fields,
  ) async {
    final Map<String, ItemDto> merged = <String, ItemDto>{};
    final List<String> variants = _buildExactLookupVariants(search);
    for (final _SearchLinkAttempt attempt in _buildSearchLinkAttempts(query)) {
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
              'filters': jsonEncode(attempt.filters),
            },
          );

          final _SearchLinkItemKeys keys = _parseSearchLinkItemKeys(json);
          _traceExactInfo(
            search,
            stage: 'search_link_response',
            details: <String, dynamic>{
              'reference_doctype': attempt.referenceDoctype,
              'query': attempt.query,
              'name_candidates': keys.names.take(5).toList(growable: false),
              'item_code_candidates': keys.itemCodes
                  .take(5)
                  .toList(growable: false),
            },
          );
          if (keys.names.isEmpty && keys.itemCodes.isEmpty) {
            continue;
          }

          if (keys.names.isNotEmpty) {
            for (final ItemDto item in await _fetchItemsByFieldValues(
              fieldName: 'name',
              values: keys.names,
              query: query,
              fields: fields,
            )) {
              merged[item.id] = item;
            }
          }

          if (keys.itemCodes.isNotEmpty) {
            for (final ItemDto item in await _fetchItemsByFieldValues(
              fieldName: 'item_code',
              values: keys.itemCodes,
              query: query,
              fields: fields,
            )) {
              merged[item.id] = item;
            }
          }
          if (merged.isNotEmpty) {
            break;
          }
        } catch (_) {
          continue;
        }
      }
      if (merged.isNotEmpty) {
        break;
      }
    }
    return merged.values.toList(growable: false);
  }

  Future<List<ItemDto>> _fetchItemsByFieldValues({
    required String fieldName,
    required Set<String> values,
    required ItemQuery query,
    required List<String> fields,
  }) async {
    if (values.isEmpty) {
      return const <ItemDto>[];
    }

    final Map<String, ItemDto> items = <String, ItemDto>{};
    const int chunkSize = 100;
    final List<String> valueList = values.toList(growable: false);
    for (int index = 0; index < valueList.length; index += chunkSize) {
      final List<String> chunk = valueList
          .skip(index)
          .take(chunkSize)
          .toList(growable: false);
      final List<List<dynamic>> filters = <List<dynamic>>[
        ..._buildBaseFilters(query),
        <dynamic>['Item', fieldName, 'in', chunk],
      ];
      final Map<String, dynamic> json = await _apiClient.get(
        ApiConstants.itemPath,
        queryParameters: <String, dynamic>{
          'fields': jsonEncode(fields),
          'filters': jsonEncode(filters),
          'limit_page_length': chunk.length,
          'order_by': query.orderBy,
        },
      );
      for (final ItemDto item in _parseItemsFromListResponse(json)) {
        items[item.id] = item;
      }
    }

    return items.values.toList(growable: false);
  }

  List<ItemDto> _parseItemsFromListResponse(Map<String, dynamic> json) {
    final FrappeListResponseDto response = FrappeListResponseDto.fromJson(json);
    return response.data
        .map(_normalizeItemPayload)
        .map(ItemDto.fromJson)
        .toList(growable: false);
  }

  Map<String, dynamic> _buildListQueryParams(
    ItemQuery query,
    List<String> fields, {
    Set<String> blockedSearchFields = const <String>{},
  }) {
    final Map<String, dynamic> params = <String, dynamic>{
      'fields': jsonEncode(fields),
      'limit_start': query.offset,
      'limit_page_length': query.limit,
      'order_by': query.orderBy,
    };

    final List<List<dynamic>> filters = _buildBaseFilters(query);

    if (filters.isNotEmpty) {
      params['filters'] = jsonEncode(filters);
    }

    final String? search = query.search?.trim();
    if (search != null && search.isNotEmpty) {
      final List<List<dynamic>> orFilters = <List<dynamic>>[];
      if (!blockedSearchFields.contains('name')) {
        orFilters.add(<dynamic>['Item', 'name', 'like', '%$search%']);
      }
      if (!blockedSearchFields.contains('item_name')) {
        orFilters.add(<dynamic>['Item', 'item_name', 'like', '%$search%']);
      }
      if (!blockedSearchFields.contains('item_code')) {
        orFilters.add(<dynamic>['Item', 'item_code', 'like', '%$search%']);
      }
      if (!blockedSearchFields.contains('brand')) {
        orFilters.add(<dynamic>['Item', 'brand', 'like', '%$search%']);
      }
      if (!blockedSearchFields.contains('barcode')) {
        orFilters.add(<dynamic>['Item', 'barcode', 'like', '%$search%']);
      }
      if (!blockedSearchFields.contains('description')) {
        orFilters.add(<dynamic>['Item', 'description', 'like', '%$search%']);
      }
      if (orFilters.isNotEmpty) {
        params['or_filters'] = jsonEncode(orFilters);
      }
    }
    return params;
  }

  Map<String, dynamic> _buildSearchLinkFilters(ItemQuery query) {
    return <String, dynamic>{
      if (query.itemGroup != null && query.itemGroup!.trim().isNotEmpty)
        'item_group': query.itemGroup!.trim(),
      if (query.disabled != null) 'disabled': query.disabled! ? 1 : 0,
    };
  }

  List<_SearchLinkAttempt> _buildSearchLinkAttempts(ItemQuery query) {
    final Map<String, dynamic> shared = _buildSearchLinkFilters(query);
    return <_SearchLinkAttempt>[
      _SearchLinkAttempt(
        referenceDoctype: 'Item',
        query: 'erpnext.controllers.queries.item_query',
        filters: shared,
      ),
      _SearchLinkAttempt(
        referenceDoctype: 'Sales Invoice',
        query: 'erpnext.controllers.queries.item_query',
        filters: <String, dynamic>{...shared, 'is_sales_item': 1},
      ),
      _SearchLinkAttempt(
        referenceDoctype: 'Purchase Invoice',
        query: 'erpnext.controllers.queries.item_query',
        filters: <String, dynamic>{...shared, 'is_purchase_item': 1},
      ),
    ];
  }

  List<List<dynamic>> _buildBaseFilters(ItemQuery query) {
    final List<List<dynamic>> filters = <List<dynamic>>[];
    if (query.itemGroup != null && query.itemGroup!.isNotEmpty) {
      filters.add(<dynamic>['Item', 'item_group', '=', query.itemGroup]);
    }

    if (query.disabled != null) {
      filters.add(<dynamic>['Item', 'disabled', '=', query.disabled! ? 1 : 0]);
    }
    return filters;
  }

  bool _shouldTryExactSearch(String search) {
    return _shouldRestrictToExactIdentifierResults(search);
  }

  bool _shouldRestrictToExactIdentifierResults(String search) {
    final String normalized = search.trim();
    if (normalized.length < 4) {
      return false;
    }
    if (normalized.contains(RegExp(r'\s'))) {
      return false;
    }
    return RegExp(r'[0-9]').hasMatch(normalized) ||
        RegExp(r'[-_/]').hasMatch(normalized);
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

  String _normalizeLooseIdentifier(String? value) {
    final String normalized = (value ?? '').trim().toLowerCase();
    if (normalized.isEmpty) {
      return '';
    }
    return normalized.replaceAll(RegExp(r'[\s\-_\/]+'), '');
  }

  void _traceExactInfo(
    String search, {
    required String stage,
    Map<String, dynamic>? details,
  }) {
    if (!_shouldRestrictToExactIdentifierResults(search)) {
      return;
    }
    appTraceInfo(
      _logger,
      AppTraceDomain.report,
      stage: stage,
      scope: 'ITEM-BARCODE',
      details: <String, dynamic>{'search': search, ...?details},
    );
  }

  void _sortItems(List<ItemDto> items, ItemQuery query) {
    items.sort((ItemDto a, ItemDto b) {
      switch (query.sortField) {
        case ItemSortField.itemCode:
          return _compareNullableString(
            a.itemCode,
            b.itemCode,
            ascending: query.sortAscending,
          );
        case ItemSortField.itemName:
          return _compareNullableString(
            a.itemName,
            b.itemName,
            ascending: query.sortAscending,
          );
        case ItemSortField.price:
          return _compareNullableDouble(
            a.standardRate,
            b.standardRate,
            ascending: query.sortAscending,
          );
        case ItemSortField.qty:
          return _compareNullableDouble(
            a.actualQty ?? a.openingStock,
            b.actualQty ?? b.openingStock,
            ascending: query.sortAscending,
          );
        case ItemSortField.modified:
          return _compareNullableDateTime(
            a.modified,
            b.modified,
            ascending: query.sortAscending,
          );
      }
    });
  }

  String? _extractBlockedField(DioException error) {
    final String combined = <String>[
      error.message ?? '',
      _asText(error.response?.data),
    ].join(' ');
    final RegExpMatch? match = RegExp(
      r'Field not permitted in query:\s*([a-zA-Z0-9_]+)',
      caseSensitive: false,
    ).firstMatch(combined);
    return match?.group(1);
  }

  String _asText(dynamic raw) {
    if (raw == null) {
      return '';
    }
    if (raw is String) {
      return raw;
    }
    if (raw is Map<String, dynamic>) {
      return raw.values.map((dynamic value) => value.toString()).join(' ');
    }
    if (raw is Map) {
      return raw.values.map((dynamic value) => value.toString()).join(' ');
    }
    return raw.toString();
  }

  Future<bool> _hasLinkedRecord({
    required String doctype,
    required String fieldName,
    required String value,
  }) async {
    try {
      final Map<String, dynamic> json = await _apiClient.get(
        '/api/method/frappe.client.get_count',
        queryParameters: <String, dynamic>{
          'doctype': doctype,
          'filters': jsonEncode(<String, dynamic>{fieldName: value}),
        },
      );
      final dynamic message = json['message'];
      final int? count = message is num
          ? message.toInt()
          : int.tryParse((message ?? '').toString().trim());
      return (count ?? 0) > 0;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, _ItemPriceData>> _fetchItemPriceMap(
    List<ItemDto> items, {
    String? priceList,
  }) async {
    final Set<String> codes = items
        .map((ItemDto item) {
          final String code = (item.itemCode ?? '').trim();
          return code.isEmpty ? item.id.trim() : code;
        })
        .where((String value) => value.isNotEmpty)
        .toSet();
    if (codes.isEmpty) {
      return const <String, _ItemPriceData>{};
    }

    final List<String> fields = <String>[
      'item_code',
      'price_list_rate',
      'currency',
      'selling',
      'modified',
    ];
    bool includeSellingFilter = true;
    final String normalizedPriceList = (priceList ?? '').trim();

    while (true) {
      try {
        final List<List<dynamic>> filters = <List<dynamic>>[
          <dynamic>[
            'Item Price',
            'item_code',
            'in',
            codes.toList(growable: false),
          ],
        ];
        if (normalizedPriceList.isNotEmpty) {
          filters.add(<dynamic>[
            'Item Price',
            'price_list',
            '=',
            normalizedPriceList,
          ]);
        }
        if (includeSellingFilter) {
          filters.add(<dynamic>['Item Price', 'selling', '=', 1]);
        }

        final Map<String, dynamic> json = await _apiClient.get(
          ApiConstants.itemPricePath,
          queryParameters: <String, dynamic>{
            'fields': jsonEncode(fields),
            'filters': jsonEncode(filters),
            'order_by': 'modified desc',
            'limit_page_length': 500,
          },
        );

        final List<dynamic> raw =
            (json['data'] as List<dynamic>?) ?? <dynamic>[];
        final Map<String, _ItemPriceData> result = <String, _ItemPriceData>{};
        for (final Map<String, dynamic> row
            in raw.whereType<Map<String, dynamic>>()) {
          final String code = (row['item_code'] as String? ?? '').trim();
          if (code.isEmpty || result.containsKey(code)) {
            continue;
          }
          final dynamic rateRaw = row['price_list_rate'];
          final double? rate = rateRaw is num
              ? rateRaw.toDouble()
              : double.tryParse((rateRaw ?? '').toString().trim());
          if (rate == null) {
            continue;
          }
          result[code] = _ItemPriceData(
            rate: rate,
            currency: (row['currency'] as String?)?.trim(),
          );
        }
        return result;
      } on DioException catch (error) {
        final String? blockedField = _extractBlockedField(error);
        if (blockedField == null) {
          return const <String, _ItemPriceData>{};
        }
        if (fields.remove(blockedField)) {
          continue;
        }
        if (blockedField.toLowerCase() == 'selling' && includeSellingFilter) {
          includeSellingFilter = false;
          continue;
        }
        return const <String, _ItemPriceData>{};
      } catch (_) {
        return const <String, _ItemPriceData>{};
      }
    }
  }

  Future<_ItemStockLookupResult> _fetchActualQtyMap(
    List<ItemDto> items, {
    String? warehouse,
  }) async {
    final Set<String> codes = items
        .map((ItemDto item) {
          final String itemCode = (item.itemCode ?? '').trim();
          return itemCode.isEmpty ? item.id.trim() : itemCode;
        })
        .where((String value) => value.isNotEmpty)
        .toSet();
    if (codes.isEmpty) {
      return const _ItemStockLookupResult(qtyByCode: <String, double>{});
    }
    final String normalizedWarehouse = (warehouse ?? '').trim();

    final Map<String, double> qtyByCode = <String, double>{};
    const int chunkSize = 100;
    for (int index = 0; index < codes.length; index += chunkSize) {
      final List<String> chunk = codes
          .skip(index)
          .take(chunkSize)
          .toList(growable: false);
      try {
        final List<List<dynamic>> filters = <List<dynamic>>[
          <dynamic>['Bin', 'item_code', 'in', chunk],
        ];
        if (normalizedWarehouse.isNotEmpty) {
          filters.add(<dynamic>['Bin', 'warehouse', '=', normalizedWarehouse]);
        }
        final Map<String, dynamic> json = await _apiClient.get(
          ApiConstants.stockBalancePath,
          queryParameters: <String, dynamic>{
            'fields': jsonEncode(<String>['item_code', 'actual_qty']),
            'filters': jsonEncode(filters),
            'limit_page_length': 500,
          },
        );
        final List<dynamic> raw =
            (json['data'] as List<dynamic>?) ?? <dynamic>[];
        for (final Map<String, dynamic> row
            in raw.whereType<Map<String, dynamic>>()) {
          final String code = (row['item_code'] as String? ?? '').trim();
          if (code.isEmpty) {
            continue;
          }
          final dynamic qtyRaw = row['actual_qty'];
          final double? qty = qtyRaw is num
              ? qtyRaw.toDouble()
              : double.tryParse((qtyRaw ?? '').toString().trim());
          if (qty == null) {
            continue;
          }
          qtyByCode.update(
            code,
            (double value) => value + qty,
            ifAbsent: () => qty,
          );
        }
      } catch (_) {
        return const _ItemStockLookupResult(qtyByCode: <String, double>{});
      }
    }
    return _ItemStockLookupResult(
      qtyByCode: qtyByCode,
      warehouseScoped: normalizedWarehouse.isNotEmpty,
    );
  }

  List<ItemDto> _mergeItemPrices(
    List<ItemDto> items,
    Map<String, _ItemPriceData> priceByCode,
  ) {
    if (priceByCode.isEmpty) {
      return items;
    }
    return items
        .map((ItemDto item) {
          final String itemCode = (item.itemCode ?? '').trim();
          final String code = itemCode.isEmpty ? item.id.trim() : itemCode;
          final _ItemPriceData? priceData = code.isEmpty
              ? null
              : priceByCode[code];
          if (priceData == null) {
            return item;
          }
          return ItemDto(
            id: item.id,
            itemCode: item.itemCode,
            itemName: item.itemName,
            itemGroup: item.itemGroup,
            brand: item.brand,
            stockUom: item.stockUom,
            barcode: item.barcode,
            image: item.image,
            description: item.description,
            openingStock: item.openingStock,
            actualQty: item.actualQty,
            disabled: item.disabled,
            hasVariants: item.hasVariants,
            maintainStock: item.maintainStock,
            hasBatchNo: item.hasBatchNo,
            createNewBatch: item.createNewBatch,
            hasSerialNo: item.hasSerialNo,
            hasExpiryDate: item.hasExpiryDate,
            shelfLifeInDays: item.shelfLifeInDays,
            uoms: item.uoms,
            valuationRate: item.valuationRate,
            standardRate: priceData.rate,
            currency: priceData.currency,
            modified: item.modified,
          );
        })
        .toList(growable: false);
  }

  List<ItemDto> _mergeItemStockQty(
    List<ItemDto> items,
    Map<String, double> actualQtyByCode, {
    required bool warehouseScoped,
  }) {
    if (actualQtyByCode.isEmpty && !warehouseScoped) {
      return items;
    }
    return items
        .map((ItemDto item) {
          final String itemCode = (item.itemCode ?? '').trim();
          final String code = itemCode.isEmpty ? item.id.trim() : itemCode;
          final bool maintainStock = _toBool(item.maintainStock);
          final double? actualQty = code.isEmpty
              ? (warehouseScoped && maintainStock ? 0 : null)
              : actualQtyByCode.containsKey(code)
              ? actualQtyByCode[code]
              : (warehouseScoped && maintainStock ? 0 : null);
          if (actualQty == null) {
            return item;
          }
          return ItemDto(
            id: item.id,
            itemCode: item.itemCode,
            itemName: item.itemName,
            itemGroup: item.itemGroup,
            brand: item.brand,
            stockUom: item.stockUom,
            barcode: item.barcode,
            image: item.image,
            description: item.description,
            openingStock: item.openingStock,
            actualQty: actualQty,
            disabled: item.disabled,
            hasVariants: item.hasVariants,
            maintainStock: item.maintainStock,
            hasBatchNo: item.hasBatchNo,
            createNewBatch: item.createNewBatch,
            hasSerialNo: item.hasSerialNo,
            hasExpiryDate: item.hasExpiryDate,
            shelfLifeInDays: item.shelfLifeInDays,
            uoms: item.uoms,
            valuationRate: item.valuationRate,
            standardRate: item.standardRate,
            currency: item.currency,
            modified: item.modified,
          );
        })
        .toList(growable: false);
  }

  List<ItemDto> _filterWarehouseVisibleItems(
    List<ItemDto> items, {
    required bool warehouseScoped,
  }) {
    if (!warehouseScoped) {
      return items;
    }
    return items
        .where((ItemDto item) {
          if (!_toBool(item.maintainStock)) {
            return true;
          }
          final double qty = item.actualQty?.toDouble() ?? 0;
          return qty > 0;
        })
        .toList(growable: false);
  }

  int _compareNullableDouble(num? a, num? b, {required bool ascending}) {
    final double left = a?.toDouble() ?? double.negativeInfinity;
    final double right = b?.toDouble() ?? double.negativeInfinity;
    final int base = left.compareTo(right);
    return ascending ? base : -base;
  }

  int _compareNullableString(String? a, String? b, {required bool ascending}) {
    final int base = (a ?? '').trim().toLowerCase().compareTo(
      (b ?? '').trim().toLowerCase(),
    );
    return ascending ? base : -base;
  }

  int _compareNullableDateTime(
    DateTime? a,
    DateTime? b, {
    required bool ascending,
  }) {
    final int base = (a ?? DateTime.fromMillisecondsSinceEpoch(0)).compareTo(
      b ?? DateTime.fromMillisecondsSinceEpoch(0),
    );
    return ascending ? base : -base;
  }

  Map<String, dynamic> _normalizeItemPayload(Map<String, dynamic> data) {
    final Map<String, dynamic> normalized = Map<String, dynamic>.from(data);
    final String directBarcode = (normalized['barcode'] as String? ?? '')
        .trim();
    if (directBarcode.isNotEmpty) {
      return normalized;
    }

    final String resolvedBarcode = _extractBarcodeFromChildRows(
      normalized['barcodes'],
    );
    if (resolvedBarcode.isNotEmpty) {
      normalized['barcode'] = resolvedBarcode;
    }

    return normalized;
  }

  String _extractBarcodeFromChildRows(dynamic rows) {
    if (rows == null) {
      return '';
    }

    if (rows is String) {
      final String trimmed = rows.trim();
      if (trimmed.isEmpty) {
        return '';
      }
      try {
        final dynamic decoded = jsonDecode(trimmed);
        return _extractBarcodeFromChildRows(decoded);
      } catch (_) {
        return trimmed;
      }
    }

    if (rows is List) {
      for (final dynamic row in rows) {
        final String value = _extractBarcodeFromChildRows(row);
        if (value.isNotEmpty) {
          return value;
        }
      }
      return '';
    }

    if (rows is Map<String, dynamic>) {
      final String value = (rows['barcode'] as String? ?? '').trim();
      if (value.isNotEmpty) {
        return value;
      }
      return _extractBarcodeFromChildRows(rows['barcodes']);
    }

    if (rows is Map) {
      final String value = (rows['barcode'] as String? ?? '').trim();
      if (value.isNotEmpty) {
        return value;
      }
      return _extractBarcodeFromChildRows(rows['barcodes']);
    }

    return '';
  }

  bool _toBool(dynamic value) {
    if (value is bool) {
      return value;
    }
    if (value is num) {
      return value != 0;
    }
    if (value is String) {
      return value == '1' || value.toLowerCase() == 'true';
    }
    return false;
  }
}

class _SearchLinkItemKeys {
  const _SearchLinkItemKeys({required this.names, required this.itemCodes});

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

extension on ItemRemoteDataSource {
  _SearchLinkItemKeys _parseSearchLinkItemKeys(Map<String, dynamic> json) {
    final dynamic root =
        json['message'] ?? json['results'] ?? json['data'] ?? <dynamic>[];
    final List<dynamic> raw = root is List ? root : <dynamic>[];
    final Set<String> names = <String>{};
    final Set<String> itemCodes = <String>{};

    for (final dynamic row in raw) {
      if (row is Map<String, dynamic>) {
        final String primary = _cleanSearchLinkText(
          row['value'] as String? ?? row['name'] as String?,
        );
        final String itemCode = _cleanSearchLinkText(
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
        final String primary = _cleanSearchLinkText('${row.first}');
        if (primary.isNotEmpty) {
          names.add(primary);
          itemCodes.add(primary);
        }
        for (final dynamic cell in row.skip(1)) {
          final String candidate = _cleanSearchLinkText('$cell');
          if (_looksLikeSearchLinkIdentifier(candidate)) {
            itemCodes.add(candidate);
          }
        }
      }
    }

    return _SearchLinkItemKeys(names: names, itemCodes: itemCodes);
  }

  String _cleanSearchLinkText(String? value) {
    return (value ?? '')
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll('&nbsp;', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  bool _looksLikeSearchLinkIdentifier(String value) {
    if (value.isEmpty || value.contains(',')) {
      return false;
    }
    return RegExp(r'[0-9]').hasMatch(value) || RegExp(r'[-_/]').hasMatch(value);
  }
}

class _ItemPriceData {
  const _ItemPriceData({required this.rate, this.currency});

  final double rate;
  final String? currency;
}

class _ItemStockLookupResult {
  const _ItemStockLookupResult({
    required this.qtyByCode,
    this.warehouseScoped = false,
  });

  final Map<String, double> qtyByCode;
  final bool warehouseScoped;
}
