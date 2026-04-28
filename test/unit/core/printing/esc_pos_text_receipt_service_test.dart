import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:frappe_mobile_item_app/core/printing/app_receipt_models.dart';
import 'package:frappe_mobile_item_app/core/printing/esc_pos_text_receipt_service.dart';
import 'package:frappe_mobile_item_app/core/printing/thermal_printer_config.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('EscPosTextReceiptService', () {
    test('builds ESC/POS bytes for a standard ASCII receipt', () async {
      final EscPosTextReceiptService service = EscPosTextReceiptService(
        lineImageRenderer:
            ({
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
        lineImageRenderer:
            ({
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

    test('skips image rendering when image fallback is disabled', () async {
      int renderedLineCount = 0;
      final EscPosTextReceiptService service = EscPosTextReceiptService(
        lineImageRenderer:
            ({
              required String text,
              required ThermalPrinterPaperSize paperSize,
              required align,
              required bool bold,
              required double fontSize,
            }) async {
              renderedLineCount += 1;
              return img.Image(width: 64, height: 16);
            },
      );

      const AppReceiptDocument receipt = AppReceiptDocument(
        title: 'POS Receipt',
        subtitle: 'မြန်မာစာ',
        items: <AppReceiptItemRow>[
          AppReceiptItemRow(
            title: 'ကော်ဖီ',
            quantityLabel: 'Qty 1',
            amountLabel: 'MMK 2,000.00',
          ),
        ],
      );

      final List<int> bytes = await service.buildReceiptBytes(
        receipt: receipt,
        paperSize: ThermalPrinterPaperSize.mm58,
        useImageFallback: false,
      );

      expect(bytes, isNotEmpty);
      expect(renderedLineCount, 0);
    });

    test(
      'builds ESC/POS bytes for the standalone form layout with detail lines',
      () async {
        final EscPosTextReceiptService service = EscPosTextReceiptService(
          lineImageRenderer:
              ({
                required String text,
                required ThermalPrinterPaperSize paperSize,
                required align,
                required bool bold,
                required double fontSize,
              }) async => img.Image(width: 64, height: 16),
        );

        const AppReceiptDocument receipt = AppReceiptDocument(
          title: 'POS Receipt',
          subtitle: 'ACC-SINV-0002',
          metadata: <AppReceiptMetaRow>[
            AppReceiptMetaRow(label: 'Customer', value: 'Walk In'),
            AppReceiptMetaRow(label: 'Outstanding', value: 'MMK 1,500.00'),
          ],
          items: <AppReceiptItemRow>[
            AppReceiptItemRow(
              title: 'Coffee Mix',
              quantityLabel: 'Qty 2 Nos',
              amountLabel: 'MMK 12,000.00',
              subtitle: 'Unit MMK 6,000.00',
              detailLines: <String>[
                'Batch BATCH-001',
                'Serial SN-001',
                'Expiry 05/04/2028',
              ],
            ),
          ],
          totals: <AppReceiptTotalRow>[
            AppReceiptTotalRow(label: 'Grand Total', value: 'MMK 12,000.00'),
          ],
          footerLines: <String>['Thank you'],
        );

        final List<int> bytes = await service.buildReceiptBytes(
          receipt: receipt,
          paperSize: ThermalPrinterPaperSize.mm58,
          layout: EscPosReceiptLayout.standaloneForm,
        );

        expect(bytes, isNotEmpty);
      },
    );
  });
}
