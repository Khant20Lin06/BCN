import 'package:flutter_test/flutter_test.dart';

import 'package:frappe_mobile_item_app/core/printing/sales_invoice_receipt_mapper.dart';
import 'package:frappe_mobile_item_app/features/sales_invoices/domain/entities/sales_invoice_entity.dart';

void main() {
  group('SalesInvoiceReceiptMapper', () {
    test('maps sales invoice data into shared receipt rows', () {
      const SalesInvoiceReceiptMapper mapper = SalesInvoiceReceiptMapper();
      final SalesInvoiceEntity invoice = SalesInvoiceEntity(
        id: 'ACC-SINV-2026-0201',
        docstatus: 1,
        customer: 'Walk In',
        postingDate: DateTime(2026, 4, 5),
        currency: 'MMK',
        priceList: 'Retail Selling',
        sourceWarehouse: 'Stores - BT',
        updateStock: true,
        isPos: true,
        paymentMode: 'Cash',
        paymentAmount: 12000,
        grandTotal: 12000,
        status: 'Paid',
        isReturn: false,
        items: <SalesInvoiceLineEntity>[
          SalesInvoiceLineEntity(
            itemCode: 'á€€á€±á€¬á€ºá€–á€® Coffee Mix',
            qty: 2,
            rate: 6000,
            warehouse: 'Stores - BT',
            uom: 'Nos',
            batchNo: 'BATCH-001',
            serialNo: 'SN-001',
            expiryDate: DateTime(2028, 4, 5),
          ),
        ],
      );

      final receipt = mapper.map(invoice);

      expect(receipt.title, 'POS Receipt');
      expect(receipt.subtitle, invoice.id);
      expect(
        receipt.metadata.any(
          (row) => row.label == 'Customer' && row.value == 'Walk In',
        ),
        isTrue,
      );
      expect(receipt.items, hasLength(1));
      expect(receipt.items.first.title, 'á€€á€±á€¬á€ºá€–á€® Coffee Mix');
      expect(receipt.items.first.quantityLabel, 'Qty 2 Nos');
      expect(
        receipt.items.first.detailLines,
        contains('Batch BATCH-001 | Serial SN-001'),
      );
      expect(receipt.items.first.detailLines, contains('Expiry 05/04/2028'));
      expect(
        receipt.totals.any((row) => row.label == 'Grand Total'),
        isTrue,
      );
      expect(receipt.footerLines, contains('Thank you'));
    });
  });
}
