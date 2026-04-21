import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pdf/widgets.dart' as pw;

import 'package:frappe_mobile_item_app/core/printing/app_receipt_models.dart';
import 'package:frappe_mobile_item_app/core/printing/esc_pos_text_receipt_service.dart';
import 'package:frappe_mobile_item_app/core/printing/thermal_printer_config.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('EscPosTextReceiptService', () {
    test('builds ESC/POS bytes for a standard ASCII receipt', () async {
      final EscPosTextReceiptService service = EscPosTextReceiptService(
        loadRegularFont: () async => pw.Font.helvetica(),
        loadBoldFont: () async => pw.Font.helveticaBold(),
        lineImageRenderer: ({
          required String text,
          required ThermalPrinterPaperSize paperSize,
          required align,
          required bool bold,
          required double fontSize,
        }) async => img.Image(width: 64, height: 16),
      );

      const AppReceiptDocument receipt = AppReceiptDocument(
        title: 'POS Receipt',
        subtitle: 'ACC-SINV-0001',
        metadata: <AppReceiptMetaRow>[
          AppReceiptMetaRow(label: 'Customer', value: 'Walk In'),
        ],
        items: <AppReceiptItemRow>[
          AppReceiptItemRow(
            title: 'Coffee Mix',
            quantityLabel: 'Qty 2 Nos',
            amountLabel: 'MMK 12,000.00',
            subtitle: 'Unit MMK 6,000.00',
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

      final List<int> bytes = await service.buildReceiptBytes(
        receipt: receipt,
        paperSize: ThermalPrinterPaperSize.mm58,
      );

      expect(bytes, isNotEmpty);
    });

    test('builds ESC/POS bytes when a line needs image fallback', () async {
      final EscPosTextReceiptService service = EscPosTextReceiptService(
        loadRegularFont: () async => pw.Font.helvetica(),
        loadBoldFont: () async => pw.Font.helveticaBold(),
        lineImageRenderer: ({
          required String text,
          required ThermalPrinterPaperSize paperSize,
          required align,
          required bool bold,
          required double fontSize,
        }) async => img.Image(width: 64, height: 16),
      );

      const AppReceiptDocument receipt = AppReceiptDocument(
        title: 'POS Receipt',
        subtitle: 'Café Special',
        items: <AppReceiptItemRow>[
          AppReceiptItemRow(
            title: 'Café Mix',
            quantityLabel: 'Qty 1',
            amountLabel: 'MMK 2,000.00',
          ),
        ],
      );

      final List<int> bytes = await service.buildReceiptBytes(
        receipt: receipt,
        paperSize: ThermalPrinterPaperSize.mm58,
      );

      expect(bytes, isNotEmpty);
    });
  });
}
