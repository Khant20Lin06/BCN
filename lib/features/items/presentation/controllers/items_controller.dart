import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:talker_flutter/talker_flutter.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/logging/app_trace.dart';
import '../../../../core/network/dio_factory.dart';
import '../../../../core/network/frappe_api_client.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../data/datasources/item_local_ds.dart';
import '../../data/datasources/item_remote_ds.dart';
import '../../data/mappers/item_mapper.dart';
import '../../data/repositories/item_repository_impl.dart';
import '../../domain/entities/item_entity.dart';
import '../../domain/entities/update_item_input.dart';
import '../../domain/repositories/item_repository.dart';
import '../../domain/usecases/get_item_groups_usecase.dart';
import '../../domain/usecases/get_items_usecase.dart';
import '../../domain/usecases/get_brands_usecase.dart';
import '../../domain/usecases/get_uoms_usecase.dart';
import '../../domain/usecases/can_hard_delete_item_usecase.dart';
import '../../domain/usecases/hard_delete_item_usecase.dart';
import '../../domain/usecases/soft_delete_item_usecase.dart';
import '../../domain/usecases/update_item_usecase.dart';
import '../../domain/value_objects/item_query.dart';
import '../state/items_state.dart';
import '../../../../core/storage/local_database.dart';
import '../../domain/usecases/get_item_detail_usecase.dart';

final itemMapperProvider = Provider<ItemMapper>(
  (Ref ref) => const ItemMapper(),
);

final frappeApiClientProvider = Provider<FrappeApiClient>((Ref ref) {
  return FrappeApiClient(
    storageService: ref.watch(secureStorageServiceProvider),
    dioFactory: DioFactory(ref.watch(appLoggerProvider)),
  );
});

final itemRepositoryProvider = Provider<ItemRepository>((Ref ref) {
  return ItemRepositoryImpl(
    remoteDataSource: ItemRemoteDataSource(
      apiClient: ref.watch(frappeApiClientProvider),
      mapper: ref.watch(itemMapperProvider),
      logger: ref.watch(appLoggerProvider),
    ),
    localDataSource: ItemLocalDataSource(
      database: ref.watch(localDatabaseProvider),
      mapper: ref.watch(itemMapperProvider),
    ),
    mapper: ref.watch(itemMapperProvider),
  );
});

final getItemsUseCaseProvider = Provider<GetItemsUseCase>((Ref ref) {
  return GetItemsUseCase(ref.watch(itemRepositoryProvider));
});

final getItemDetailUseCaseProvider = Provider<GetItemDetailUseCase>((Ref ref) {
  return GetItemDetailUseCase(ref.watch(itemRepositoryProvider));
});

final updateItemUseCaseProvider = Provider<UpdateItemUseCase>((Ref ref) {
  return UpdateItemUseCase(ref.watch(itemRepositoryProvider));
});

final softDeleteUseCaseProvider = Provider<SoftDeleteItemUseCase>((Ref ref) {
  return SoftDeleteItemUseCase(ref.watch(itemRepositoryProvider));
});

final hardDeleteUseCaseProvider = Provider<HardDeleteItemUseCase>((Ref ref) {
  return HardDeleteItemUseCase(ref.watch(itemRepositoryProvider));
});

final canHardDeleteItemUseCaseProvider = Provider<CanHardDeleteItemUseCase>((
  Ref ref,
) {
  return CanHardDeleteItemUseCase(ref.watch(itemRepositoryProvider));
});

final getItemGroupsUseCaseProvider = Provider<GetItemGroupsUseCase>((Ref ref) {
  return GetItemGroupsUseCase(ref.watch(itemRepositoryProvider));
});

final getBrandsUseCaseProvider = Provider<GetBrandsUseCase>((Ref ref) {
  return GetBrandsUseCase(ref.watch(itemRepositoryProvider));
});

final getUomsUseCaseProvider = Provider<GetUomsUseCase>((Ref ref) {
  return GetUomsUseCase(ref.watch(itemRepositoryProvider));
});

final itemDetailProvider = FutureProvider.family<ItemEntity, String>((
  Ref ref,
  String id,
) async {
  final result = await ref.watch(getItemDetailUseCaseProvider).execute(id);
  return result.fold(
    (Failure failure) => throw Exception(failure.message),
    (ItemEntity item) => item,
  );
});

