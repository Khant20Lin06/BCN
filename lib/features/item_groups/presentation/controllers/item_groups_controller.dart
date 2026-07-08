import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/frappe_error_message.dart';
import '../../data/datasources/item_group_remote_ds.dart';
import '../../domain/entities/item_group_entity.dart';
import '../state/item_groups_state.dart';

final itemGroupsControllerProvider =
    StateNotifierProvider<ItemGroupsController, ItemGroupsState>((Ref ref) {
      return ItemGroupsController(ref.watch(itemGroupRemoteDataSourceProvider));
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
  ItemGroupsController(this._remoteDataSource)
    : super(const ItemGroupsState.initial());

  final ItemGroupRemoteDataSource _remoteDataSource;
  Timer? _searchDebounce;

  Future<void> loadItemGroups({bool refreshParents = false, bool resetSearch = true}) async {
    if (resetSearch) {
      _searchDebounce?.cancel();
      state = state.copyWith(searchQuery: '');
    }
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

      final String search = state.searchQuery.trim();
      final List<ItemGroupEntity> itemGroups = await _remoteDataSource
          .fetchItemGroups(search: search);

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
      unawaited(loadItemGroups(resetSearch: false));
    });
  }

  Future<ItemGroupEntity> getItemGroupDetail(String id) async {
    return _remoteDataSource.fetchItemGroupDetail(id);
  }

  Future<List<String>> fetchParentItemGroups() async {
    return _remoteDataSource.fetchParentItemGroups();
  }

  Future<Failure?> createItemGroup({
    required String itemGroupName,
    String? parentItemGroup,
    required bool isGroup,
  }) async {
    try {
      await _remoteDataSource.createItemGroup(
        itemGroupName: itemGroupName,
        parentItemGroup: parentItemGroup,
        isGroup: isGroup,
      );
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
      await _remoteDataSource.updateItemGroup(
        id: id,
        itemGroupName: itemGroupName,
        parentItemGroup: parentItemGroup,
        isGroup: isGroup,
      );
      await loadItemGroups(refreshParents: true);
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Future<Failure?> deleteItemGroup(String id) async {
    try {
      await _remoteDataSource.deleteItemGroup(id);
      await loadItemGroups(refreshParents: true);
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Failure _toFailure(Object error) {
    return toUserVisibleFailure(error);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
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
