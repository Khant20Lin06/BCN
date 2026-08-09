import 'package:drift/native.dart';

import 'package:erpnext_mobile/core/storage/local_database.dart';
import 'package:erpnext_mobile/features/items/domain/entities/item_entity.dart';
import 'package:erpnext_mobile/features/items/domain/entities/item_uom_row.dart';
import 'package:erpnext_mobile/features/pos/domain/entities/pos_cart_models.dart';

const String testPosUserKey = 'Cashier@example.com';

LocalDatabase createTestLocalDatabase() {
  return LocalDatabase(NativeDatabase.memory());
}

ItemEntity buildTestItem({
  String id = 'ITEM-001',
  String? itemCode = 'ITEM-001',
  String itemName = 'Paracap 10x10x50',
  String itemGroup = 'Products',
  String stockUom = 'Nos',
  bool hasBatchNo = true,
  bool hasSerialNo = false,
  double? standardRate = 3500,
  String? currency = 'MMK',
}) {
  return ItemEntity(
    id: id,
    itemCode: itemCode,
    itemName: itemName,
    itemGroup: itemGroup,
    stockUom: stockUom,
    description: 'Fixture item',
    stockQty: 25,
    openingStock: 25,
    disabled: false,
    hasVariants: false,
    maintainStock: true,
    hasBatchNo: hasBatchNo,
    hasSerialNo: hasSerialNo,
    hasExpiryDate: hasBatchNo,
    uomRows: <ItemUomRow>[
      ItemUomRow(uom: stockUom, conversionFactor: 1),
      const ItemUomRow(uom: 'Card', conversionFactor: 12),
    ],
    valuationRate: 3200,
    standardRate: standardRate,
    currency: currency,
    modified: DateTime(2026, 3, 28),
  );
}

PosCartDraft buildPosCartDraft({
  String uom = 'Card',
  double conversionFactor = 12,
  String batchNo = 'A8FBDF5',
  String serialNo = '',
  String expiryDate = '2028-03-23',
  double qty = 1,
  double price = 3500,
}) {
  return PosCartDraft(
    uom: uom,
    conversionFactor: conversionFactor,
    batchNo: batchNo,
    serialNo: serialNo,
    expiryDate: expiryDate,
    qty: qty,
    price: price,
  );
}

PosCartEntry buildPosCartEntry({
  String id = 'line-1',
  ItemEntity? item,
  String uom = 'Card',
  double conversionFactor = 12,
  String batchNo = 'A8FBDF5',
  String serialNo = '',
  String expiryDate = '2028-03-23',
  double qty = 1,
  double price = 3500,
  double? originalPrice,
  double? discountPercentage,
  String? revalidationWarning,
}) {
  return PosCartEntry(
    id: id,
    item: item ?? buildTestItem(),
    uom: uom,
    conversionFactor: conversionFactor,
    batchNo: batchNo,
    serialNo: serialNo,
    expiryDate: expiryDate,
    qty: qty,
    price: price,
    originalPrice: originalPrice,
    discountPercentage: discountPercentage,
    revalidationWarning: revalidationWarning,
  );
}

PosCheckoutDraft buildCheckoutDraft({
  String customer = 'Walk In',
  String warehouse = 'Stores - BT',
  String priceList = '',
  String campaign = '',
  String email = '',
  String phoneNumber = '',
  String date = '2026-03-28',
  String paymentMode = 'Cash',
  double taxAmount = 0,
  PosCheckoutStatus status = PosCheckoutStatus.open,
  String returnAgainstInvoiceId = '',
  String serverInvoiceId = '',
}) {
  return PosCheckoutDraft(
    customer: customer,
    warehouse: warehouse,
    priceList: priceList,
    campaign: campaign,
    email: email,
    phoneNumber: phoneNumber,
    date: date,
    paymentMode: paymentMode,
    taxAmount: taxAmount,
    status: status,
    returnAgainstInvoiceId: returnAgainstInvoiceId,
    serverInvoiceId: serverInvoiceId,
  );
}
