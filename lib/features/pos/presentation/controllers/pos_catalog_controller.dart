import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/network/frappe_api_client.dart';
import '../../../items/data/datasources/item_remote_ds.dart';
import '../../../items/domain/entities/item_entity.dart';
import '../../../items/domain/usecases/get_item_groups_usecase.dart';
import '../../../items/domain/value_objects/item_query.dart';
import '../../../items/presentation/controllers/items_controller.dart';
import '../../../items/presentation/state/items_state.dart';
import '../../data/datasources/pos_catalog_remote_ds.dart';
import '../../data/datasources/pos_local_ds.dart';
import '../../data/repositories/pos_catalog_repository_impl.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../pos_profiles/presentation/controllers/pos_profiles_controller.dart';

final posCatalogRepositoryProvider = Provider<PosCatalogRepositoryImpl>((Ref ref) {
  return PosCatalogRepositoryImpl(
    remoteDataSource: PosCatalogRemoteDataSource(
      itemRemoteDataSource: ItemRemoteDataSource(
        apiClient: ref.watch(frappeApiClientProvider),
        mapper: ref.watch(itemMapperProvider),
      ),
    ),
    localDataSource: ref.watch(posLocalDataSourceProvider),
    mapper: ref.watch(itemMapperProvider),
  );
});

final posCatalogControllerProvider =
    StateNotifierProvider<PosCatalogController, ItemsState>((Ref ref) {
      final String username =
          ref.watch(authControllerProvider).session?.username ?? '';
      return PosCatalogController(
        apiClient: ref.watch(frappeApiClientProvider),
        repository: ref.watch(posCatalogRepositoryProvider),
        getItemGroupsUseCase: ref.watch(getItemGroupsUseCaseProvider),
        posProfilesController: ref.watch(posProfilesControllerProvider.notifier),
        username: username,
      );
    });

enum PosCatalogLookupMissReason {
  notFound,
  unavailableInSelectedWarehouse,
}

class PosCatalogLookupResult {
  const PosCatalogLookupResult._({
    required this.query,
    required this.missReason,
    this.itemId,
    this.matchedLabel,
    this.selectedWarehouse,
  });

  factory PosCatalogLookupResult.found({
    required String query,
    required String itemId,
    String? matchedLabel,
    String? selectedWarehouse,
  }) {
    return PosCatalogLookupResult._(
      query: query,
      missReason: PosCatalogLookupMissReason.notFound,
      itemId: itemId,
      matchedLabel: matchedLabel,
      selectedWarehouse: selectedWarehouse,
    );
  }

  factory PosCatalogLookupResult.notFound({
    required String query,
    String? selectedWarehouse,
  }) {
    return PosCatalogLookupResult._(
      query: query,
      missReason: PosCatalogLookupMissReason.notFound,
      selectedWarehouse: selectedWarehouse,
    );
  }

  factory PosCatalogLookupResult.unavailableInSelectedWarehouse({
    required String query,
    required String itemId,
    String? matchedLabel,
    String? selectedWarehouse,
  }) {
    return PosCatalogLookupResult._(
      query: query,
      missReason: PosCatalogLookupMissReason.unavailableInSelectedWarehouse,
      itemId: itemId,
      matchedLabel: matchedLabel,
      selectedWarehouse: selectedWarehouse,
    );
  }

  final String query;
  final PosCatalogLookupMissReason missReason;
  final String? itemId;
  final String? matchedLabel;
  final String? selectedWarehouse;

  bool get found => (itemId ?? '').trim().isNotEmpty;

  bool get unavailableInSelectedWarehouse =>
      missReason == PosCatalogLookupMissReason.unavailableInSelectedWarehouse;
}

class PosCatalogController extends StateNotifier<ItemsState> {
  static const String _searchLinkPath =
      '/api/method/frappe.desk.search.search_link';

  PosCatalogController({
    required FrappeApiClient apiClient,
    required PosCatalogRepositoryImpl repository,
    required GetItemGroupsUseCase getItemGroupsUseCase,
    required PosProfilesController posProfilesController,
    required String username,
  }) : _apiClient = apiClient,
       _repository = repository,
       _getItemGroupsUseCase = getItemGroupsUseCase,
       _posProfilesController = posProfilesController,
       _username = username,
       super(const ItemsState.initial());

  final FrappeApiClient _apiClient;
  final PosCatalogRepositoryImpl _repository;
  final GetItemGroupsUseCase _getItemGroupsUseCase;
  final PosProfilesController _posProfilesController;
  final String _username;

