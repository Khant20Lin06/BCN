import 'item_uom_row.dart';

class ItemEntity {
  const ItemEntity({
    required this.id,
    required this.itemCode,
    required this.itemName,
    required this.itemGroup,
    this.brand,
    required this.stockUom,
    this.barcode,
    this.image,
    required this.description,
    required this.stockQty,
    this.openingStock,
    required this.disabled,
    required this.hasVariants,
    required this.maintainStock,
    this.hasBatchNo = false,
    this.createNewBatch = false,
    this.hasSerialNo = false,
    this.hasExpiryDate = false,
    this.shelfLifeInDays,
    this.uomRows = const <ItemUomRow>[],
    required this.valuationRate,
    required this.standardRate,
    this.currency,
    required this.modified,
  });

  final String id;
  final String? itemCode;
  final String itemName;
  final String itemGroup;
  final String? brand;
  final String stockUom;
  final String? barcode;
  final String? image;
  final String? description;
  final double? stockQty;
  final double? openingStock;
  final bool disabled;
  final bool hasVariants;
  final bool maintainStock;
  final bool hasBatchNo;
  final bool createNewBatch;
  final bool hasSerialNo;
  final bool hasExpiryDate;
  final int? shelfLifeInDays;
  final List<ItemUomRow> uomRows;
  final double? valuationRate;
  final double? standardRate;
  final String? currency;
  final DateTime? modified;

  ItemEntity copyWith({
    String? id,
    String? itemCode,
    String? itemName,
    String? itemGroup,
    String? brand,
    String? stockUom,
    String? barcode,
    String? image,
    String? description,
    double? stockQty,
    double? openingStock,
    bool? disabled,
    bool? hasVariants,
    bool? maintainStock,
    bool? hasBatchNo,
    bool? createNewBatch,
    bool? hasSerialNo,
    bool? hasExpiryDate,
    int? shelfLifeInDays,
    bool clearShelfLifeInDays = false,
    List<ItemUomRow>? uomRows,
    double? valuationRate,
    double? standardRate,
    String? currency,
    DateTime? modified,
  }) {
    return ItemEntity(
      id: id ?? this.id,
      itemCode: itemCode ?? this.itemCode,
      itemName: itemName ?? this.itemName,
      itemGroup: itemGroup ?? this.itemGroup,
      brand: brand ?? this.brand,
      stockUom: stockUom ?? this.stockUom,
      barcode: barcode ?? this.barcode,
      image: image ?? this.image,
      description: description ?? this.description,
      stockQty: stockQty ?? this.stockQty,
      openingStock: openingStock ?? this.openingStock,
      disabled: disabled ?? this.disabled,
      hasVariants: hasVariants ?? this.hasVariants,
      maintainStock: maintainStock ?? this.maintainStock,
      hasBatchNo: hasBatchNo ?? this.hasBatchNo,
      createNewBatch: createNewBatch ?? this.createNewBatch,
      hasSerialNo: hasSerialNo ?? this.hasSerialNo,
      hasExpiryDate: hasExpiryDate ?? this.hasExpiryDate,
      shelfLifeInDays: clearShelfLifeInDays
          ? null
          : (shelfLifeInDays ?? this.shelfLifeInDays),
      uomRows: uomRows ?? this.uomRows,
      valuationRate: valuationRate ?? this.valuationRate,
      standardRate: standardRate ?? this.standardRate,
      currency: currency ?? this.currency,
      modified: modified ?? this.modified,
    );
  }
}
