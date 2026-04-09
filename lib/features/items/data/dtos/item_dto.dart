import 'item_uom_row_dto.dart';

class ItemDto {
  const ItemDto({
    required this.id,
    this.itemCode,
    required this.itemName,
    required this.itemGroup,
    this.brand,
    required this.stockUom,
    this.barcode,
    this.image,
    this.description,
    this.openingStock,
    this.actualQty,
    this.disabled,
    this.hasVariants,
    this.maintainStock,
    this.hasBatchNo,
    this.createNewBatch,
    this.hasSerialNo,
    this.hasExpiryDate,
    this.shelfLifeInDays,
    this.uoms,
    this.valuationRate,
    this.standardRate,
    this.currency,
    this.modified,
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

  final num? openingStock;

  final num? actualQty;

  final dynamic disabled;

  final dynamic hasVariants;

  final dynamic maintainStock;

  final dynamic hasBatchNo;

  final dynamic createNewBatch;

  final dynamic hasSerialNo;

  final dynamic hasExpiryDate;

  final num? shelfLifeInDays;

  final List<ItemUomRowDto>? uoms;

  final num? valuationRate;

  final num? standardRate;

  final String? currency;

  final DateTime? modified;

  factory ItemDto.fromJson(Map<String, dynamic> json) {
    return ItemDto(
      id: json['name'] as String? ?? '',
      itemCode: json['item_code'] as String?,
      itemName: json['item_name'] as String? ?? '',
      itemGroup: json['item_group'] as String? ?? '',
      brand: json['brand'] as String?,
      stockUom: json['stock_uom'] as String? ?? '',
      barcode: json['barcode'] as String?,
      image: json['image'] as String?,
      description: json['description'] as String?,
      openingStock: json['opening_stock'] as num?,
      actualQty: json['actual_qty'] as num?,
      disabled: json['disabled'],
      hasVariants: json['has_variants'],
      maintainStock: json['is_stock_item'],
      hasBatchNo: json['has_batch_no'],
      createNewBatch: json['create_new_batch'],
      hasSerialNo: json['has_serial_no'],
      hasExpiryDate: json['has_expiry_date'],
      shelfLifeInDays: json['shelf_life_in_days'] as num?,
      uoms: ItemUomRowDto.listFromJson(json['uoms']),
      valuationRate: json['valuation_rate'] as num?,
      standardRate: json['standard_rate'] as num?,
      currency: json['currency'] as String?,
      modified: json['modified'] == null
          ? null
          : DateTime.tryParse((json['modified'] as String?) ?? ''),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'name': id,
      'item_code': itemCode,
      'item_name': itemName,
      'item_group': itemGroup,
      'brand': brand,
      'stock_uom': stockUom,
      'barcode': barcode,
      'image': image,
      'description': description,
      'opening_stock': openingStock,
      'actual_qty': actualQty,
      'disabled': disabled,
      'has_variants': hasVariants,
      'is_stock_item': maintainStock,
      'has_batch_no': hasBatchNo,
      'create_new_batch': createNewBatch,
      'has_serial_no': hasSerialNo,
      'has_expiry_date': hasExpiryDate,
      'shelf_life_in_days': shelfLifeInDays,
      'uoms': ItemUomRowDto.listToJson(uoms),
      'valuation_rate': valuationRate,
      'standard_rate': standardRate,
      'currency': currency,
      'modified': modified?.toIso8601String(),
    };
  }
}
