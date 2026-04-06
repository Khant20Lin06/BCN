import 'item_uom_row.dart';

class ItemTransactionMeta {
  const ItemTransactionMeta({
    required this.itemCode,
    required this.uomRows,
    required this.hasBatchNo,
    this.createNewBatch = false,
    required this.hasSerialNo,
    required this.hasExpiryDate,
  });

  final String itemCode;
  final List<ItemUomRow> uomRows;
  final bool hasBatchNo;
  final bool createNewBatch;
  final bool hasSerialNo;
  final bool hasExpiryDate;
}
