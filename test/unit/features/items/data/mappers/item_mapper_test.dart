import 'package:flutter_test/flutter_test.dart';
import 'package:frappe_mobile_item_app/features/items/data/dtos/item_dto.dart';
import 'package:frappe_mobile_item_app/features/items/data/dtos/item_uom_row_dto.dart';
import 'package:frappe_mobile_item_app/features/items/data/mappers/item_mapper.dart';
import 'package:frappe_mobile_item_app/features/items/domain/entities/create_item_input.dart';
import 'package:frappe_mobile_item_app/features/items/domain/entities/item_uom_row.dart';
import 'package:frappe_mobile_item_app/features/items/domain/entities/update_item_input.dart';

void main() {
  group('ItemMapper', () {
    test('maps int flags to bool fields correctly', () {
      const dto = ItemDto(
        id: 'ITEM-0001',
        itemCode: null,
        itemName: 'Galaxy Earbuds Pro',
        itemGroup: 'Electronics',
        brand: 'Samsung',
        stockUom: 'Nos',
        description: 'desc',
        disabled: 1,
        hasVariants: 0,
        maintainStock: 1,
        hasBatchNo: 1,
        hasSerialNo: 0,
        hasExpiryDate: 1,
        shelfLifeInDays: 30,
        uoms: <ItemUomRowDto>[
          ItemUomRowDto(uom: 'Box', conversionFactor: 12),
        ],
        valuationRate: 199,
        currency: 'USD',
        modified: null,
      );

      final mapper = ItemMapper();
      final entity = mapper.toEntity(dto);

      expect(entity.disabled, isTrue);
      expect(entity.hasVariants, isFalse);
      expect(entity.maintainStock, isTrue);
      expect(entity.hasBatchNo, isTrue);
      expect(entity.hasSerialNo, isFalse);
      expect(entity.hasExpiryDate, isTrue);
      expect(entity.shelfLifeInDays, 30);
      expect(entity.uomRows, hasLength(2));
      expect(entity.uomRows.first.uom, 'Nos');
      expect(entity.uomRows.first.conversionFactor, 1);
      expect(entity.uomRows.last.uom, 'Box');
      expect(entity.uomRows.last.conversionFactor, 12);
      expect(entity.brand, 'Samsung');
      expect(entity.valuationRate, 199.0);
      expect(entity.currency, 'USD');
    });

    test('create payload includes tracking and multi-uom fields', () {
      final mapper = ItemMapper();

      final payload = mapper.createInputToPayload(
        CreateItemInput(
          itemCode: 'ITEM-001',
          itemName: 'Tea',
          itemGroup: 'Beverages',
          brand: 'Brand A',
          stockUom: 'Nos',
          barcode: '111',
          disabled: false,
          hasVariants: false,
          maintainStock: true,
          hasBatchNo: true,
          hasSerialNo: false,
          hasExpiryDate: true,
          shelfLifeInDays: 45,
          uomRows: const <ItemUomRow>[
            ItemUomRow(uom: 'Nos', conversionFactor: 1),
            ItemUomRow(uom: 'Box', conversionFactor: 6),
          ],
        ),
      );

      expect(payload['has_batch_no'], 1);
      expect(payload['brand'], 'Brand A');
      expect(payload['has_serial_no'], 0);
      expect(payload['has_expiry_date'], 1);
      expect(payload['shelf_life_in_days'], 45);
      expect(
        payload['uoms'],
        <Map<String, dynamic>>[
          <String, dynamic>{'uom': 'Nos', 'conversion_factor': 1.0},
          <String, dynamic>{'uom': 'Box', 'conversion_factor': 6.0},
        ],
      );
    });

    test('update payload clears shelf life and preserves uom rows', () {
      final mapper = ItemMapper();

      final payload = mapper.updateInputToPayload(
        UpdateItemInput(
          itemName: 'Tea',
          itemGroup: 'Beverages',
          brand: null,
          stockUom: 'Nos',
          disabled: false,
          hasVariants: false,
          maintainStock: true,
          hasBatchNo: false,
          hasSerialNo: true,
          hasExpiryDate: false,
          shelfLifeInDays: null,
          uomRows: const <ItemUomRow>[
            ItemUomRow(uom: 'Nos', conversionFactor: 1),
            ItemUomRow(uom: 'Pack', conversionFactor: 24),
          ],
        ),
      );

      expect(payload['has_batch_no'], 0);
      expect(payload['brand'], isNull);
      expect(payload['has_serial_no'], 1);
      expect(payload['has_expiry_date'], 0);
      expect(payload['shelf_life_in_days'], isNull);
      expect(
        payload['uoms'],
        <Map<String, dynamic>>[
          <String, dynamic>{'uom': 'Nos', 'conversion_factor': 1.0},
          <String, dynamic>{'uom': 'Pack', 'conversion_factor': 24.0},
        ],
      );
    });
  });
}
