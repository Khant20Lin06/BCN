import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exception_mapper.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/network/dio_factory.dart';
import '../../../../core/network/frappe_api_client.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../domain/entities/item_group_entity.dart';
import '../state/item_groups_state.dart';

final itemGroupsApiClientProvider = Provider<FrappeApiClient>((Ref ref) {
  return FrappeApiClient(
    storageService: ref.watch(secureStorageServiceProvider),
    dioFactory: DioFactory(ref.watch(appLoggerProvider)),
  );
});

final itemGroupsControllerProvider =
    StateNotifierProvider<ItemGroupsController, ItemGroupsState>((Ref ref) {
      return ItemGroupsController(ref.watch(itemGroupsApiClientProvider));
    });

final itemGroupDetailProvider = FutureProvider.family<ItemGroupEntity, String>((
  Ref ref,
  String id,
) async {
  return ref
      .watch(itemGroupsControllerProvider.notifier)
      .getItemGroupDetail(id);
});

class ItemGroupsController extends StateNotifier<ItemGroupsState> {
  ItemGroupsController(this._apiClient)
    : super(const ItemGroupsState.initial());

  final FrappeApiClient _apiClient;
  Timer? _searchDebounce;

  Future<void> loadItemGroups({bool refreshParents = false}) async {
    state = state.copyWith(
      status: ItemGroupsStatus.loading,
      errorMessage: null,
    );

    try {
      List<String> parentGroups = state.parentGroups;
      if (parentGroups.isEmpty || refreshParents) {
        try {
          parentGroups = await fetchParentItemGroups();
        } catch (_) {
          parentGroups = state.parentGroups;
        }
      }

      final Map<String, dynamic> params = <String, dynamic>{
        'fields': jsonEncode(ApiConstants.itemGroupFields),
        'order_by': 'modified desc',
        'limit_page_length': 200,
      };

      final String search = state.searchQuery.trim();
      if (search.isNotEmpty) {
        params['or_filters'] = jsonEncode(<List<dynamic>>[
          <dynamic>['name', 'like', '%$search%'],
          <dynamic>['item_group_name', 'like', '%$search%'],
          <dynamic>['parent_item_group', 'like', '%$search%'],
        ]);
      }

      final Map<String, dynamic> json = await _apiClient.get(
        ApiConstants.itemGroupPath,
        queryParameters: params,
      );

      final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
      final List<ItemGroupEntity> itemGroups = raw
          .whereType<Map<String, dynamic>>()
          .map(_mapItemGroup)
          .toList(growable: false);

      parentGroups = _mergeParentGroups(
        baseGroups: parentGroups,
        itemGroups: itemGroups,
      );

      state = state.copyWith(
        status: itemGroups.isEmpty
            ? ItemGroupsStatus.empty
            : ItemGroupsStatus.success,
        itemGroups: itemGroups,
        parentGroups: parentGroups,
      );
    } catch (error) {
      state = state.copyWith(
        status: ItemGroupsStatus.error,
        errorMessage: _toFailure(error).message,
      );
    }
  }

  void onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      state = state.copyWith(searchQuery: value.trim());
      unawaited(loadItemGroups());
    });
  }

  Future<ItemGroupEntity> getItemGroupDetail(String id) async {
    final Map<String, dynamic> json = await _apiClient.get(
      '${ApiConstants.itemGroupPath}/${Uri.encodeComponent(id)}',
      queryParameters: <String, dynamic>{
        'fields': jsonEncode(ApiConstants.itemGroupFields),
      },
    );
    final Map<String, dynamic> data =
        (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    return _mapItemGroup(data);
  }

  Future<List<String>> fetchParentItemGroups() async {
    return _fetchAllNameOptions(ApiConstants.itemGroupPath);
  }

  Future<Failure?> createItemGroup({
    required String itemGroupName,
    String? parentItemGroup,
    required bool isGroup,
  }) async {
    try {
      final String normalizedParent = (parentItemGroup ?? '').trim();
      final Map<String, dynamic> payload = <String, dynamic>{
        'item_group_name': itemGroupName.trim(),
        'is_group': isGroup ? 1 : 0,
        if (normalizedParent.isNotEmpty) 'parent_item_group': normalizedParent,
      };
      await _apiClient.post(ApiConstants.itemGroupPath, data: payload);
      await loadItemGroups(refreshParents: true);
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Future<Failure?> updateItemGroup({
    required String id,
    required String itemGroupName,
    String? parentItemGroup,
    required bool isGroup,
  }) async {
    try {
      final String normalizedParent = (parentItemGroup ?? '').trim();
      final Map<String, dynamic> payload = <String, dynamic>{
        'item_group_name': itemGroupName.trim(),
        'is_group': isGroup ? 1 : 0,
        if (normalizedParent.isNotEmpty) 'parent_item_group': normalizedParent,
      };
      await _apiClient.put(
        '${ApiConstants.itemGroupPath}/${Uri.encodeComponent(id)}',
        data: payload,
      );
      await loadItemGroups(refreshParents: true);
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Future<Failure?> deleteItemGroup(String id) async {
    try {
      await _apiClient.delete(
        '${ApiConstants.itemGroupPath}/${Uri.encodeComponent(id)}',
      );
      await loadItemGroups(refreshParents: true);
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Failure _toFailure(Object error) {
    if (error is Failure) {
      return error;
    }
    return mapExceptionToFailure(error);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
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

      final List<String> batch = _extractNameList(json);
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

  List<String> _mergeParentGroups({
    required List<String> baseGroups,
    required List<ItemGroupEntity> itemGroups,
  }) {
    final Set<String> values = <String>{...baseGroups};
    for (final ItemGroupEntity itemGroup in itemGroups) {
      final String id = itemGroup.id.trim();
      if (id.isNotEmpty) {
        values.add(id);
      }
      final String parent = itemGroup.parentItemGroup.trim();
      if (parent.isNotEmpty) {
        values.add(parent);
      }
    }
    final List<String> sorted = values.toList(growable: false);
    sorted.sort(
      (String a, String b) => a.toLowerCase().compareTo(b.toLowerCase()),
    );
    return sorted;
  }
}

List<String> _extractNameList(Map<String, dynamic> json) {
  final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
  final List<String> values = raw
      .whereType<Map<String, dynamic>>()
      .map((Map<String, dynamic> row) => (row['name'] as String? ?? '').trim())
      .where((String value) => value.isNotEmpty)
      .toSet()
      .toList(growable: false);
  values.sort(
    (String a, String b) => a.toLowerCase().compareTo(b.toLowerCase()),
  );
  return values;
}

ItemGroupEntity _mapItemGroup(Map<String, dynamic> data) {
  return ItemGroupEntity(
    id: (data['name'] as String?) ?? '',
    itemGroupName: (data['item_group_name'] as String?) ?? '',
    parentItemGroup: (data['parent_item_group'] as String?) ?? '',
    isGroup: _toBool(data['is_group']),
    creation: _toDate(data['creation']),
    modified: _toDate(data['modified']),
  );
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