final itemHardDeleteVisibilityProvider = FutureProvider.family<bool, String>((
  Ref ref,
  String id,
) async {
  try {
    final ItemEntity item = await ref.watch(itemDetailProvider(id).future);
    final result = await ref
        .watch(canHardDeleteItemUseCaseProvider)
        .execute(id: item.id, itemCode: item.itemCode);
    return result.fold((_) => true, (bool canHardDelete) => canHardDelete);
  } catch (_) {
    return true;
  }
});

final itemsControllerProvider =
    StateNotifierProvider<ItemsController, ItemsState>((Ref ref) {
      return ItemsController(
        apiClient: ref.watch(frappeApiClientProvider),
        getItemsUseCase: ref.watch(getItemsUseCaseProvider),
        getItemDetailUseCase: ref.watch(getItemDetailUseCaseProvider),
        getItemGroupsUseCase: ref.watch(getItemGroupsUseCaseProvider),
        updateItemUseCase: ref.watch(updateItemUseCaseProvider),
        softDeleteItemUseCase: ref.watch(softDeleteUseCaseProvider),
        hardDeleteItemUseCase: ref.watch(hardDeleteUseCaseProvider),
        canHardDeleteItemUseCase: ref.watch(canHardDeleteItemUseCaseProvider),
        logger: ref.watch(appLoggerProvider),
      );
    });

class ItemsController extends StateNotifier<ItemsState> {
  static const String _searchLinkPath =
      '/api/method/frappe.desk.search.search_link';

  ItemsController({
    required FrappeApiClient apiClient,
    required GetItemsUseCase getItemsUseCase,
    required GetItemDetailUseCase getItemDetailUseCase,
    required GetItemGroupsUseCase getItemGroupsUseCase,
    required UpdateItemUseCase updateItemUseCase,
    required SoftDeleteItemUseCase softDeleteItemUseCase,
    required HardDeleteItemUseCase hardDeleteItemUseCase,
    required CanHardDeleteItemUseCase canHardDeleteItemUseCase,
    Talker? logger,
  }) : _apiClient = apiClient,
       _getItemsUseCase = getItemsUseCase,
       _getItemDetailUseCase = getItemDetailUseCase,
       _getItemGroupsUseCase = getItemGroupsUseCase,
       _updateItemUseCase = updateItemUseCase,
       _softDeleteItemUseCase = softDeleteItemUseCase,
       _hardDeleteItemUseCase = hardDeleteItemUseCase,
       _canHardDeleteItemUseCase = canHardDeleteItemUseCase,
       _logger = logger,
       super(const ItemsState.initial());

  final FrappeApiClient _apiClient;
  final GetItemsUseCase _getItemsUseCase;
  final GetItemDetailUseCase _getItemDetailUseCase;
  final GetItemGroupsUseCase _getItemGroupsUseCase;
  final UpdateItemUseCase _updateItemUseCase;
  final SoftDeleteItemUseCase _softDeleteItemUseCase;
  final HardDeleteItemUseCase _hardDeleteItemUseCase;
  final CanHardDeleteItemUseCase _canHardDeleteItemUseCase;
  final Talker? _logger;

  Timer? _searchDebounce;

