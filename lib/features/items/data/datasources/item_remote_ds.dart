import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/frappe_api_client.dart';
import '../../domain/entities/create_item_input.dart';
import '../../domain/entities/update_item_input.dart';
import '../../domain/value_objects/item_query.dart';
import '../dtos/frappe_list_response_dto.dart';
import '../dtos/item_dto.dart';
import '../mappers/item_mapper.dart';

class ItemRemoteDataSource {
  const ItemRemoteDataSource({
    required FrappeApiClient apiClient,
    required ItemMapper mapper,
  }) : _apiClient = apiClient,
       _mapper = mapper;

  final FrappeApiClient _apiClient;
  final ItemMapper _mapper;

  Future<List<ItemDto>> fetchItems(ItemQuery query) async {
    final List<String> fields = List<String>.from(ApiConstants.itemFields);
    while (true) {
      try {
        final String search = (query.search ?? '').trim();
        final List<ItemDto> items = search.isEmpty
            ? await _fetchPagedItems(query, fields)
            : await _fetchSearchItems(query, fields);
        final Map<String, _ItemPriceData> priceByCode =
            await _fetchItemPriceMap(items);
        final List<ItemDto> merged = _mergeItemPrices(items, priceByCode);
        _sortItems(merged, query);
        return merged;
      } on DioException catch (error) {
        final String? blockedField = _extractBlockedField(error);
        if (blockedField == null || !fields.remove(blockedField)) {
          rethrow;
        }
      }
    }
  }

