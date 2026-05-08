import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/network/frappe_api_client.dart';
import '../../../../core/utils/paginated.dart';
import '../../../items/domain/entities/item_entity.dart';
import '../../../items/domain/usecases/get_item_detail_usecase.dart';
import '../../../items/domain/usecases/get_item_groups_usecase.dart';
import '../../../items/domain/usecases/get_items_usecase.dart';
import '../../../items/domain/value_objects/item_query.dart';
import '../../../items/presentation/controllers/items_controller.dart';
import '../../domain/entities/pop_models.dart';

final popCatalogControllerProvider =
    StateNotifierProvider<PopCatalogController, PopCatalogState>((Ref ref) {
      return PopCatalogController(
        apiClient: ref.read(frappeApiClientProvider),
        getItemsUseCase: ref.read(getItemsUseCaseProvider),
        getItemDetailUseCase: ref.read(getItemDetailUseCaseProvider),
        getItemGroupsUseCase: ref.read(getItemGroupsUseCaseProvider),
      );
    });

enum PopCatalogStatus { initial, loading, success, empty, error }

class PopCatalogState {
  const PopCatalogState({
    required this.status,
    required this.items,
    required this.query,
    required this.itemGroups,
    required this.itemGroup,
    required this.isRefreshing,
    required this.hasMore,
    required this.nextOffset,
    required this.isLoadingMore,
    this.errorMessage,
  });

  const PopCatalogState.initial()
    : this(
        status: PopCatalogStatus.initial,
        items: const <PopCatalogItem>[],
        query: '',
        itemGroups: const <String>[],
        itemGroup: null,
        isRefreshing: false,
        hasMore: true,
        nextOffset: 0,
        isLoadingMore: false,
      );

  final PopCatalogStatus status;
  final List<PopCatalogItem> items;
  final String query;
  final List<String> itemGroups;
  final String? itemGroup;
  final bool isRefreshing;
  final bool hasMore;
  final int nextOffset;
  final bool isLoadingMore;
  final String? errorMessage;

