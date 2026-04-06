import '../../../items/domain/value_objects/item_query.dart';

class PosSortChoice {
  const PosSortChoice({
    required this.label,
    required this.field,
    required this.ascending,
  });

  final String label;
  final ItemSortField field;
  final bool ascending;
}

const List<PosSortChoice> posSortChoices = <PosSortChoice>[
  PosSortChoice(
    label: 'Item Name A-Z',
    field: ItemSortField.itemName,
    ascending: true,
  ),
  PosSortChoice(
    label: 'Item Name Z-A',
    field: ItemSortField.itemName,
    ascending: false,
  ),
  PosSortChoice(
    label: 'Price Low-High',
    field: ItemSortField.price,
    ascending: true,
  ),
  PosSortChoice(
    label: 'Price High-Low',
    field: ItemSortField.price,
    ascending: false,
  ),
  PosSortChoice(
    label: 'Qty High-Low',
    field: ItemSortField.qty,
    ascending: false,
  ),
];
