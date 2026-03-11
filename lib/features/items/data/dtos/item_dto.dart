import 'package:json_annotation/json_annotation.dart';

part 'item_dto.g.dart';

@JsonSerializable()
class ItemDto {
  const ItemDto({
    required this.id,
    this.itemCode,
    required this.itemName,
    required this.itemGroup,
    required this.stockUom,
    this.barcode,
    this.image,
    this.description,
    this.openingStock,
    this.disabled,
    this.hasVariants,
    this.maintainStock,
    this.isFixedAsset,
    this.assetCategory,
    this.valuationRate,
    this.standardRate,
    this.currency,
    this.modified,
  });

  @JsonKey(name: 'name')
  final String id;

  @JsonKey(name: 'item_code')
  final String? itemCode;

  @JsonKey(name: 'item_name')
  final String itemName;

  @JsonKey(name: 'item_group')
  final String itemGroup;

  @JsonKey(name: 'stock_uom')
  final String stockUom;

  final String? barcode;

  @JsonKey(name: 'image')
  final String? image;

  final String? description;

  @JsonKey(name: 'opening_stock')
  final num? openingStock;

  final dynamic disabled;

  @JsonKey(name: 'has_variants')
  final dynamic hasVariants;

  @JsonKey(name: 'is_stock_item')
  final dynamic maintainStock;

  @JsonKey(name: 'is_fixed_asset')
  final dynamic isFixedAsset;

  @JsonKey(name: 'asset_category')
  final String? assetCategory;

  @JsonKey(name: 'valuation_rate')
  final num? valuationRate;

  @JsonKey(name: 'standard_rate')
  final num? standardRate;

  final String? currency;

  final DateTime? modified;

  factory ItemDto.fromJson(Map<String, dynamic> json) =>
      _$ItemDtoFromJson(json);

  Map<String, dynamic> toJson() => _$ItemDtoToJson(this);
}