  Timer? _searchDebounce;
  String? _priceList;
  String? _warehouse;

  bool configureCatalogContext({String? priceList, String? warehouse}) {
    final String? nextPriceList = _normalizeOptionalValue(priceList);
    final String? nextWarehouse = _normalizeOptionalValue(warehouse);
    final bool changed =
        nextPriceList != _priceList || nextWarehouse != _warehouse;
    _priceList = nextPriceList;
    _warehouse = nextWarehouse;
    return changed;
  }

  Future<void> loadInitial() async {
    final ItemQuery firstPageQuery = state.query.copyWith(offset: 0);
    state = state.copyWith(
      status: ItemsStatus.loading,
      query: firstPageQuery,
      errorMessage: null,
    );

    await _loadItemGroups();

    final ItemEntity? exactSearchItem = await _loadExactSearchItem();
    if (exactSearchItem != null) {
      state = state.copyWith(
        status: ItemsStatus.success,
        items: <ItemEntity>[exactSearchItem],
        hasMore: false,
        query: firstPageQuery.copyWith(offset: 1),
        clearSelectedItem: true,
        errorMessage: null,
      );
      return;
    }

    final List<ItemEntity> cachedItems = await _repository.getCachedFirstPage(
      firstPageQuery,
      priceList: _priceList,
      warehouse: _warehouse,
    );
    final bool showedCachedItems = cachedItems.isNotEmpty;
    if (showedCachedItems) {
      state = state.copyWith(
        status: ItemsStatus.success,
        items: cachedItems,
        hasMore: true,
        query: firstPageQuery.copyWith(offset: cachedItems.length),
        clearSelectedItem: true,
        errorMessage: null,
      );
    }

    final result = await _repository.getItems(
      firstPageQuery,
      priceList: _priceList,
      warehouse: _warehouse,
    );

    state = result.fold(
      (Failure failure) {
        if (showedCachedItems) {
          return state.copyWith(errorMessage: null);
        }
        return state.copyWith(
          status: ItemsStatus.error,
          errorMessage: failure.message,
        );
      },
      (paginated) {
        final ItemsStatus status = paginated.items.isEmpty
            ? ItemsStatus.empty
            : ItemsStatus.success;
        return state.copyWith(
          status: status,
          items: paginated.items,
          hasMore: paginated.hasMore,
          query: state.query.copyWith(offset: paginated.nextOffset),
          clearSelectedItem: true,
          errorMessage: null,
        );
      },
    );
  }

  Future<void> refreshFromStart() async {
    await loadInitial();
  }

  Future<void> loadNextPage() async {
    if (state.status == ItemsStatus.loading ||
        state.status == ItemsStatus.paginating ||
        !state.hasMore) {
      return;
    }

    state = state.copyWith(status: ItemsStatus.paginating, errorMessage: null);

    final result = await _repository.getItems(
      state.query,
      priceList: _priceList,
      warehouse: _warehouse,
    );

    state = result.fold(
      (Failure failure) => state.copyWith(
        status: ItemsStatus.error,
        errorMessage: failure.message,
      ),
      (paginated) {
        final List<ItemEntity> merged = <ItemEntity>[
          ...state.items,
          ...paginated.items,
        ];
        return state.copyWith(
          status: merged.isEmpty ? ItemsStatus.empty : ItemsStatus.success,
          items: merged,
          hasMore: paginated.hasMore,
          query: state.query.copyWith(offset: paginated.nextOffset),
          errorMessage: null,
        );
      },
    );
  }

