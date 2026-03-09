import '../../domain/entities/item_group_entity.dart';

enum ItemGroupsStatus { idle, loading, success, empty, error }

class ItemGroupsState {
  const ItemGroupsState({
    required this.status,
    required this.itemGroups,
    required this.searchQuery,
    required this.parentGroups,
    this.errorMessage,
  });

  const ItemGroupsState.initial()
    : this(
        status: ItemGroupsStatus.idle,
        itemGroups: const <ItemGroupEntity>[],
        searchQuery: '',
        parentGroups: const <String>[],
      );

  static const Object _unset = Object();

  final ItemGroupsStatus status;
  final List<ItemGroupEntity> itemGroups;
  final String searchQuery;
  final List<String> parentGroups;
  final String? errorMessage;

  bool get hasActiveFilters => searchQuery.trim().isNotEmpty;

  ItemGroupsState copyWith({
    ItemGroupsStatus? status,
    List<ItemGroupEntity>? itemGroups,
    String? searchQuery,
    List<String>? parentGroups,
    Object? errorMessage = _unset,
  }) {
    return ItemGroupsState(
      status: status ?? this.status,
      itemGroups: itemGroups ?? this.itemGroups,
      searchQuery: searchQuery ?? this.searchQuery,
      parentGroups: parentGroups ?? this.parentGroups,
      errorMessage: errorMessage == _unset
          ? this.errorMessage
          : errorMessage as String?,
    );
  }
}
