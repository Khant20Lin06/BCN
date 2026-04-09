import 'package:drift/drift.dart';

import '../../../../core/storage/local_database.dart';
import '../../domain/entities/create_item_input.dart';
import '../../domain/entities/item_entity.dart';
import '../../domain/entities/item_uom_row.dart';
import '../../domain/entities/update_item_input.dart';
import '../dtos/item_dto.dart';
import '../dtos/item_uom_row_dto.dart';

class ItemMapper {
  const ItemMapper();

  ItemEntity toEntity(ItemDto dto) {
    return ItemEntity(
      id: dto.id,
      itemCode: dto.itemCode,
      itemName: dto.itemName,
      itemGroup: dto.itemGroup,
      brand: dto.brand,
      stockUom: dto.stockUom,
      barcode: dto.barcode,
      image: dto.image,
      description: dto.description,
      stockQty: (dto.actualQty ?? dto.openingStock)?.toDouble(),
      openingStock: dto.openingStock?.toDouble(),
      disabled: _toBool(dto.disabled),
      hasVariants: _toBool(dto.hasVariants),
      maintainStock: _toBool(dto.maintainStock),
      hasBatchNo: _toBool(dto.hasBatchNo),
      createNewBatch: _toBool(dto.createNewBatch),
      hasSerialNo: _toBool(dto.hasSerialNo),
      hasExpiryDate: _toBool(dto.hasExpiryDate),
      shelfLifeInDays: dto.shelfLifeInDays?.toInt(),
      uomRows: _mapUomRows(dto.uoms, dto.stockUom),
      valuationRate: dto.valuationRate?.toDouble(),
      standardRate: dto.standardRate?.toDouble(),
      currency: dto.currency,
      modified: dto.modified,
    );
  }

  ItemDto fromCachedItem(CachedItem item) {
    return ItemDto(
      id: item.id,
      itemCode: item.itemCode,
      itemName: item.itemName,
      itemGroup: item.itemGroup,
      brand: null,
      stockUom: item.stockUom,
      barcode: null,
      image: null,
      description: item.description,
      actualQty: null,
      openingStock: null,
      disabled: item.disabled,
      hasVariants: item.hasVariants,
      maintainStock: false,
      hasBatchNo: false,
      createNewBatch: false,
      hasSerialNo: false,
      hasExpiryDate: false,
      shelfLifeInDays: null,
      uoms: item.stockUom.trim().isEmpty
          ? const <ItemUomRowDto>[]
          : <ItemUomRowDto>[
              ItemUomRowDto(uom: item.stockUom, conversionFactor: 1),
            ],
      valuationRate: item.valuationRate,
      standardRate: null,
      currency: null,
      modified: item.modified,
    );
  }

  CachedItemsCompanion toCompanion(ItemDto dto) {
    return CachedItemsCompanion(
      id: Value<String>(dto.id),
      itemCode: Value<String?>(dto.itemCode),
      itemName: Value<String>(dto.itemName),
      itemGroup: Value<String>(dto.itemGroup),
      stockUom: Value<String>(dto.stockUom),
      description: Value<String?>(dto.description),
      disabled: Value<bool>(_toBool(dto.disabled)),
      hasVariants: Value<bool>(_toBool(dto.hasVariants)),
      valuationRate: Value<double?>(dto.valuationRate?.toDouble()),
      modified: Value<DateTime?>(dto.modified),
      updatedAt: Value<DateTime>(DateTime.now()),
    );
  }

  Map<String, dynamic> createInputToPayload(CreateItemInput input) {
    final String? itemCode = input.itemCode?.trim();
    final String? normalizedBarcode = _normalizeBarcode(input.barcode);
    return <String, dynamic>{
      if (itemCode != null && itemCode.isNotEmpty) 'item_code': itemCode,
      'item_name': input.itemName.trim(),
      'item_group': input.itemGroup.trim(),
      'brand': input.brand?.trim(),
      'stock_uom': input.stockUom.trim(),
      if (input.barcode != null) 'barcode': input.barcode!.trim(),
      if (input.barcode != null) 'barcodes': _buildBarcodeRows(normalizedBarcode),
      if (input.image != null) 'image': input.image,
      'description': input.description?.trim(),
      'disabled': input.disabled ? 1 : 0,
      'has_variants': input.hasVariants ? 1 : 0,
      'is_stock_item': input.maintainStock ? 1 : 0,
      'has_batch_no': input.hasBatchNo ? 1 : 0,
      'create_new_batch': input.createNewBatch ? 1 : 0,
      'has_serial_no': input.hasSerialNo ? 1 : 0,
      'has_expiry_date': input.hasExpiryDate ? 1 : 0,
      if (input.shelfLifeInDays != null)
        'shelf_life_in_days': input.shelfLifeInDays,
      'uoms': _buildUomRows(input.uomRows),
      if (input.openingStock != null) 'opening_stock': input.openingStock,
      if (input.valuationRate != null) 'valuation_rate': input.valuationRate,
      if (input.standardRate != null) 'standard_rate': input.standardRate,
    };
  }

