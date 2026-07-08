import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frappe_mobile_item_app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:frappe_mobile_item_app/core/printing/app_receipt_models.dart';
import 'package:frappe_mobile_item_app/core/printing/esc_pos_text_receipt_service.dart';
import 'package:frappe_mobile_item_app/core/printing/printer_interface.dart';
import 'package:frappe_mobile_item_app/core/printing/printing_option_sheets.dart';
import 'package:frappe_mobile_item_app/core/printing/sales_invoice_pdf_service.dart';
import 'package:frappe_mobile_item_app/core/printing/thermal_printer_config.dart';
import 'package:frappe_mobile_item_app/core/printing/thermal_printer_device.dart';
import 'package:frappe_mobile_item_app/core/printing/thermal_receipt_service.dart';
import 'package:frappe_mobile_item_app/core/printing/usb_printer_config.dart';
import 'package:frappe_mobile_item_app/core/printing/usb_printer_device.dart';
import 'package:frappe_mobile_item_app/core/printing/usb_receipt_service.dart';
import 'package:frappe_mobile_item_app/core/printing/wifi_printer_config.dart';
import 'package:frappe_mobile_item_app/core/printing/wifi_receipt_service.dart';
import 'package:frappe_mobile_item_app/core/printing/widgets/thermal_printer_picker_sheet.dart';
import 'package:frappe_mobile_item_app/core/storage/secure_storage_service.dart';
import 'package:frappe_mobile_item_app/features/sales_invoices/domain/entities/sales_invoice_entity.dart';
import 'package:frappe_mobile_item_app/features/sales_invoices/presentation/controllers/print_action_coordinator.dart';
import 'package:frappe_mobile_item_app/features/sales_invoices/presentation/controllers/sales_invoices_controller.dart';

class _MockSalesInvoicePdfService extends Mock
    implements SalesInvoicePdfService {}

class _MockEscPosTextReceiptService extends Mock
    implements EscPosTextReceiptService {}

class _MockThermalReceiptService extends Mock
    implements ThermalReceiptService {}

class _MockUsbReceiptService extends Mock implements UsbReceiptService {}

class _MockWifiReceiptService extends Mock implements WifiReceiptService {}

class _MockSalesInvoicesController extends Mock
    implements SalesInvoicesController {}

class _MockSecureStorageService extends Mock implements SecureStorageService {}

class _FakeSalesInvoiceEntity extends Fake implements SalesInvoiceEntity {}

class _FakeThermalPrinterConfig extends Fake implements ThermalPrinterConfig {}

class _FakeUsbPrinterConfig extends Fake implements UsbPrinterConfig {}

class _FakeAppReceiptDocument extends Fake implements AppReceiptDocument {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockSalesInvoicePdfService printService;
  late _MockEscPosTextReceiptService escPosTextReceiptService;
  late _MockThermalReceiptService thermalReceiptService;
  late _MockUsbReceiptService usbReceiptService;
  late _MockWifiReceiptService wifiReceiptService;
  late _MockSalesInvoicesController salesInvoicesController;
  late _MockSecureStorageService storageService;

  setUpAll(() {
    registerFallbackValue(_FakeSalesInvoiceEntity());
    registerFallbackValue(_FakeThermalPrinterConfig());
    registerFallbackValue(_FakeUsbPrinterConfig());
    registerFallbackValue(_FakeAppReceiptDocument());
    registerFallbackValue(ThermalPrinterPaperSize.mm58);
    registerFallbackValue(EscPosReceiptLayout.standard);
    registerFallbackValue(Uint8List(0));
  });

  setUp(() {
    printService = _MockSalesInvoicePdfService();
    escPosTextReceiptService = _MockEscPosTextReceiptService();
    thermalReceiptService = _MockThermalReceiptService();
    usbReceiptService = _MockUsbReceiptService();
    wifiReceiptService = _MockWifiReceiptService();
    salesInvoicesController = _MockSalesInvoicesController();
    storageService = _MockSecureStorageService();
    when(
      () => wifiReceiptService.getSavedPrinter(),
    ).thenAnswer((_) async => null);
    when(
      () => storageService.getPreferredEscPosImageFallbackEnabled(),
    ).thenAnswer((_) async => true);
    when(
      () => storageService.getMyanmarFontScale(),
    ).thenAnswer((_) async => 1.0);
    when(
      () => storageService.getLatinFontScale(),
    ).thenAnswer((_) async => 1.0);
  });