  PopCatalogState copyWith({
    PopCatalogStatus? status,
    List<PopCatalogItem>? items,
    String? query,
    List<String>? itemGroups,
    String? itemGroup,
    bool clearItemGroup = false,
    bool? isRefreshing,
    bool? hasMore,
    int? nextOffset,
    bool? isLoadingMore,
    String? errorMessage,
    bool clearError = false,
  }) {
    return PopCatalogState(
      status: status ?? this.status,
      items: items ?? this.items,
      query: query ?? this.query,
      itemGroups: itemGroups ?? this.itemGroups,
      itemGroup: clearItemGroup ? null : (itemGroup ?? this.itemGroup),
      isRefreshing: isRefreshing ?? this.isRefreshing,
      hasMore: hasMore ?? this.hasMore,
      nextOffset: nextOffset ?? this.nextOffset,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class PopCatalogController extends StateNotifier<PopCatalogState> {
  PopCatalogController({
    required FrappeApiClient apiClient,
    required GetItemsUseCase getItemsUseCase,
    required GetItemDetailUseCase getItemDetailUseCase,
    required GetItemGroupsUseCase getItemGroupsUseCase,
  }) : _apiClient = apiClient,
       _getItemsUseCase = getItemsUseCase,
       _getItemDetailUseCase = getItemDetailUseCase,
       _getItemGroupsUseCase = getItemGroupsUseCase,
       super(const PopCatalogState.initial());

  static const String _searchLinkPath =
      '/api/method/frappe.desk.search.search_link';

  final FrappeApiClient _apiClient;
  final GetItemsUseCase _getItemsUseCase;
  final GetItemDetailUseCase _getItemDetailUseCase;
  final GetItemGroupsUseCase _getItemGroupsUseCase;
  static const int _pageSize = 20;
  Timer? _searchDebounce;
  List<PopCatalogItem> _lastBrowseItems = const <PopCatalogItem>[];
  PopCatalogStatus _lastBrowseStatus = PopCatalogStatus.initial;
  bool _lastBrowseHasMore = true;
  int _lastBrowseNextOffset = 0;
  String? _lastBrowseItemGroup;

  Future<void> loadInitial() async {
    final String query = state.query.trim();
    final bool hasWarmItems = state.items.isNotEmpty;
    state = state.copyWith(
      status: hasWarmItems ? PopCatalogStatus.success : PopCatalogStatus.loading,
      isRefreshing: hasWarmItems,
      isLoadingMore: false,
      hasMore: true,
      nextOffset: 0,
      clearError: true,
    );

    try {
      await _loadItemGroups();

      final PopCatalogItem? exactSearchItem = await _loadExactSearchItem();
      if (exactSearchItem != null) {
        state = state.copyWith(
          status: PopCatalogStatus.success,
          items: <PopCatalogItem>[exactSearchItem],
          isRefreshing: false,
          hasMore: false,
          nextOffset: 1,
          isLoadingMore: false,
          clearError: true,
        );
        return;
      }

      final Paginated<ItemEntity> page = await _fetchItemPage(
        search: query,
        offset: 0,
        limit: _pageSize,
      );
      final List<PopCatalogItem> items = page.items
          .map(_mapItem)
          .toList(growable: false);
      _rememberBrowseSnapshot(
        items: items,
        status: items.isEmpty ? PopCatalogStatus.empty : PopCatalogStatus.success,
        hasMore: page.hasMore,
        nextOffset: page.nextOffset,
      );
      state = state.copyWith(
        status: items.isEmpty ? PopCatalogStatus.empty : PopCatalogStatus.success,
        items: items,
        isRefreshing: false,
        hasMore: page.hasMore,
        nextOffset: page.nextOffset,
        isLoadingMore: false,
        clearError: true,
      );
    } catch (error) {
      state = state.copyWith(
        status: state.items.isEmpty ? PopCatalogStatus.error : PopCatalogStatus.success,
        isRefreshing: false,
        hasMore: false,
        isLoadingMore: false,
        errorMessage: error.toString(),
      );
    }
  }

  Future<void> loadNextPage() async {
    if (state.status == PopCatalogStatus.loading ||
        state.isLoadingMore ||
        !state.hasMore) {
      return;
    }

    state = state.copyWith(isLoadingMore: true, clearError: true);
    try {
      final Paginated<ItemEntity> page = await _fetchItemPage(
        search: state.query.trim(),
        offset: state.nextOffset,
        limit: _pageSize,
      );
      final List<PopCatalogItem> merged = <PopCatalogItem>[
        ...state.items,
        ...page.items.map(_mapItem),
      ];
      _rememberBrowseSnapshot(
        items: List<PopCatalogItem>.unmodifiable(merged),
        status: merged.isEmpty ? PopCatalogStatus.empty : PopCatalogStatus.success,
        hasMore: page.hasMore,
        nextOffset: page.nextOffset,
      );
      state = state.copyWith(
        status: merged.isEmpty ? PopCatalogStatus.empty : PopCatalogStatus.success,
        items: List<PopCatalogItem>.unmodifiable(merged),
        hasMore: page.hasMore,
        nextOffset: page.nextOffset,
        isLoadingMore: false,
        clearError: true,
      );
    } catch (error) {
      state = state.copyWith(
        status: state.items.isEmpty ? PopCatalogStatus.error : PopCatalogStatus.success,
        hasMore: false,
        isLoadingMore: false,
        errorMessage: error.toString(),
      );
    }
  }

  Future<void> refresh() => loadInitial();

  void onSearchChanged(String value) {
    _searchDebounce?.cancel();
    final String normalized = value.trim();
    if (normalized.isEmpty) {
      clearSearch();
      return;
    }
    state = state.copyWith(
      query: normalized,
      hasMore: true,
      nextOffset: 0,
      isLoadingMore: false,
      clearError: true,
    );
    _searchDebounce = Timer(const Duration(milliseconds: 200), () {
      unawaited(loadInitial());
    });
  }

  void clearSearch() {
    _searchDebounce?.cancel();
    final bool canRestoreBrowseSnapshot =
        _lastBrowseItemGroup == state.itemGroup &&
        (_lastBrowseItems.isNotEmpty ||
            _lastBrowseStatus == PopCatalogStatus.empty);
    state = state.copyWith(
      query: '',
      items: canRestoreBrowseSnapshot ? _lastBrowseItems : const <PopCatalogItem>[],
      status: canRestoreBrowseSnapshot
          ? _lastBrowseStatus
          : PopCatalogStatus.loading,
      hasMore: canRestoreBrowseSnapshot ? _lastBrowseHasMore : true,
      nextOffset: canRestoreBrowseSnapshot ? _lastBrowseNextOffset : 0,
      isRefreshing: canRestoreBrowseSnapshot,
      isLoadingMore: false,
      clearError: true,
    );
    unawaited(loadInitial());
  }

  void onItemGroupChanged(String? value) {
    final String normalized = (value ?? '').trim();
    state = state.copyWith(
      itemGroup: normalized.isEmpty ? null : normalized,
      clearItemGroup: normalized.isEmpty,
      hasMore: true,
      nextOffset: 0,
      isLoadingMore: false,
      clearError: true,
    );
    unawaited(loadInitial());
  }

  Future<PopCatalogItem?> findByBarcodeOrCode(String value) async {
    final String normalized = value.trim();
    if (normalized.isEmpty) {
      return null;
    }
    return _resolveExactItem(normalized);
  }

  Future<PopCatalogItem> prepareItemForAdd(PopCatalogItem item) async {
    final result = await _getItemDetailUseCase.execute(item.id);
    return result.fold((_) => item, (ItemEntity entity) {
      if (entity.disabled) {
        return item;
      }
      return _mapItem(entity).copyWith(
        label: item.label.trim().isEmpty ? null : item.label,
        itemCode: item.itemCode.trim().isEmpty ? null : item.itemCode,
        stockUom: item.stockUom.trim().isEmpty ? null : item.stockUom,
        barcode: item.barcode ?? entity.barcode,
        itemGroup: item.itemGroup.trim().isEmpty ? entity.itemGroup : item.itemGroup,
        image: item.image ?? entity.image,
        currency: item.currency ?? entity.currency,
        suggestedRate:
            item.suggestedRate ?? entity.valuationRate ?? entity.standardRate,
      );
    });
  }

  Future<PopCatalogItem?> _loadExactSearchItem() async {
    final String search = state.query.trim();
    if (!_shouldTryExactIdentifierSearch(search)) {
      return null;
    }
    return _resolveExactItem(search);
  }

  Future<PopCatalogItem?> _resolveExactItem(String normalized) async {
    final PopCatalogItem? localMatch = _findLocalExactMatch(normalized);
    if (localMatch != null) {
      return localMatch;
    }

    final String lowered = normalized.toLowerCase();
    final String loose = _normalizeLooseIdentifier(normalized);
    final String? itemId = await _findItemIdViaSearchLink(
      normalized,
      lowered,
      loose,
    );
    if (itemId == null || itemId.trim().isEmpty) {
      return null;
    }

    final result = await _getItemDetailUseCase.execute(itemId);
    return result.fold((_) => null, (ItemEntity entity) {
      if (!_matchesCurrentFilters(entity) ||
          !_matchesEntityExact(entity, lowered, loose)) {
        return null;
      }
      return _mapItem(entity);
    });
  }

  PopCatalogItem? _findLocalExactMatch(String value) {
    final String lowered = value.trim().toLowerCase();
    final String loose = _normalizeLooseIdentifier(value);
    for (final PopCatalogItem item in state.items) {
      if (_matchesExact(item, lowered, loose)) {
        return item;
      }
    }
    return null;
  }

  bool _matchesExact(PopCatalogItem item, String lowered, String loose) {
    final List<String> exactCandidates = <String>[
      item.id,
      item.itemCode,
      item.barcode ?? '',
    ];
    for (final String candidate in exactCandidates) {
      final String normalizedCandidate = candidate.trim().toLowerCase();
      if (normalizedCandidate == lowered) {
        return true;
      }
      if (loose.isNotEmpty) {
        final String looseCandidate = _normalizeLooseIdentifier(candidate);
        if (looseCandidate.isNotEmpty && looseCandidate == loose) {
          return true;
        }
      }
    }
    return false;
  }

  bool _matchesEntityExact(ItemEntity item, String lowered, String loose) {
    final List<String> exactCandidates = <String>[
      item.id,
      item.itemCode ?? '',
      item.barcode ?? '',
    ];
    for (final String candidate in exactCandidates) {
      final String normalizedCandidate = candidate.trim().toLowerCase();
      if (normalizedCandidate == lowered) {
        return true;
      }
      if (loose.isNotEmpty) {
        final String looseCandidate = _normalizeLooseIdentifier(candidate);
        if (looseCandidate.isNotEmpty && looseCandidate == loose) {
          return true;
        }
      }
    }
    return false;
  }

  bool _matchesCurrentFilters(ItemEntity item) {
    final String selectedGroup = (state.itemGroup ?? '').trim().toLowerCase();
    if (selectedGroup.isNotEmpty &&
        item.itemGroup.trim().toLowerCase() != selectedGroup) {
      return false;
    }
    return !item.disabled;
  }

  Future<String?> _findItemIdViaSearchLink(
    String normalized,
    String lowered,
    String loose,
  ) async {
    final List<String> variants = _buildExactLookupVariants(normalized);
    for (final _SearchLinkAttempt attempt in _buildSearchLinkAttempts()) {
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
            },
          );
          final _SearchLinkItemKeys keys = _parseSearchLinkItemKeys(json);
          final String? itemId = await _resolveSearchLinkItemId(
            keys,
            lowered,
            loose,
          );
          if (itemId != null) {
            return itemId;
          }
        } catch (_) {
          continue;
        }
      }
    }
    return null;
  }

  Future<String?> _resolveSearchLinkItemId(
    _SearchLinkItemKeys keys,
    String lowered,
    String loose,
  ) async {
    if (keys.names.isNotEmpty) {
      final String? itemId = await _fetchSingleResolvedItemIdByField(
        fieldName: 'name',
        values: keys.names,
        lowered: lowered,
        loose: loose,
      );
      if (itemId != null) {
        return itemId;
      }
    }
    if (keys.itemCodes.isNotEmpty) {
      final String? itemId = await _fetchSingleResolvedItemIdByField(
        fieldName: 'item_code',
        values: keys.itemCodes,
        lowered: lowered,
        loose: loose,
      );
      if (itemId != null) {
        return itemId;
      }
    }
    return null;
  }

  Future<String?> _fetchSingleResolvedItemIdByField({
    required String fieldName,
    required Set<String> values,
    required String lowered,
    required String loose,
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
              <dynamic>['Item', 'disabled', '=', 0],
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
          loose,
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

  String? _pickExactItemIdFromRows(
    List<Map<String, dynamic>> rows,
    String lowered,
    String loose,
  ) {
    for (final Map<String, dynamic> row in rows) {
      final String name = (row['name'] as String? ?? '').trim();
      final String itemCode = (row['item_code'] as String? ?? '').trim();
      final String barcode = (row['barcode'] as String? ?? '').trim();
      final String looseItemCode = _normalizeLooseIdentifier(itemCode);
      final String looseBarcode = _normalizeLooseIdentifier(barcode);
      if (name.toLowerCase() == lowered ||
          itemCode.toLowerCase() == lowered ||
          barcode.toLowerCase() == lowered ||
          (loose.isNotEmpty &&
              looseItemCode.isNotEmpty &&
              looseItemCode == loose) ||
          (loose.isNotEmpty &&
              looseBarcode.isNotEmpty &&
              looseBarcode == loose)) {
        if (name.isNotEmpty) {
          return name;
        }
        if (itemCode.isNotEmpty) {
          return itemCode;
        }
      }
    }
    return null;
  }

  String _normalizeLooseIdentifier(String? value) {
    final String normalized = (value ?? '').trim().toLowerCase();
    if (normalized.isEmpty) {
      return '';
    }
    return normalized.replaceAll(RegExp(r'[\s\-_\/]+'), '');
  }

  bool _shouldTryExactIdentifierSearch(String search) {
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

  List<_SearchLinkAttempt> _buildSearchLinkAttempts() {
    return const <_SearchLinkAttempt>[
      _SearchLinkAttempt(
        referenceDoctype: 'Item',
        query: 'erpnext.controllers.queries.item_query',
      ),
      _SearchLinkAttempt(
        referenceDoctype: 'Sales Invoice',
        query: 'erpnext.controllers.queries.item_query',
      ),
      _SearchLinkAttempt(
        referenceDoctype: 'Purchase Invoice',
        query: 'erpnext.controllers.queries.item_query',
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

  Future<Paginated<ItemEntity>> _fetchItemPage({
    required String search,
    required int offset,
    required int limit,
  }) async {
    final result = await _getItemsUseCase.execute(
      ItemQuery(
        search: search.trim().isEmpty ? null : search.trim(),
        itemGroup: (state.itemGroup ?? '').trim().isEmpty
            ? null
            : state.itemGroup,
        disabled: false,
        offset: offset,
        limit: limit,
      ),
    );
    return result.fold(
      (Failure failure) => throw failure,
      (Paginated<ItemEntity> page) => page,
    );
  }

  Future<void> _loadItemGroups() async {
    final result = await _getItemGroupsUseCase.execute();
    result.fold((_) {}, (List<String> groups) {
      state = state.copyWith(itemGroups: groups);
    });
  }

  void _rememberBrowseSnapshot({
    required List<PopCatalogItem> items,
    required PopCatalogStatus status,
    required bool hasMore,
    required int nextOffset,
  }) {
    if (state.query.trim().isNotEmpty) {
      return;
    }
    _lastBrowseItems = List<PopCatalogItem>.unmodifiable(items);
    _lastBrowseStatus = status;
    _lastBrowseHasMore = hasMore;
    _lastBrowseNextOffset = nextOffset;
    _lastBrowseItemGroup = state.itemGroup;
  }

  PopCatalogItem _mapItem(ItemEntity item) {
    return PopCatalogItem(
      id: item.id,
      label: item.itemName.trim().isEmpty ? item.id : item.itemName,
      itemCode: (item.itemCode ?? '').trim().isEmpty ? item.id : item.itemCode!,
      stockUom: item.stockUom,
      barcode: item.barcode,
      itemGroup: item.itemGroup,
      image: item.image,
      currency: item.currency,
      suggestedRate: item.valuationRate ?? item.standardRate,
      hasBatchNo: item.hasBatchNo,
      createNewBatch: item.createNewBatch,
      hasSerialNo: item.hasSerialNo,
      hasExpiryDate: item.hasExpiryDate,
    );
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }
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
    this.query,
  });

  final String referenceDoctype;
  final String? query;
}
