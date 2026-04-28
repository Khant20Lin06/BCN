import 'package:flutter_test/flutter_test.dart';

import 'package:frappe_mobile_item_app/core/printing/sales_invoice_receipt_mapper.dart';
import 'package:frappe_mobile_item_app/features/sales_invoices/domain/entities/sales_invoice_entity.dart';

void main() {
  group('SalesInvoiceReceiptMapper', () {
    test('maps sales invoice data into receipt-form style rows', () {
      const SalesInvoiceReceiptMapper mapper = SalesInvoiceReceiptMapper();
      final SalesInvoiceEntity invoice = SalesInvoiceEntity(
        id: 'ACC-SINV-2026-0201',
        docstatus: 1,
        customer: 'CUST-WALKIN-0001',
        customerName: 'Walk In',
        postingDate: DateTime(2026, 4, 5),
        dueDate: DateTime(2026, 4, 7),
        currency: 'MMK',
        priceList: 'Retail Selling',
        sourceWarehouse: 'Stores - BT',
        updateStock: true,
        isPos: true,
        paymentMode: 'Cash',
        cashBankAccount: 'Cash - BT',
        paymentAmount: 10500,
        outstandingAmount: 1500,
        grandTotal: 12000,
        status: 'Paid',
        isReturn: false,
        items: <SalesInvoiceLineEntity>[
          SalesInvoiceLineEntity(
            itemCode: 'ITEM-COFFEE-001',
            itemName: 'Coffee Mix Deluxe',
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
      expect(
        receipt.metadata.any(
          (row) => row.label == 'Due Date' && row.value == '07/04/2026',
        ),
        isTrue,
      );
      expect(
        receipt.metadata.any(
          (row) => row.label == 'Cash/Bank' && row.value == 'Cash - BT',
        ),
        isTrue,
      );
      expect(
        receipt.metadata.any(
          (row) => row.label == 'Outstanding' && row.value == 'MMK 1,500.00',
        ),
        isTrue,
      );
      expect(receipt.items, hasLength(1));
      expect(receipt.items.first.title, 'Coffee Mix Deluxe');
      expect(receipt.items.first.quantityLabel, 'Qty 2 Nos');
      expect(receipt.items.first.subtitle, 'Unit MMK 6,000.00');
      expect(receipt.items.first.detailLines, contains('Batch BATCH-001'));
      expect(receipt.items.first.detailLines, contains('Serial SN-001'));
      expect(receipt.items.first.detailLines, contains('Expiry 05/04/2028'));
      expect(
        receipt.items.first.detailLines.any(
          (String line) => line.contains('|'),
        ),
        isFalse,
      );
      expect(receipt.totals.any((row) => row.label == 'Grand Total'), isTrue);
      expect(receipt.footerLines, contains('Thank you'));
    });

    test('uses configured footer lines when provided', () {
      const SalesInvoiceReceiptMapper mapper = SalesInvoiceReceiptMapper();
      final SalesInvoiceEntity invoice = SalesInvoiceEntity(
        id: 'ACC-SINV-2026-0202',
        docstatus: 1,
        customer: 'CUST-WALKIN-0002',
        customerName: 'Walk In',
        currency: 'MMK',
        priceList: 'Retail Selling',
        sourceWarehouse: 'Stores - BT',
        updateStock: true,
        isPos: true,
        paymentMode: 'Cash',
        paymentAmount: 5000,
        grandTotal: 5000,
        status: 'Paid',
        isReturn: false,
      );

      final receipt = mapper.map(
        invoice,
        footerLines: const <String>['Thank you', 'Visit again'],
      );

      expect(receipt.footerLines, const <String>['Thank you', 'Visit again']);
    });
  });
}