  Future<ItemDto> fetchItemDetail(String id) async {
    final List<String> fields = List<String>.from(ApiConstants.itemFields);
    while (true) {
      try {
        final Map<String, dynamic> json = await _apiClient.get(
          '${ApiConstants.itemPath}/$id',
          queryParameters: <String, dynamic>{'fields': jsonEncode(fields)},
        );

        final Map<String, dynamic> data =
            (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
        final ItemDto dto = ItemDto.fromJson(_normalizeItemPayload(data));
        final Map<String, _ItemPriceData> priceByCode =
            await _fetchItemPriceMap(<ItemDto>[dto]);
        return _mergeItemPrices(<ItemDto>[dto], priceByCode).first;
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
    List<String> fields,
  ) async {
    final Map<String, dynamic> json = await _apiClient.get(
      ApiConstants.itemPath,
      queryParameters: _buildListQueryParams(query, fields),
    );
    return _parseItemsFromListResponse(json);
  }

  Future<List<ItemDto>> _fetchSearchItems(
    ItemQuery query,
    List<String> fields,
  ) async {
    const int pageSize = 100;
    final String search = (query.search ?? '').trim();
    final Map<String, ItemDto> merged = <String, ItemDto>{};

    int offset = 0;
    while (true) {
      final Map<String, dynamic> json = await _apiClient.get(
        ApiConstants.itemPath,
        queryParameters: _buildListQueryParams(
          query.copyWith(offset: offset, limit: pageSize),
          fields,
        ),
      );
      final List<ItemDto> batch = _parseItemsFromListResponse(json);
      for (final ItemDto item in batch) {
        merged[item.id] = item;
      }
      if (batch.length < pageSize) {
        break;
      }
      offset += batch.length;
    }

    final Set<String> barcodeMatchedIds = await _fetchBarcodeMatchedItemIds(
      search,
    );
    barcodeMatchedIds.removeWhere(merged.containsKey);
    if (barcodeMatchedIds.isNotEmpty) {
      final List<ItemDto> barcodeItems = await _fetchItemsByIds(
        barcodeMatchedIds.toList(growable: false),
        fields,
      );
      for (final ItemDto item in barcodeItems) {
        merged[item.id] = item;
      }
    }

    final List<ItemDto> results = merged.values.toList(growable: false);
    if (results.length <= query.offset) {
      return const <ItemDto>[];
    }
    return results.skip(query.offset).take(query.limit).toList(growable: false);
  }

  Future<Set<String>> _fetchBarcodeMatchedItemIds(String search) async {
    const String itemBarcodePath = '/api/resource/Item Barcode';
    const int pageSize = 100;
    int offset = 0;
    final Set<String> ids = <String>{};

    while (true) {
      try {
        final Map<String, dynamic> json = await _apiClient.get(
          itemBarcodePath,
          queryParameters: <String, dynamic>{
            'fields': jsonEncode(<String>['parent']),
            'filters': jsonEncode(<List<dynamic>>[
              <dynamic>['Item Barcode', 'barcode', 'like', '%$search%'],
              <dynamic>['Item Barcode', 'parenttype', '=', 'Item'],
            ]),
            'limit_start': offset,
            'limit_page_length': pageSize,
          },
        );
        final FrappeListResponseDto response = FrappeListResponseDto.fromJson(
          json,
        );
        final List<String> batch = response.data
            .map(
              (Map<String, dynamic> row) =>
                  (row['parent'] as String? ?? '').trim(),
            )
            .where((String value) => value.isNotEmpty)
            .toList(growable: false);
        ids.addAll(batch);
        if (batch.length < pageSize) {
          break;
        }
        offset += batch.length;
      } catch (_) {
        break;
      }
    }

    return ids;
  }

  Future<List<ItemDto>> _fetchItemsByIds(
    List<String> ids,
    List<String> fields,
  ) async {
    if (ids.isEmpty) {
      return const <ItemDto>[];
    }

    final List<ItemDto> items = <ItemDto>[];
    const int chunkSize = 100;
    for (int index = 0; index < ids.length; index += chunkSize) {
      final List<String> chunk = ids
          .skip(index)
          .take(chunkSize)
          .toList(growable: false);
      final Map<String, dynamic> json = await _apiClient.get(
        ApiConstants.itemPath,
        queryParameters: <String, dynamic>{
          'fields': jsonEncode(fields),
          'filters': jsonEncode(<List<dynamic>>[
            <dynamic>['Item', 'name', 'in', chunk],
          ]),
          'limit_page_length': chunk.length,
        },
      );
      items.addAll(_parseItemsFromListResponse(json));
    }

    return items;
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
    List<String> fields,
  ) {
    final Map<String, dynamic> params = <String, dynamic>{
      'fields': jsonEncode(fields),
      'limit_start': query.offset,
      'limit_page_length': query.limit,
      'order_by': query.orderBy,
    };

    final List<List<dynamic>> filters = <List<dynamic>>[];
    if (query.itemGroup != null && query.itemGroup!.isNotEmpty) {
      filters.add(<dynamic>['Item', 'item_group', '=', query.itemGroup]);
    }

    if (query.disabled != null) {
      filters.add(<dynamic>['Item', 'disabled', '=', query.disabled! ? 1 : 0]);
    }

    if (filters.isNotEmpty) {
      params['filters'] = jsonEncode(filters);
    }

    final String? search = query.search?.trim();
    if (search != null && search.isNotEmpty) {
      params['or_filters'] = jsonEncode(<List<dynamic>>[
        <dynamic>['Item', 'item_name', 'like', '%$search%'],
        <dynamic>['Item', 'item_code', 'like', '%$search%'],
        <dynamic>['Item', 'barcode', 'like', '%$search%'],
      ]);
    }
    return params;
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
            a.openingStock,
            b.openingStock,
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
    List<ItemDto> items,
  ) async {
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
            stockUom: item.stockUom,
            barcode: item.barcode,
            image: item.image,
            description: item.description,
            openingStock: item.openingStock,
            disabled: item.disabled,
            hasVariants: item.hasVariants,
            maintainStock: item.maintainStock,
            valuationRate: item.valuationRate,
            standardRate: priceData.rate,
            currency: priceData.currency,
            modified: item.modified,
          );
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

    final dynamic rows = normalized['barcodes'];
    if (rows is List) {
      for (final dynamic row in rows) {
        if (row is Map<String, dynamic>) {
          final String value = (row['barcode'] as String? ?? '').trim();
          if (value.isNotEmpty) {
            normalized['barcode'] = value;
            break;
          }
        } else if (row is Map) {
          final String value = (row['barcode'] as String? ?? '').trim();
          if (value.isNotEmpty) {
            normalized['barcode'] = value;
            break;
          }
        }
      }
    }

    return normalized;
  }
}

class _ItemPriceData {
  const _ItemPriceData({required this.rate, this.currency});

  final double rate;
  final String? currency;
}