  void onSearchChanged(String value) {
    _searchDebounce?.cancel();
    final String normalized = value.trim();
    final List<ItemEntity> optimisticMatches = _findLocalExactMatches(
      normalized,
    );
    if (normalized.isNotEmpty && optimisticMatches.isNotEmpty) {
      state = state.copyWith(
        query: state.query.copyWith(search: normalized, offset: 0),
        items: optimisticMatches,
        status: ItemsStatus.success,
        hasMore: false,
        errorMessage: null,
      );
    } else {
      state = state.copyWith(
        query: state.query.copyWith(search: normalized, offset: 0),
      );
    }
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      unawaited(loadInitial());
    });
  }

  void onSortChanged({required ItemSortField field, required bool ascending}) {
    state = state.copyWith(
      query: state.query.copyWith(
        sortField: field,
        sortAscending: ascending,
        offset: 0,
      ),
    );
    unawaited(loadInitial());
  }

  void onFilterChipChanged({String? itemGroup, required bool showDisabled}) {
    state = state.copyWith(
      query: state.query.copyWith(
        itemGroup: showDisabled ? null : itemGroup,
        clearItemGroup: showDisabled || itemGroup == null,
        disabled: showDisabled,
        offset: 0,
      ),
    );
    unawaited(loadInitial());
  }

  Future<ItemEntity?> getItemDetail(String id) async {
    final result = await _repository.getItemDetail(
      id,
      priceList: _priceList,
      warehouse: _warehouse,
    );
    return result.fold((_) => null, (ItemEntity item) => item);
  }

  Future<PosCatalogLookupResult> findBarcodeOrCodeLookup(String value) async {
    final String normalized = value.trim();
    final String lowered = normalized.toLowerCase();
    final String normalizedKey = _normalizeLooseIdentifier(normalized);
    if (normalized.isEmpty) {
      return PosCatalogLookupResult.notFound(
        query: normalized,
        selectedWarehouse: _warehouse,
      );
    }

    final List<ItemEntity> optimisticMatches = _findLocalExactMatches(
      normalized,
    );
    if (optimisticMatches.isNotEmpty) {
      return _resolveWarehouseScopedLookup(normalized, optimisticMatches.first.id);
    }

    final String? exactItemId = await _findItemIdViaSearchLink(
      normalized,
      lowered,
      normalizedKey,
    );
    if (exactItemId != null) {
      return _resolveWarehouseScopedLookup(
        normalized,
        exactItemId,
      );
    }

    return PosCatalogLookupResult.notFound(
      query: normalized,
      selectedWarehouse: _warehouse,
    );
  }

  Future<String?> findExactItemIdForBarcodeOrCode(String value) async {
    final PosCatalogLookupResult result = await findBarcodeOrCodeLookup(value);
    return result.found ? result.itemId : null;
  }

  Future<void> _loadItemGroups() async {
    // Try to scope item groups to the user's POS Profile first.
    // Fall back to all item groups if no profile is found or it has no restrictions.
    if (_username.isNotEmpty) {
      try {
        final profile = await _posProfilesController
            .getDefaultPosProfileForUser(_username);
        if (profile != null && profile.itemGroups.isNotEmpty) {
          state = state.copyWith(itemGroups: profile.itemGroups);
          return;
        }
      } catch (_) {
        // Ignore errors and fall through to the full list.
      }
    }
    final result = await _getItemGroupsUseCase.execute();
    result.fold((_) {}, (List<String> groups) {
      state = state.copyWith(itemGroups: groups);
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }

  String? _normalizeOptionalValue(String? value) {
    final String normalized = (value ?? '').trim();
    return normalized.isEmpty ? null : normalized;
  }

  Future<ItemEntity?> _loadExactSearchItem() async {
    final String search = (state.query.search ?? '').trim();
    if (!_shouldTryExactIdentifierSearch(search)) {
      return null;
    }

    final PosCatalogLookupResult lookup = await findBarcodeOrCodeLookup(search);
    if (!lookup.found || lookup.unavailableInSelectedWarehouse) {
      return null;
    }

    final result = await _repository.getItemDetail(
      lookup.itemId!,
      priceList: _priceList,
      warehouse: _warehouse,
    );
    return result.fold((_) => null, (ItemEntity item) {
      if (!_matchesCurrentFilters(item)) {
        return null;
      }
      return item;
    });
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
        return name.isNotEmpty ? name : itemCode;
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

  Future<String?> _findItemIdViaSearchLink(
    String normalized,
    String lowered,
    String normalizedKey,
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
              if (attempt.filters.isNotEmpty)
                'filters': jsonEncode(attempt.filters),
            },
          );
          final _SearchLinkItemKeys keys = _parseSearchLinkItemKeys(json);
          final String? itemId = await _resolveSearchLinkItemId(
            keys,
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
    }
    return null;
  }

  Future<String?> _resolveSearchLinkItemId(
    _SearchLinkItemKeys keys,
    String lowered,
    String normalizedKey,
  ) async {
    if (keys.names.isNotEmpty) {
      final String? itemId = await _fetchSingleResolvedItemIdByField(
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

  List<_SearchLinkAttempt> _buildSearchLinkAttempts() {
    final Map<String, dynamic> sharedFilters = _buildSearchLinkFilters();
    return <_SearchLinkAttempt>[
      _SearchLinkAttempt(
        referenceDoctype: 'Item',
        query: 'erpnext.controllers.queries.item_query',
        filters: sharedFilters,
      ),
      _SearchLinkAttempt(
        referenceDoctype: 'Sales Invoice',
        query: 'erpnext.controllers.queries.item_query',
        filters: <String, dynamic>{...sharedFilters, 'is_sales_item': 1},
      ),
      _SearchLinkAttempt(
        referenceDoctype: 'Purchase Invoice',
        query: 'erpnext.controllers.queries.item_query',
        filters: <String, dynamic>{...sharedFilters, 'is_purchase_item': 1},
      ),
    ];
  }

  Map<String, dynamic> _buildSearchLinkFilters() {
    return <String, dynamic>{
      if (state.query.itemGroup != null && state.query.itemGroup!.trim().isNotEmpty)
        'item_group': state.query.itemGroup!.trim(),
      if (state.query.disabled != null)
        'disabled': state.query.disabled! ? 1 : 0,
    };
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

  List<ItemEntity> _findLocalExactMatches(String search) {
    final String lowered = search.trim().toLowerCase();
    final String normalizedKey = _normalizeLooseIdentifier(search);
    if (lowered.isEmpty) {
      return const <ItemEntity>[];
    }

    return state.items.where((ItemEntity item) {
      final String id = item.id.trim().toLowerCase();
      final String itemCode = (item.itemCode ?? '').trim().toLowerCase();
      final String barcode = (item.barcode ?? '').trim().toLowerCase();
      final String normalizedItemCode = _normalizeLooseIdentifier(item.itemCode);
      final String normalizedBarcode = _normalizeLooseIdentifier(item.barcode);
      return id == lowered ||
          itemCode == lowered ||
          barcode == lowered ||
          (normalizedKey.isNotEmpty &&
              normalizedItemCode.isNotEmpty &&
              normalizedItemCode == normalizedKey) ||
          (normalizedKey.isNotEmpty &&
              normalizedBarcode.isNotEmpty &&
              normalizedBarcode == normalizedKey);
    }).toList(growable: false);
  }

  bool _matchesCurrentFilters(ItemEntity item) {
    final bool? disabled = state.query.disabled;
    if (disabled != null && item.disabled != disabled) {
      return false;
    }
    final String? itemGroup = state.query.itemGroup?.trim();
    if (itemGroup != null &&
        itemGroup.isNotEmpty &&
        item.itemGroup != itemGroup) {
      return false;
    }
    return true;
  }

  String _normalizeLooseIdentifier(String? value) {
    final String normalized = (value ?? '').trim().toLowerCase();
    if (normalized.isEmpty) {
      return '';
    }
    return normalized.replaceAll(RegExp(r'[\s\-_\/]+'), '');
  }

  Future<PosCatalogLookupResult> _resolveWarehouseScopedLookup(
    String normalized,
    String itemId,
  ) async {
    final String? selectedWarehouse = _warehouse;
    if ((selectedWarehouse ?? '').trim().isEmpty) {
      return PosCatalogLookupResult.found(
        query: normalized,
        itemId: itemId,
      );
    }

    final result = await _repository.getItemDetail(
      itemId,
      priceList: _priceList,
      warehouse: selectedWarehouse,
    );
    return result.fold((_) {
      return PosCatalogLookupResult.found(
        query: normalized,
        itemId: itemId,
        selectedWarehouse: selectedWarehouse,
      );
    }, (ItemEntity item) {
      final double availableQty = (item.stockQty ?? item.openingStock ?? 0)
          .toDouble();
      final String matchedLabel = _labelForItem(item);
      if (item.maintainStock && availableQty <= 0) {
        return PosCatalogLookupResult.unavailableInSelectedWarehouse(
          query: normalized,
          itemId: itemId,
          matchedLabel: matchedLabel,
          selectedWarehouse: selectedWarehouse,
        );
      }
      return PosCatalogLookupResult.found(
        query: normalized,
        itemId: itemId,
        matchedLabel: matchedLabel,
        selectedWarehouse: selectedWarehouse,
      );
    });
  }

  String _labelForItem(ItemEntity item) {
    final String itemName = item.itemName.trim();
    if (itemName.isNotEmpty) {
      return itemName;
    }
    final String itemCode = (item.itemCode ?? '').trim();
    if (itemCode.isNotEmpty) {
      return itemCode;
    }
    return item.id.trim();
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
    required this.filters,
    this.query,
  });

  final String referenceDoctype;
  final Map<String, dynamic> filters;
  final String? query;
}