  Map<String, dynamic> updateInputToPayload(UpdateItemInput input) {
    final String? normalizedBarcode = _normalizeBarcode(input.barcode);
    return <String, dynamic>{
      'item_name': input.itemName.trim(),
      'item_group': input.itemGroup.trim(),
      'brand': input.brand?.trim(),
      'stock_uom': input.stockUom.trim(),
      if (input.barcode != null) 'barcode': input.barcode!.trim(),
      if (input.barcode != null) 'barcodes': _buildBarcodeRows(normalizedBarcode),
      if (input.image != null) 'image': input.image,
      'description': input.description?.trim(),
      'disabled': input.disabled ? 1 : 0,
      'has_variants': input.hasVariants ? 1 : 0,
      'is_stock_item': input.maintainStock ? 1 : 0,
      'has_batch_no': input.hasBatchNo ? 1 : 0,
      'create_new_batch': input.createNewBatch ? 1 : 0,
      'has_serial_no': input.hasSerialNo ? 1 : 0,
      'has_expiry_date': input.hasExpiryDate ? 1 : 0,
      if (input.shelfLifeInDays != null)
        'shelf_life_in_days': input.shelfLifeInDays,
      if (input.shelfLifeInDays == null) 'shelf_life_in_days': null,
      'uoms': _buildUomRows(input.uomRows),
      if (input.openingStock != null) 'opening_stock': input.openingStock,
      if (input.valuationRate != null) 'valuation_rate': input.valuationRate,
      if (input.standardRate != null) 'standard_rate': input.standardRate,
    };
  }

  String? _normalizeBarcode(String? barcode) {
    final String normalized = (barcode ?? '').trim();
    return normalized.isEmpty ? null : normalized;
  }

  List<Map<String, dynamic>> _buildBarcodeRows(String? barcode) {
    if (barcode == null) {
      return const <Map<String, dynamic>>[];
    }
    return <Map<String, dynamic>>[
      <String, dynamic>{'barcode': barcode},
    ];
  }

  List<Map<String, dynamic>> _buildUomRows(List<ItemUomRow> rows) {
    return rows
        .map(
          (ItemUomRow row) => <String, dynamic>{
            'uom': row.uom.trim(),
            'conversion_factor': row.conversionFactor,
          },
        )
        .toList(growable: false);
  }

  List<ItemUomRow> _mapUomRows(List<ItemUomRowDto>? rows, String stockUom) {
    final List<ItemUomRow> mapped = (rows ?? const <ItemUomRowDto>[])
        .map(
          (ItemUomRowDto row) => ItemUomRow(
            uom: row.uom.trim(),
            conversionFactor: row.conversionFactor,
          ),
        )
        .where((ItemUomRow row) => row.uom.isNotEmpty)
        .toList(growable: true);

    final String normalizedStockUom = stockUom.trim();
    if (normalizedStockUom.isEmpty) {
      return mapped;
    }

    final int existingIndex = mapped.indexWhere(
      (ItemUomRow row) =>
          row.uom.trim().toLowerCase() == normalizedStockUom.toLowerCase(),
    );

    if (existingIndex == -1) {
      mapped.insert(
        0,
        ItemUomRow(uom: normalizedStockUom, conversionFactor: 1),
      );
    } else {
      mapped[existingIndex] = mapped[existingIndex].copyWith(
        conversionFactor: 1,
      );
    }

    return mapped.toList(growable: false);
  }

  bool _toBool(dynamic value) {
    if (value is bool) {
      return value;
    }
    if (value is num) {
      return value != 0;
    }
    if (value is String) {
      return value == '1' || value.toLowerCase() == 'true';
    }
    return false;
  }
}
