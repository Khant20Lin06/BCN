import '../../../items/domain/value_objects/item_query.dart';
import '../../../../l10n/app_localizations.dart';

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

List<PosSortChoice> buildPosSortChoices(AppLocalizations l10n) =>
    <PosSortChoice>[
      PosSortChoice(
        label: l10n.sortItemNameAscLabel,
        field: ItemSortField.itemName,
        ascending: true,
      ),
      PosSortChoice(
        label: l10n.sortItemNameDescLabel,
        field: ItemSortField.itemName,
        ascending: false,
      ),
      PosSortChoice(
        label: l10n.sortPriceLowHighLabel,
        field: ItemSortField.price,
        ascending: true,
      ),
      PosSortChoice(
        label: l10n.sortPriceHighLowLabel,
        field: ItemSortField.price,
        ascending: false,
      ),
      PosSortChoice(
        label: l10n.sortQtyHighLowLabel,
        field: ItemSortField.qty,
        ascending: false,
      ),
    ];
