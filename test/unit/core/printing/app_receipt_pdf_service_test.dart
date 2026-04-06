import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:frappe_mobile_item_app/core/printing/app_receipt_models.dart';
import 'package:frappe_mobile_item_app/core/printing/app_receipt_pdf_service.dart';
import 'package:frappe_mobile_item_app/core/printing/thermal_printer_config.dart';

void main() {
  group('AppReceiptPdfService', () {
    test('builds a non-empty thermal receipt PDF', () async {
      final AppReceiptPdfService service = AppReceiptPdfService(
        loadRegularFont: () async => pw.Font.helvetica(),
        loadBoldFont: () async => pw.Font.helveticaBold(),
      );

      const AppReceiptDocument receipt = AppReceiptDocument(
        title: 'POS Receipt',
        subtitle: 'ACC-SINV-2026-0001',
        metadata: <AppReceiptMetaRow>[
          AppReceiptMetaRow(label: 'Customer', value: 'Walk In'),
        ],
        items: <AppReceiptItemRow>[
          AppReceiptItemRow(
            title: 'Coffee Mix',
            quantityLabel: 'Qty 2',
            amountLabel: 'MMK 12,000.00',
            subtitle: 'Unit Price: MMK 6,000.00',
          ),
        ],
        totals: <AppReceiptTotalRow>[
          AppReceiptTotalRow(
            label: 'Grand Total',
            value: 'MMK 12,000.00',
            emphasize: true,
          ),
        ],
        footerLines: <String>['Thank you'],
      );

      final Uint8List pdfBytes = await service.buildReceiptPdf(
        receipt: receipt,
        paperSize: ThermalPrinterPaperSize.mm58,
      );

      expect(pdfBytes, isNotEmpty);
      expect(String.fromCharCodes(pdfBytes.take(4)), '%PDF');
    });
  });
}
