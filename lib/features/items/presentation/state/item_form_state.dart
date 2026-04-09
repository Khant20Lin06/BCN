import '../../domain/entities/item_entity.dart';

enum ItemFormStatus { idle, loading, ready, submitting, success, error }

class ItemFormState {
  const ItemFormState({
    required this.status,
    this.item,
    this.itemGroups = const <String>[],
    this.brands = const <String>[],
    this.uoms = const <String>[],
    this.defaultStockUom,
    this.errorMessage,
  });

  const ItemFormState.initial() : this(status: ItemFormStatus.idle);

  final ItemFormStatus status;
  final ItemEntity? item;
  final List<String> itemGroups;
  final List<String> brands;
  final List<String> uoms;
  final String? defaultStockUom;
  final String? errorMessage;

  ItemFormState copyWith({
    ItemFormStatus? status,
    ItemEntity? item,
    bool clearItem = false,
    List<String>? itemGroups,
    List<String>? brands,
    List<String>? uoms,
    String? defaultStockUom,
    bool clearDefaultStockUom = false,
    String? errorMessage,
  }) {
    return ItemFormState(
      status: status ?? this.status,
      item: clearItem ? null : (item ?? this.item),
      itemGroups: itemGroups ?? this.itemGroups,
      brands: brands ?? this.brands,
      uoms: uoms ?? this.uoms,
      defaultStockUom: clearDefaultStockUom
          ? null
          : (defaultStockUom ?? this.defaultStockUom),
      errorMessage: errorMessage,
    );
  }
}