  Future<void> loadInitial({bool preserveItems = false}) async {
    final bool hasActiveSearch = (state.query.search ?? '').trim().isNotEmpty;
    state = state.copyWith(
      status: ItemsStatus.loading,
      items: hasActiveSearch && !preserveItems ? const <ItemEntity>[] : null,
      query: state.query.copyWith(offset: 0),
      errorMessage: null,
    );

    await _loadItemGroups();

    final ItemEntity? exactSearchItem = await _loadExactSearchItem();
    if (exactSearchItem != null) {
      state = state.copyWith(
        status: ItemsStatus.success,
        items: <ItemEntity>[exactSearchItem],
        hasMore: false,
        query: state.query.copyWith(offset: 1),
        clearSelectedItem: true,
        errorMessage: null,
      );
      return;
    }

    final result = await _getItemsUseCase.execute(
      state.query.copyWith(offset: 0),
    );

    state = result.fold(
      (Failure failure) => state.copyWith(
        status: ItemsStatus.error,
        errorMessage: failure.message,
      ),
      (paginated) {
        final status = paginated.items.isEmpty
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

  Future<void> refresh() async {
    await loadInitial();
  }

  Future<void> loadNextPage() async {
    if (state.status == ItemsStatus.loading ||
        state.status == ItemsStatus.paginating ||
        !state.hasMore) {
      return;
    }

    state = state.copyWith(status: ItemsStatus.paginating, errorMessage: null);

    final result = await _getItemsUseCase.execute(state.query);

    state = result.fold(
      (Failure failure) => state.copyWith(
        status: ItemsStatus.error,
        errorMessage: failure.message,
      ),
      (paginated) {
        final merged = <ItemEntity>[...state.items, ...paginated.items];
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
    final List<ItemEntity> optimisticMatches = _findLocalExactMatches(normalized);
    state = state.copyWith(
      query: state.query.copyWith(search: normalized, offset: 0),
      items: normalized.isNotEmpty && optimisticMatches.isNotEmpty
          ? optimisticMatches
          : null,
      status: normalized.isNotEmpty && optimisticMatches.isNotEmpty
          ? ItemsStatus.success
          : state.status,
    );
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      unawaited(loadInitial(preserveItems: optimisticMatches.isNotEmpty));
    });
  }

  void onItemGroupChanged(String? group) {
    state = state.copyWith(
      query: state.query.copyWith(
        itemGroup: group,
        clearItemGroup: group == null,
        disabled: false,
        offset: 0,
      ),
    );
    unawaited(loadInitial());
  }

  void onDisabledFilterChanged(bool? disabled) {
    state = state.copyWith(
      query: state.query.copyWith(
        disabled: disabled,
        clearDisabled: disabled == null,
        clearItemGroup: disabled == true,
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

  void onViewModeChanged(ItemListViewMode mode) {
    state = state.copyWith(viewMode: mode);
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

  void selectItem(String? itemId) {
    state = state.copyWith(selectedItemId: itemId);
  }

  Future<String?> findExactItemIdForBarcodeOrCode(String value) async {
    final String normalized = value.trim();
    if (normalized.isEmpty) {
      return null;
    }

    final String lowered = normalized.toLowerCase();
    final String normalizedKey = _normalizeLooseIdentifier(normalized);
    final List<ItemEntity> optimisticMatches = _findLocalExactMatches(
      normalized,
    );
    if (optimisticMatches.isNotEmpty) {
      _traceExactInfo(
        normalized,
        stage: 'controller_local_exact_match',
        details: <String, dynamic>{
          'matched_id': optimisticMatches.first.id,
        },
      );
      return optimisticMatches.first.id;
    }

    final String? searchLinkItemId = await _findItemIdViaSearchLink(
      normalized,
      lowered,
      normalizedKey,
    );
    if (searchLinkItemId != null) {
      _traceExactInfo(
        normalized,
        stage: 'controller_search_link_match',
        details: <String, dynamic>{'matched_id': searchLinkItemId},
      );
      return searchLinkItemId;
    }
    _traceExactInfo(normalized, stage: 'controller_exact_lookup_miss');
    return null;
  }

  Future<ItemEntity?> _loadExactSearchItem() async {
    final String search = (state.query.search ?? '').trim();
    if (!_shouldTryExactIdentifierSearch(search)) {
      return null;
    }

    final String? itemId = await findExactItemIdForBarcodeOrCode(search);
    if (itemId == null || itemId.trim().isEmpty) {
      return null;
    }

    final result = await _getItemDetailUseCase.execute(itemId);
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
      final String barcode = (row['barcode'] as String? ?? '').trim();
      final String normalizedItemCode = _normalizeLooseIdentifier(itemCode);
      final String normalizedBarcode = _normalizeLooseIdentifier(barcode);
      if (name.toLowerCase() == lowered ||
          itemCode.toLowerCase() == lowered ||
          barcode.toLowerCase() == lowered ||
          (normalizedKey.isNotEmpty &&
              normalizedItemCode.isNotEmpty &&
              normalizedItemCode == normalizedKey) ||
          (normalizedKey.isNotEmpty &&
              normalizedBarcode.isNotEmpty &&
              normalizedBarcode == normalizedKey)) {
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

  Future<void> toggleDisabled(ItemEntity item, bool nextValue) async {
    final result = await _updateItemUseCase.execute(
      item.id,
      UpdateItemInput(
        itemName: item.itemName,
        itemGroup: item.itemGroup,
        brand: item.brand,
        stockUom: item.stockUom,
        description: item.description,
        disabled: nextValue,
        hasVariants: item.hasVariants,
        maintainStock: item.maintainStock,
        valuationRate: item.valuationRate,
        standardRate: item.standardRate,
      ),
    );

    state = result.fold(
      (Failure failure) => state.copyWith(
        status: ItemsStatus.error,
        errorMessage: failure.message,
      ),
      (updated) {
        final List<ItemEntity> mapped = _applyUpdatedItemToVisibleList(updated);
        return state.copyWith(
          status: mapped.isEmpty ? ItemsStatus.empty : ItemsStatus.success,
          items: mapped,
          errorMessage: null,
        );
      },
    );
  }

  Future<Failure?> softDelete(String id) async {
    final result = await _softDeleteItemUseCase.execute(id);
    return result.fold((Failure failure) => failure, (_) {
      final int index = state.items.indexWhere((ItemEntity item) => item.id == id);
      final List<ItemEntity> mapped;
      if (index == -1) {
        mapped = state.items;
      } else {
        final ItemEntity updated = state.items[index].copyWith(disabled: true);
        mapped = _applyUpdatedItemToVisibleList(updated);
      }
      state = state.copyWith(
        items: mapped,
        status: mapped.isEmpty ? ItemsStatus.empty : ItemsStatus.success,
        errorMessage: null,
      );
      return null;
    });
  }

  Future<Failure?> hardDelete(String id) async {
    final result = await _hardDeleteItemUseCase.execute(id);
    return result.fold((Failure failure) {
      if (_isHardDeleteBlockedFailure(failure)) {
        final Set<String> blocked = <String>{
          ...state.hardDeleteBlockedItemIds,
          id,
        };
        state = state.copyWith(hardDeleteBlockedItemIds: blocked);
      }
      return failure;
    }, (_) {
      final List<ItemEntity> mapped = state.items
          .where((ItemEntity item) => item.id != id)
          .toList(growable: false);
      state = state.copyWith(
        items: mapped,
        status: mapped.isEmpty ? ItemsStatus.empty : ItemsStatus.success,
        errorMessage: null,
      );
      return null;
    });
  }

  Future<bool> canHardDeleteItem({required String id, String? itemCode}) async {
    if (state.hardDeleteBlockedItemIds.contains(id)) {
      return false;
    }
    final result = await _canHardDeleteItemUseCase.execute(
      id: id,
      itemCode: itemCode,
    );
    return result.fold((_) => true, (bool canHardDelete) => canHardDelete);
  }

  Future<void> _loadItemGroups() async {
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

  bool _isHardDeleteBlockedFailure(Failure failure) {
    final String message = failure.message.toLowerCase();
    return message.contains('is linked with') ||
        message.contains('hard delete is blocked') ||
        failure is ForbiddenFailure;
  }

  List<ItemEntity> _applyUpdatedItemToVisibleList(ItemEntity updated) {
    final bool matches = _matchesCurrentFilters(updated);
    final List<ItemEntity> items = List<ItemEntity>.from(state.items);
    final int existingIndex = items.indexWhere(
      (ItemEntity item) => item.id == updated.id,
    );

    if (existingIndex == -1) {
      if (matches) {
        items.add(updated);
      }
      return items;
    }

    if (matches) {
      items[existingIndex] = updated;
    } else {
      items.removeAt(existingIndex);
    }

    return items;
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
    if (!_shouldTryExactIdentifierSearch(search)) {
      return;
    }
    appTraceInfo(
      _logger,
      AppTraceDomain.report,
      stage: stage,
      scope: 'ITEM-BARCODE',
      details: <String, dynamic>{
        'search': search,
        ...?details,
      },
    );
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