  Future<BuildContext> pumpHost(WidgetTester tester) async {
    late BuildContext context;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (BuildContext innerContext) {
              context = innerContext;
              return const Scaffold(body: SizedBox.expand());
            },
          ),
        ),
      ),
    );
    return context;
  }

  SalesInvoiceEntity buildInvoice({
    String id = 'ACC-SINV-2026-0001',
    String customer = 'CUST-0001',
  }) {
    return SalesInvoiceEntity(
      id: id,
      docstatus: 1,
      customer: customer,
      postingDate: DateTime(2026, 3, 28),
      currency: 'MMK',
      priceList: 'Standard Selling',
      sourceWarehouse: 'Stores - BT',
      updateStock: true,
      isPos: true,
      paymentMode: 'Cash',
      paymentAmount: 3500,
      grandTotal: 3500,
      status: 'Paid',
      isReturn: false,
      items: const <SalesInvoiceLineEntity>[
        SalesInvoiceLineEntity(itemCode: 'ITEM-001', qty: 1, rate: 3500),
      ],
    );
  }

  group('PrintActionCoordinator', () {
    testWidgets(
      'routes print A4 action and passes saved-printer flags to the option sheet',
      (WidgetTester tester) async {
        final BuildContext context = await pumpHost(tester);
        final SalesInvoiceEntity invoice = buildInvoice();
        const ThermalPrinterConfig savedThermalPrinter = ThermalPrinterConfig(
          name: 'BT Printer',
          macAddress: 'AA:BB:CC:DD',
        );
        const UsbPrinterConfig savedUsbPrinter = UsbPrinterConfig(
          name: 'USB Printer',
          vendorId: '1234',
          productId: '5678',
        );
        bool? capturedHasSavedThermalPrinter;
        bool? capturedHasSavedUsbPrinter;
        const ServerPrintFormatOption selectedFormat = ServerPrintFormatOption(
          label: 'A4 Blue',
          serverValue: 'A4 Blue',
        );

        when(
          () => thermalReceiptService.getSavedPrinter(),
        ).thenAnswer((_) async => savedThermalPrinter);
        when(
          () => usbReceiptService.getSavedPrinter(),
        ).thenAnswer((_) async => savedUsbPrinter);
        when(() => printService.fetchServerPrintFormats()).thenAnswer(
          (_) async => <ServerPrintFormatOption>[
            const ServerPrintFormatOption.standard(),
            selectedFormat,
          ],
        );
        when(
          () => printService.printServerPdf(
            invoice,
            printFormat: selectedFormat.serverValue,
          ),
        ).thenAnswer((_) async => null);

        final PrintActionCoordinator coordinator = PrintActionCoordinator(
          printService: printService,
          thermalReceiptService: thermalReceiptService,
          usbReceiptService: usbReceiptService,
          wifiReceiptService: wifiReceiptService,
          salesInvoicesController: salesInvoicesController,
          selectPrintOption:
              (
                BuildContext _, {
                required bool hasSavedThermalPrinter,
                required bool hasSavedUsbPrinter,
                bool hasSavedWifiPrinter = false,
              }) async {
                capturedHasSavedThermalPrinter = hasSavedThermalPrinter;
                capturedHasSavedUsbPrinter = hasSavedUsbPrinter;
                return SalesInvoicePrintOption.printA4Pdf;
              },
          selectServerPrintFormat:
              (
                BuildContext _, {
                required List<ServerPrintFormatOption> printFormats,
                String title = 'Choose Print Format',
                String description =
                    'Use a server print format for this sales invoice.',
                String? selectedServerValue,
              }) async => selectedFormat,
        );

        await coordinator.showPrintActions(context, invoice: invoice);

        expect(capturedHasSavedThermalPrinter, isTrue);
        expect(capturedHasSavedUsbPrinter, isTrue);
        verify(() => printService.fetchServerPrintFormats()).called(1);
        verify(
          () => printService.printServerPdf(
            invoice,
            printFormat: selectedFormat.serverValue,
          ),
        ).called(1);
        verify(
          () => printService.clearCachedPdf(invoiceId: invoice.id),
        ).called(1);
      },
    );

    testWidgets(
      'thermal receipt flow saves printer, asks for a server format, and prints server PDF receipt',
      (WidgetTester tester) async {
        final BuildContext context = await pumpHost(tester);
        final SalesInvoiceEntity invoice = buildInvoice();
        final Uint8List pdfBytes = Uint8List.fromList(<int>[1, 2, 3]);
        const ThermalPrinterConfig selectedPrinter = ThermalPrinterConfig(
          name: 'Thermal-1',
          macAddress: '11:22:33:44',
          paperSize: ThermalPrinterPaperSize.mm80,
        );
        const ServerPrintFormatOption selectedFormat = ServerPrintFormatOption(
          label: 'POS Receipt 58',
          serverValue: 'POS Receipt 58',
        );

        when(
          () => thermalReceiptService.getSavedPrinter(),
        ).thenAnswer((_) async => null);
        when(
          () => usbReceiptService.getSavedPrinter(),
        ).thenAnswer((_) async => null);
        when(
          () => thermalReceiptService.warmConnection(printer: selectedPrinter),
        ).thenAnswer((_) async => null);
        when(() => printService.fetchServerPrintFormats()).thenAnswer(
          (_) async => <ServerPrintFormatOption>[
            const ServerPrintFormatOption.standard(),
            selectedFormat,
          ],
        );
        when(
          () => thermalReceiptService.getPreferredPrintFormat(),
        ).thenAnswer((_) async => null);
        when(
          () => thermalReceiptService.savePreferredPrintFormat(
            selectedFormat.serverValue,
          ),
        ).thenAnswer((_) async {});
        when(
          () => thermalReceiptService.savePreferredPrinter(selectedPrinter),
        ).thenAnswer((_) async {});
        when(
          () => printService.fetchServerPdfBytes(
            invoice,
            printFormat: selectedFormat.serverValue,
          ),
        ).thenAnswer((_) async => pdfBytes);
        when(
          () => thermalReceiptService.printPdfReceipt(
            pdfBytes: pdfBytes,
            printer: selectedPrinter,
          ),
        ).thenAnswer((_) async => null);

        final PrintActionCoordinator coordinator = PrintActionCoordinator(
          printService: printService,
          thermalReceiptService: thermalReceiptService,
          usbReceiptService: usbReceiptService,
          wifiReceiptService: wifiReceiptService,
          salesInvoicesController: salesInvoicesController,
          selectPrintOption:
              (
                BuildContext _, {
                required bool hasSavedThermalPrinter,
                required bool hasSavedUsbPrinter,
                bool hasSavedWifiPrinter = false,
              }) async => SalesInvoicePrintOption.thermalReceipt,
          selectThermalPrinter:
              (
                BuildContext _, {
                required List<ThermalPrinterDevice> printers,
                ThermalPrinterConfig? savedPrinter,
                String? helperMessage,
                Future<bool> Function(ThermalPrinterDevice printer)? onPair,
                Future<ThermalPrinterPickerRefreshResult> Function()?
                onRefreshPrinters,
                bool autoRefresh = false,
              }) async => selectedPrinter,
          selectServerPrintFormat:
              (
                BuildContext _, {
                required List<ServerPrintFormatOption> printFormats,
                String title = 'Choose Print Format',
                String description =
                    'Use a server print format for this sales invoice.',
                String? selectedServerValue,
              }) async => selectedFormat,
        );

        await coordinator.showPrintActions(context, invoice: invoice);

        verify(
          () => thermalReceiptService.savePreferredPrinter(selectedPrinter),
        ).called(1);
        verify(() => printService.fetchServerPrintFormats()).called(1);
        verify(
          () => thermalReceiptService.savePreferredPrintFormat(
            selectedFormat.serverValue,
          ),
        ).called(1);
        verify(
          () => printService.fetchServerPdfBytes(
            invoice,
            printFormat: selectedFormat.serverValue,
          ),
        ).called(1);
        verify(
          () => thermalReceiptService.printPdfReceipt(
            pdfBytes: pdfBytes,
            printer: selectedPrinter,
          ),
        ).called(1);
        verify(
          () => printService.clearCachedPdf(invoiceId: invoice.id),
        ).called(1);
      },
    );

    testWidgets(
      'standard thermal format prints native ESC/POS bytes instead of server PDF',
      (WidgetTester tester) async {
        final BuildContext context = await pumpHost(tester);
        final SalesInvoiceEntity invoice = buildInvoice();
        final List<int> escPosBytes = <int>[9, 8, 7];
        const ThermalPrinterConfig selectedPrinter = ThermalPrinterConfig(
          name: 'Thermal-Standard',
          macAddress: '33:44:55:66',
          paperSize: ThermalPrinterPaperSize.mm80,
        );

        when(
          () => thermalReceiptService.getSavedPrinter(),
        ).thenAnswer((_) async => selectedPrinter);
        when(
          () => usbReceiptService.getSavedPrinter(),
        ).thenAnswer((_) async => null);
        when(
          () => thermalReceiptService.warmConnection(printer: selectedPrinter),
        ).thenAnswer((_) async => null);
        when(() => printService.fetchServerPrintFormats()).thenAnswer(
          (_) async => <ServerPrintFormatOption>[
            const ServerPrintFormatOption.standard(),
          ],
        );
        when(
          () => thermalReceiptService.getPreferredPrintFormat(),
        ).thenAnswer((_) async => null);
        when(
          () => thermalReceiptService.savePreferredPrintFormat('__standard__'),
        ).thenAnswer((_) async {});
        when(
          () => escPosTextReceiptService.buildReceiptBytes(
            receipt: any(named: 'receipt'),
            paperSize: selectedPrinter.paperSize,
            layout: EscPosReceiptLayout.standaloneForm,
            useImageFallback: true,
          ),
        ).thenAnswer((_) async => escPosBytes);
        when(
          () => thermalReceiptService.printEscPosBytes(
            bytes: escPosBytes,
            printer: selectedPrinter,
          ),
        ).thenAnswer((_) async => null);

        final PrintActionCoordinator coordinator = PrintActionCoordinator(
          printService: printService,
          escPosTextReceiptService: escPosTextReceiptService,
          thermalReceiptService: thermalReceiptService,
          usbReceiptService: usbReceiptService,
          wifiReceiptService: wifiReceiptService,
          salesInvoicesController: salesInvoicesController,
          loadRetailPrintFooter: () async => 'Thank you\nVisit again',
          selectPrintOption:
              (
                BuildContext _, {
                required bool hasSavedThermalPrinter,
                required bool hasSavedUsbPrinter,
                bool hasSavedWifiPrinter = false,
              }) async => SalesInvoicePrintOption.thermalReceipt,
          selectServerPrintFormat:
              (
                BuildContext _, {
                required List<ServerPrintFormatOption> printFormats,
                String title = 'Choose Print Format',
                String description =
                    'Use a server print format for this sales invoice.',
                String? selectedServerValue,
              }) async => const ServerPrintFormatOption.standard(),
        );

        await coordinator.showPrintActions(context, invoice: invoice);

        final AppReceiptDocument capturedReceipt =
            verify(
                  () => escPosTextReceiptService.buildReceiptBytes(
                    receipt: captureAny(named: 'receipt'),
                    paperSize: selectedPrinter.paperSize,
                    layout: EscPosReceiptLayout.standaloneForm,
                    useImageFallback: true,
                  ),
                ).captured.single
                as AppReceiptDocument;

        verify(
          () => thermalReceiptService.savePreferredPrintFormat('__standard__'),
        ).called(1);
        expect(capturedReceipt.footerLines, const <String>[
          'Thank you',
          'Visit again',
        ]);
        verify(
          () => thermalReceiptService.printEscPosBytes(
            bytes: escPosBytes,
            printer: selectedPrinter,
          ),
        ).called(1);
        verifyNever(
          () => printService.fetchServerPdfBytes(
            any(),
            printFormat: any(named: 'printFormat'),
          ),
        );
      },
    );

    testWidgets('choose thermal printer saves printer without printing', (
      WidgetTester tester,
    ) async {
      final BuildContext context = await pumpHost(tester);
      final SalesInvoiceEntity invoice = buildInvoice();
      const ThermalPrinterConfig selectedPrinter = ThermalPrinterConfig(
        name: 'Thermal-2',
        macAddress: '22:33:44:55',
      );

      when(
        () => thermalReceiptService.getSavedPrinter(),
      ).thenAnswer((_) async => null);
      when(
        () => usbReceiptService.getSavedPrinter(),
      ).thenAnswer((_) async => null);
      when(
        () => thermalReceiptService.savePreferredPrinter(selectedPrinter),
      ).thenAnswer((_) async {});

      final PrintActionCoordinator coordinator = PrintActionCoordinator(
        printService: printService,
        thermalReceiptService: thermalReceiptService,
        usbReceiptService: usbReceiptService,
          wifiReceiptService: wifiReceiptService,
        salesInvoicesController: salesInvoicesController,
        selectPrintOption:
            (
              BuildContext _, {
              required bool hasSavedThermalPrinter,
              required bool hasSavedUsbPrinter,
                bool hasSavedWifiPrinter = false,
            }) async => SalesInvoicePrintOption.chooseThermalPrinter,
        selectThermalPrinter:
            (
              BuildContext _, {
              required List<ThermalPrinterDevice> printers,
              ThermalPrinterConfig? savedPrinter,
              String? helperMessage,
              Future<bool> Function(ThermalPrinterDevice printer)? onPair,
              Future<ThermalPrinterPickerRefreshResult> Function()?
              onRefreshPrinters,
              bool autoRefresh = false,
            }) async => selectedPrinter,
      );

      await coordinator.showPrintActions(context, invoice: invoice);

      verify(
        () => thermalReceiptService.savePreferredPrinter(selectedPrinter),
      ).called(1);
      verifyNever(
        () => printService.fetchServerPdfBytes(
          any(),
          printFormat: any(named: 'printFormat'),
        ),
      );
      verifyNever(
        () => thermalReceiptService.printPdfReceipt(
          pdfBytes: any(named: 'pdfBytes'),
          printer: any(named: 'printer'),
        ),
      );
    });

    testWidgets(
      'usb receipt flow chooses a printer, asks for a server format, and prints server PDF receipt',
      (WidgetTester tester) async {
        final BuildContext context = await pumpHost(tester);
        final SalesInvoiceEntity invoice = buildInvoice();
        final Uint8List pdfBytes = Uint8List.fromList(<int>[4, 5, 6]);
        const UsbPrinterConfig selectedPrinter = UsbPrinterConfig(
          name: 'USB Printer',
          vendorId: '4321',
          productId: '8765',
          address: 'USB-1',
          paperSize: ThermalPrinterPaperSize.mm58,
        );
        const ServerPrintFormatOption selectedFormat = ServerPrintFormatOption(
          label: 'Compact Receipt',
          serverValue: 'Compact Receipt',
        );

        when(
          () => thermalReceiptService.getSavedPrinter(),
        ).thenAnswer((_) async => null);
        when(
          () => usbReceiptService.getSavedPrinter(),
        ).thenAnswer((_) async => null);
        when(
          () => usbReceiptService.ensureUsbReady(),
        ).thenAnswer((_) async => null);
        when(
          () => usbReceiptService.discoverUsbPrinters(),
        ).thenAnswer((_) async => const <UsbPrinterDevice>[]);
        when(
          () => usbReceiptService.warmConnection(printer: selectedPrinter),
        ).thenAnswer((_) async => null);
        when(() => printService.fetchServerPrintFormats()).thenAnswer(
          (_) async => <ServerPrintFormatOption>[
            const ServerPrintFormatOption.standard(),
            selectedFormat,
          ],
        );
        when(
          () => usbReceiptService.getPreferredPrintFormat(),
        ).thenAnswer((_) async => null);
        when(
          () => usbReceiptService.savePreferredPrintFormat(
            selectedFormat.serverValue,
          ),
        ).thenAnswer((_) async {});
        when(
          () => usbReceiptService.savePreferredPrinter(selectedPrinter),
        ).thenAnswer((_) async {});
        when(
          () => printService.fetchServerPdfBytes(
            invoice,
            printFormat: selectedFormat.serverValue,
          ),
        ).thenAnswer((_) async => pdfBytes);
        when(
          () => usbReceiptService.printPdfReceipt(
            pdfBytes: pdfBytes,
            printer: selectedPrinter,
          ),
        ).thenAnswer((_) async => null);

        final PrintActionCoordinator coordinator = PrintActionCoordinator(
          printService: printService,
          thermalReceiptService: thermalReceiptService,
          usbReceiptService: usbReceiptService,
          wifiReceiptService: wifiReceiptService,
          salesInvoicesController: salesInvoicesController,
          selectPrintOption:
              (
                BuildContext _, {
                required bool hasSavedThermalPrinter,
                required bool hasSavedUsbPrinter,
                bool hasSavedWifiPrinter = false,
              }) async => SalesInvoicePrintOption.usbReceipt,
          selectUsbPrinter:
              (
                BuildContext _, {
                required List<UsbPrinterDevice> printers,
                UsbPrinterConfig? savedPrinter,
              }) async => selectedPrinter,
          selectServerPrintFormat:
              (
                BuildContext _, {
                required List<ServerPrintFormatOption> printFormats,
                String title = 'Choose Print Format',
                String description =
                    'Use a server print format for this sales invoice.',
                String? selectedServerValue,
              }) async => selectedFormat,
        );

        await coordinator.showPrintActions(context, invoice: invoice);

        verify(
          () => usbReceiptService.savePreferredPrinter(selectedPrinter),
        ).called(1);
        verify(() => printService.fetchServerPrintFormats()).called(1);
        verify(
          () => usbReceiptService.savePreferredPrintFormat(
            selectedFormat.serverValue,
          ),
        ).called(1);
        verify(
          () => printService.fetchServerPdfBytes(
            invoice,
            printFormat: selectedFormat.serverValue,
          ),
        ).called(1);
        verify(
          () => usbReceiptService.printPdfReceipt(
            pdfBytes: pdfBytes,
            printer: selectedPrinter,
          ),
        ).called(1);
        verify(
          () => printService.clearCachedPdf(invoiceId: invoice.id),
        ).called(1);
      },
    );

    testWidgets(
      'showPrintActionsForId loads invoice details before delegating to print flow',
      (WidgetTester tester) async {
        final BuildContext context = await pumpHost(tester);
        final SalesInvoiceEntity invoice = buildInvoice(
          id: 'ACC-SINV-2026-0099',
        );
        const ServerPrintFormatOption selectedFormat = ServerPrintFormatOption(
          label: 'Compact',
          serverValue: 'Compact',
        );

        when(
          () => salesInvoicesController.getSalesInvoiceDetail(
            'ACC-SINV-2026-0099',
          ),
        ).thenAnswer((_) async => invoice);
        when(
          () => thermalReceiptService.getSavedPrinter(),
        ).thenAnswer((_) async => null);
        when(
          () => usbReceiptService.getSavedPrinter(),
        ).thenAnswer((_) async => null);
        when(
          () => printService.fetchServerPrintFormats(),
        ).thenAnswer((_) async => <ServerPrintFormatOption>[selectedFormat]);
        when(
          () => printService.shareServerPdf(
            invoice,
            printFormat: selectedFormat.serverValue,
          ),
        ).thenAnswer((_) async => null);

        final PrintActionCoordinator coordinator = PrintActionCoordinator(
          printService: printService,
          thermalReceiptService: thermalReceiptService,
          usbReceiptService: usbReceiptService,
          wifiReceiptService: wifiReceiptService,
          salesInvoicesController: salesInvoicesController,
          selectPrintOption:
              (
                BuildContext _, {
                required bool hasSavedThermalPrinter,
                required bool hasSavedUsbPrinter,
                bool hasSavedWifiPrinter = false,
              }) async => SalesInvoicePrintOption.sharePdf,
          selectServerPrintFormat:
              (
                BuildContext _, {
                required List<ServerPrintFormatOption> printFormats,
                String title = 'Choose Print Format',
                String description =
                    'Use a server print format for this sales invoice.',
                String? selectedServerValue,
              }) async => selectedFormat,
        );

        await coordinator.showPrintActionsForId(
          context,
          salesInvoiceId: 'ACC-SINV-2026-0099',
        );
        await tester.pumpAndSettle();

        verify(
          () => salesInvoicesController.getSalesInvoiceDetail(
            'ACC-SINV-2026-0099',
          ),
        ).called(1);
        verify(
          () => printService.shareServerPdf(
            invoice,
            printFormat: selectedFormat.serverValue,
          ),
        ).called(1);
      },
    );

    testWidgets(
      'saved 58 mm setup prefers POS Receipt over dense server formats',
      (WidgetTester tester) async {
        final BuildContext context = await pumpHost(tester);
        final SalesInvoiceEntity invoice = buildInvoice(
          id: 'ACC-SINV-2026-0371',
        );
        final Uint8List pdfBytes = Uint8List.fromList(<int>[1, 4, 7]);
        const ThermalPrinterConfig savedPrinter = ThermalPrinterConfig(
          name: 'BT Printer',
          macAddress: 'AA:BB:CC:DD',
          paperSize: ThermalPrinterPaperSize.mm58,
        );
        const ServerPrintFormatOption posReceiptFormat =
            ServerPrintFormatOption(
              label: 'POS Receipt',
              serverValue: 'POS Receipt',
            );
        const ServerPrintFormatOption denseFormat = ServerPrintFormatOption(
          label: 'Sales Invoice Print',
          serverValue: 'Sales Invoice Print',
        );

        when(
          () => storageService.getPreferredPrinterInterface(),
        ).thenAnswer((_) async => PrinterInterface.bluetooth);
        when(
          () => thermalReceiptService.getSavedPrinter(),
        ).thenAnswer((_) async => savedPrinter);
        when(
          () => usbReceiptService.getSavedPrinter(),
        ).thenAnswer((_) async => null);
        when(
          () => thermalReceiptService.warmConnection(printer: savedPrinter),
        ).thenAnswer((_) async => null);
        when(
          () => thermalReceiptService.getPreferredPrintFormat(),
        ).thenAnswer((_) async => 'Sales Invoice Print');
        when(() => printService.fetchServerPrintFormats()).thenAnswer(
          (_) async => <ServerPrintFormatOption>[
            const ServerPrintFormatOption.standard(),
            posReceiptFormat,
            denseFormat,
          ],
        );
        when(
          () => printService.fetchServerPdfBytes(
            invoice,
            printFormat: 'POS Receipt',
          ),
        ).thenAnswer((_) async => pdfBytes);
        when(
          () => thermalReceiptService.printPdfReceipt(
            pdfBytes: pdfBytes,
            printer: savedPrinter,
          ),
        ).thenAnswer((_) async => null);

        final PrintActionCoordinator coordinator = PrintActionCoordinator(
          printService: printService,
          thermalReceiptService: thermalReceiptService,
          usbReceiptService: usbReceiptService,
          wifiReceiptService: wifiReceiptService,
          salesInvoicesController: salesInvoicesController,
          storageService: storageService,
        );

        await coordinator.printWithSavedSetup(context, invoice: invoice);

        verify(
          () => printService.fetchServerPdfBytes(
            invoice,
            printFormat: 'POS Receipt',
          ),
        ).called(1);
        verify(
          () => thermalReceiptService.printPdfReceipt(
            pdfBytes: pdfBytes,
            printer: savedPrinter,
          ),
        ).called(1);
        verify(
          () => printService.clearCachedPdf(invoiceId: invoice.id),
        ).called(1);
      },
    );

    testWidgets(
      'saved Standard setup uses native ESC/POS bytes and skips server rendering',
      (WidgetTester tester) async {
        final BuildContext context = await pumpHost(tester);
        final SalesInvoiceEntity invoice = buildInvoice(
          id: 'ACC-SINV-2026-0440',
        );
        final List<int> escPosBytes = <int>[5, 5, 5];
        const ThermalPrinterConfig savedPrinter = ThermalPrinterConfig(
          name: 'BT Native',
          macAddress: '00:11:22:33',
          paperSize: ThermalPrinterPaperSize.mm58,
        );

        when(
          () => storageService.getPreferredPrinterInterface(),
        ).thenAnswer((_) async => PrinterInterface.bluetooth);
        when(
          () => thermalReceiptService.getSavedPrinter(),
        ).thenAnswer((_) async => savedPrinter);
        when(
          () => usbReceiptService.getSavedPrinter(),
        ).thenAnswer((_) async => null);
        when(
          () => thermalReceiptService.getPreferredPrintFormat(),
        ).thenAnswer((_) async => '__standard__');
        when(
          () => thermalReceiptService.warmConnection(printer: savedPrinter),
        ).thenAnswer((_) async => null);
        when(
          () => escPosTextReceiptService.buildReceiptBytes(
            receipt: any(named: 'receipt'),
            paperSize: savedPrinter.paperSize,
            layout: EscPosReceiptLayout.standaloneForm,
            useImageFallback: true,
          ),
        ).thenAnswer((_) async => escPosBytes);
        when(
          () => thermalReceiptService.printEscPosBytes(
            bytes: escPosBytes,
            printer: savedPrinter,
          ),
        ).thenAnswer((_) async => null);

        final PrintActionCoordinator coordinator = PrintActionCoordinator(
          printService: printService,
          escPosTextReceiptService: escPosTextReceiptService,
          thermalReceiptService: thermalReceiptService,
          usbReceiptService: usbReceiptService,
          wifiReceiptService: wifiReceiptService,
          salesInvoicesController: salesInvoicesController,
          storageService: storageService,
        );

        await coordinator.printWithSavedSetup(context, invoice: invoice);

        verify(
          () => escPosTextReceiptService.buildReceiptBytes(
            receipt: any(named: 'receipt'),
            paperSize: savedPrinter.paperSize,
            layout: EscPosReceiptLayout.standaloneForm,
            useImageFallback: true,
          ),
        ).called(1);
        verify(
          () => thermalReceiptService.printEscPosBytes(
            bytes: escPosBytes,
            printer: savedPrinter,
          ),
        ).called(1);
        verifyNever(() => printService.fetchServerPrintFormats());
        verifyNever(
          () => printService.fetchServerPdfBytes(
            any(),
            printFormat: any(named: 'printFormat'),
          ),
        );
      },
    );

    testWidgets(
      'prepareSavedSetup primes server PDF and warms the saved printer in the background',
      (WidgetTester tester) async {
        final BuildContext context = await pumpHost(tester);
        final SalesInvoiceEntity invoice = buildInvoice(
          id: 'ACC-SINV-2026-0600',
        );
        const ThermalPrinterConfig savedPrinter = ThermalPrinterConfig(
          name: 'BT Warm',
          macAddress: '44:55:66:77',
          paperSize: ThermalPrinterPaperSize.mm58,
        );
        const ServerPrintFormatOption posReceipt = ServerPrintFormatOption(
          label: 'POS Receipt',
          serverValue: 'POS Receipt',
        );

        when(
          () => storageService.getPreferredPrinterInterface(),
        ).thenAnswer((_) async => PrinterInterface.bluetooth);
        when(
          () => thermalReceiptService.getSavedPrinter(),
        ).thenAnswer((_) async => savedPrinter);
        when(
          () => usbReceiptService.getSavedPrinter(),
        ).thenAnswer((_) async => null);
        when(
          () => thermalReceiptService.getPreferredPrintFormat(),
        ).thenAnswer((_) async => null);
        when(() => printService.fetchServerPrintFormats()).thenAnswer(
          (_) async => <ServerPrintFormatOption>[
            const ServerPrintFormatOption.standard(),
            posReceipt,
          ],
        );
        when(
          () => thermalReceiptService.warmConnection(printer: savedPrinter),
        ).thenAnswer((_) async => null);
        when(
          () => printService.fetchServerPdfBytes(
            invoice,
            printFormat: posReceipt.serverValue,
          ),
        ).thenAnswer((_) async => Uint8List.fromList(<int>[1, 2, 3]));

        final PrintActionCoordinator coordinator = PrintActionCoordinator(
          printService: printService,
          thermalReceiptService: thermalReceiptService,
          usbReceiptService: usbReceiptService,
          wifiReceiptService: wifiReceiptService,
          salesInvoicesController: salesInvoicesController,
          storageService: storageService,
        );

        await coordinator.prepareSavedSetup(context, invoice: invoice);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 10));

        verify(
          () => thermalReceiptService.warmConnection(printer: savedPrinter),
        ).called(1);
        verify(
          () => printService.fetchServerPdfBytes(
            invoice,
            printFormat: posReceipt.serverValue,
          ),
        ).called(1);
      },
    );

    testWidgets(
      'prepareSavedSetup primes native receipt bytes for saved Standard setup',
      (WidgetTester tester) async {
        final BuildContext context = await pumpHost(tester);
        final SalesInvoiceEntity invoice = buildInvoice(
          id: 'ACC-SINV-2026-0610',
        );
        const ThermalPrinterConfig savedPrinter = ThermalPrinterConfig(
          name: 'BT Standard Warm',
          macAddress: '12:34:56:78',
          paperSize: ThermalPrinterPaperSize.mm80,
        );

        when(
          () => storageService.getPreferredPrinterInterface(),
        ).thenAnswer((_) async => PrinterInterface.bluetooth);
        when(
          () => thermalReceiptService.getSavedPrinter(),
        ).thenAnswer((_) async => savedPrinter);
        when(
          () => usbReceiptService.getSavedPrinter(),
        ).thenAnswer((_) async => null);
        when(
          () => thermalReceiptService.getPreferredPrintFormat(),
        ).thenAnswer((_) async => '__standard__');
        when(
          () => thermalReceiptService.warmConnection(printer: savedPrinter),
        ).thenAnswer((_) async => null);
        when(
          () => escPosTextReceiptService.buildReceiptBytes(
            receipt: any(named: 'receipt'),
            paperSize: savedPrinter.paperSize,
            layout: EscPosReceiptLayout.standaloneForm,
            useImageFallback: true,
          ),
        ).thenAnswer((_) async => <int>[1, 2, 3]);

        final PrintActionCoordinator coordinator = PrintActionCoordinator(
          printService: printService,
          escPosTextReceiptService: escPosTextReceiptService,
          thermalReceiptService: thermalReceiptService,
          usbReceiptService: usbReceiptService,
          wifiReceiptService: wifiReceiptService,
          salesInvoicesController: salesInvoicesController,
          storageService: storageService,
        );

        await coordinator.prepareSavedSetup(context, invoice: invoice);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 10));

        verify(
          () => thermalReceiptService.warmConnection(printer: savedPrinter),
        ).called(1);
        verify(
          () => escPosTextReceiptService.buildReceiptBytes(
            receipt: any(named: 'receipt'),
            paperSize: savedPrinter.paperSize,
            layout: EscPosReceiptLayout.standaloneForm,
            useImageFallback: true,
          ),
        ).called(1);
        verifyNever(
          () => printService.fetchServerPdfBytes(
            any(),
            printFormat: any(named: 'printFormat'),
          ),
        );
      },
    );
  });
}
