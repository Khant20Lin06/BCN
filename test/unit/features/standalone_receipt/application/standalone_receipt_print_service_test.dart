import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:frappe_mobile_item_app/core/printing/app_receipt_form_input.dart';
import 'package:frappe_mobile_item_app/core/printing/app_receipt_models.dart';
import 'package:frappe_mobile_item_app/core/printing/esc_pos_text_receipt_service.dart';
import 'package:frappe_mobile_item_app/core/printing/printer_interface.dart';
import 'package:frappe_mobile_item_app/core/printing/thermal_printer_config.dart';
import 'package:frappe_mobile_item_app/core/printing/thermal_receipt_service.dart';
import 'package:frappe_mobile_item_app/core/printing/usb_printer_config.dart';
import 'package:frappe_mobile_item_app/core/printing/usb_receipt_service.dart';
import 'package:frappe_mobile_item_app/core/storage/secure_storage_service.dart';
import 'package:frappe_mobile_item_app/features/standalone_receipt/application/standalone_receipt_print_service.dart';

class _MockSecureStorageService extends Mock implements SecureStorageService {}

class _MockEscPosTextReceiptService extends Mock
    implements EscPosTextReceiptService {}

class _MockThermalReceiptService extends Mock
    implements ThermalReceiptService {}

class _MockUsbReceiptService extends Mock implements UsbReceiptService {}

void main() {
  const AppReceiptFormInput input = AppReceiptFormInput(
    title: 'POS Receipt',
    items: <AppReceiptFormItemInput>[
      AppReceiptFormItemInput(
        title: 'Coffee Mix',
        quantityLabel: 'Qty 1',
        amountLabel: 'MMK 1,000.00',
      ),
    ],
  );

  late _MockSecureStorageService storageService;
  late _MockEscPosTextReceiptService escPosTextReceiptService;
  late _MockThermalReceiptService thermalReceiptService;
  late _MockUsbReceiptService usbReceiptService;
  late StandaloneReceiptPrintService service;

  setUpAll(() {
    registerFallbackValue(const AppReceiptDocument(title: 'Fallback Receipt'));
    registerFallbackValue(ThermalPrinterPaperSize.mm58);
    registerFallbackValue(EscPosReceiptLayout.standard);
    registerFallbackValue(<int>[]);
  });

  setUp(() {
    storageService = _MockSecureStorageService();
    escPosTextReceiptService = _MockEscPosTextReceiptService();
    thermalReceiptService = _MockThermalReceiptService();
    usbReceiptService = _MockUsbReceiptService();
    when(
      () => storageService.getPreferredEscPosImageFallbackEnabled(),
    ).thenAnswer((_) async => true);
    when(
      () => storageService.getMyanmarFontScale(),
    ).thenAnswer((_) async => null);
    when(
      () => storageService.getLatinFontScale(),
    ).thenAnswer((_) async => null);
    service = StandaloneReceiptPrintService(
      storageService: storageService,
      escPosTextReceiptService: escPosTextReceiptService,
      thermalReceiptService: thermalReceiptService,
      usbReceiptService: usbReceiptService,
    );
  });

  group('StandaloneReceiptPrintService', () {
    test(
      'prints through the saved Bluetooth printer using standalone receipt bytes',
      () async {
        const ThermalPrinterConfig printer = ThermalPrinterConfig(
          name: 'BT-58',
          macAddress: '11:22:33:44',
          paperSize: ThermalPrinterPaperSize.mm58,
        );
        const List<int> bytes = <int>[1, 2, 3];

        when(
          () => storageService.getPreferredPrinterInterface(),
        ).thenAnswer((_) async => PrinterInterface.bluetooth);
        when(
          () => thermalReceiptService.getSavedPrinter(),
        ).thenAnswer((_) async => printer);
        when(
          () => escPosTextReceiptService.buildReceiptBytes(
            receipt: any(named: 'receipt'),
            paperSize: printer.paperSize,
            layout: EscPosReceiptLayout.standaloneForm,
            useImageFallback: true,
            myanmarFontScale: 1.0,
            latinFontScale: 1.0,
          ),
        ).thenAnswer((_) async => bytes);
        when(
          () => thermalReceiptService.warmConnection(printer: printer),
        ).thenAnswer((_) async => null);
        when(
          () => thermalReceiptService.printEscPosBytes(
            bytes: bytes,
            printer: printer,
          ),
        ).thenAnswer((_) async => null);

        final StandaloneReceiptPrintResult result = await service.printReceipt(
          input,
        );

        expect(result.isSuccess, isTrue);
        expect(result.message, 'Receipt sent to ${printer.displayName}.');
        verify(
          () => escPosTextReceiptService.buildReceiptBytes(
            receipt: any(named: 'receipt'),
            paperSize: printer.paperSize,
            layout: EscPosReceiptLayout.standaloneForm,
            useImageFallback: true,
            myanmarFontScale: 1.0,
            latinFontScale: 1.0,
          ),
        ).called(1);
        verify(
          () => thermalReceiptService.warmConnection(printer: printer),
        ).called(1);
        verify(
          () => thermalReceiptService.printEscPosBytes(
            bytes: bytes,
            printer: printer,
          ),
        ).called(1);
        verifyNever(() => usbReceiptService.getSavedPrinter());
      },
    );

    test(
      'returns setup guidance when the saved USB printer is missing',
      () async {
        when(
          () => storageService.getPreferredPrinterInterface(),
        ).thenAnswer((_) async => PrinterInterface.usb);
        when(
          () => usbReceiptService.getSavedPrinter(),
        ).thenAnswer((_) async => null);

        final StandaloneReceiptPrintResult result = await service.printReceipt(
          input,
        );

        expect(result.isSuccess, isFalse);
        expect(result.needsPrinterSetup, isTrue);
        expect(
          result.message,
          'Open Printer Setup and choose a USB printer before printing.',
        );
        verifyNever(
          () => escPosTextReceiptService.buildReceiptBytes(
            receipt: any(named: 'receipt'),
            paperSize: any(named: 'paperSize'),
            layout: any(named: 'layout'),
          ),
        );
      },
    );

    test('reports the configured USB printer status', () async {
      const UsbPrinterConfig printer = UsbPrinterConfig(
        name: 'USB Counter',
        vendorId: '1000',
        productId: '2000',
        paperSize: ThermalPrinterPaperSize.mm80,
      );

      when(
        () => storageService.getPreferredPrinterInterface(),
      ).thenAnswer((_) async => PrinterInterface.usb);
      when(
        () => usbReceiptService.getSavedPrinter(),
      ).thenAnswer((_) async => printer);

      final StandaloneReceiptPrinterStatus status = await service
          .getPrinterStatus();

      expect(status.interface, PrinterInterface.usb);
      expect(status.isConfigured, isTrue);
      expect(status.printerName, printer.displayName);
      expect(status.paperSize, printer.paperSize);
    });
  });
}
