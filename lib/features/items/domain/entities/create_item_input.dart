import 'item_uom_row.dart';

class CreateItemInput {
  const CreateItemInput({
    this.itemCode,
    required this.itemName,
    required this.itemGroup,
    this.brand,
    required this.stockUom,
    this.barcode,
    this.image,
    this.description,
    this.disabled = false,
    this.hasVariants = false,
    this.maintainStock = true,
    this.hasBatchNo = false,
    this.createNewBatch = false,
    this.hasSerialNo = false,
    this.hasExpiryDate = false,
    this.shelfLifeInDays,
    this.uomRows = const <ItemUomRow>[],
    this.openingStock,
    this.valuationRate,
    this.standardRate,
  });

  final String? itemCode;
  final String itemName;
  final String itemGroup;
  final String? brand;
  final String stockUom;
  final String? barcode;
  final String? image;
  final String? description;
  final bool disabled;
  final bool hasVariants;
  final bool maintainStock;
  final bool hasBatchNo;
  final bool createNewBatch;
  final bool hasSerialNo;
  final bool hasExpiryDate;
  final int? shelfLifeInDays;
  final List<ItemUomRow> uomRows;
  final double? openingStock;
  final double? valuationRate;
  final double? standardRate;
}
