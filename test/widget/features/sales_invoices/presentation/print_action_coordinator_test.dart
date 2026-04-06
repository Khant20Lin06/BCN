import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:frappe_mobile_item_app/core/printing/app_receipt_models.dart';
import 'package:frappe_mobile_item_app/core/printing/app_receipt_pdf_service.dart';
import 'package:frappe_mobile_item_app/core/printing/printing_option_sheets.dart';
import 'package:frappe_mobile_item_app/core/printing/sales_invoice_pdf_service.dart';
import 'package:frappe_mobile_item_app/core/printing/thermal_printer_config.dart';
import 'package:frappe_mobile_item_app/core/printing/thermal_printer_device.dart';
import 'package:frappe_mobile_item_app/core/printing/thermal_receipt_service.dart';
import 'package:frappe_mobile_item_app/core/printing/usb_printer_config.dart';
import 'package:frappe_mobile_item_app/core/printing/usb_printer_device.dart';
import 'package:frappe_mobile_item_app/core/printing/usb_receipt_service.dart';
import 'package:frappe_mobile_item_app/core/printing/widgets/thermal_printer_picker_sheet.dart';
import 'package:frappe_mobile_item_app/features/auth/domain/entities/session_entity.dart';
import 'package:frappe_mobile_item_app/features/sales_invoices/domain/entities/sales_invoice_entity.dart';
import 'package:frappe_mobile_item_app/features/sales_invoices/presentation/controllers/print_action_coordinator.dart';
import 'package:frappe_mobile_item_app/features/sales_invoices/presentation/controllers/sales_invoices_controller.dart';

import '../../../../test_helpers/session_test_fixtures.dart';

class _MockSalesInvoicePdfService extends Mock implements SalesInvoicePdfService {}

class _MockAppReceiptPdfService extends Mock implements AppReceiptPdfService {}

class _MockThermalReceiptService extends Mock implements ThermalReceiptService {}

class _MockUsbReceiptService extends Mock implements UsbReceiptService {}

class _MockSalesInvoicesController extends Mock implements SalesInvoicesController {}

class _FakeSalesInvoiceEntity extends Fake implements SalesInvoiceEntity {}

class _FakeAppReceiptDocument extends Fake implements AppReceiptDocument {}

class _FakeThermalPrinterConfig extends Fake implements ThermalPrinterConfig {}

class _FakeUsbPrinterConfig extends Fake implements UsbPrinterConfig {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockSalesInvoicePdfService printService;
  late _MockAppReceiptPdfService appReceiptPdfService;
  late _MockThermalReceiptService thermalReceiptService;
  late _MockUsbReceiptService usbReceiptService;
  late _MockSalesInvoicesController salesInvoicesController;

  setUpAll(() {
    registerFallbackValue(_FakeSalesInvoiceEntity());
    registerFallbackValue(_FakeAppReceiptDocument());
    registerFallbackValue(_FakeThermalPrinterConfig());
    registerFallbackValue(_FakeUsbPrinterConfig());
    registerFallbackValue(Uint8List(0));
  });

  setUp(() {
    printService = _MockSalesInvoicePdfService();
    appReceiptPdfService = _MockAppReceiptPdfService();
    thermalReceiptService = _MockThermalReceiptService();
    usbReceiptService = _MockUsbReceiptService();
    salesInvoicesController = _MockSalesInvoicesController();
  });

  Future<BuildContext> pumpHost(WidgetTester tester) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (BuildContext innerContext) {
            context = innerContext;
            return const Scaffold(body: SizedBox.expand());
          },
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
    testWidgets('routes print A4 action and passes saved-printer flags to the option sheet', (
      WidgetTester tester,
    ) async {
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

      when(() => thermalReceiptService.getSavedPrinter()).thenAnswer(
        (_) async => savedThermalPrinter,
      );
      when(() => usbReceiptService.getSavedPrinter()).thenAnswer(
        (_) async => savedUsbPrinter,
      );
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
        appReceiptPdfService: appReceiptPdfService,
        thermalReceiptService: thermalReceiptService,
        usbReceiptService: usbReceiptService,
        salesInvoicesController: salesInvoicesController,
        selectPrintOption: (
          BuildContext _,
          {
          required bool hasSavedThermalPrinter,
          required bool hasSavedUsbPrinter,
        }
        ) async {
          capturedHasSavedThermalPrinter = hasSavedThermalPrinter;
          capturedHasSavedUsbPrinter = hasSavedUsbPrinter;
          return SalesInvoicePrintOption.printA4Pdf;
        },
        selectServerPrintFormat: (
          BuildContext _, {
          required List<ServerPrintFormatOption> printFormats,
          String title = 'Choose Print Format',
          String description = 'Use a server print format for this sales invoice.',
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
    });

    testWidgets('thermal receipt flow saves printer and prints app-rendered receipt bytes', (
      WidgetTester tester,
    ) async {
      final BuildContext context = await pumpHost(tester);
      final SalesInvoiceEntity invoice = buildInvoice();
      final Uint8List pdfBytes = Uint8List.fromList(<int>[1, 2, 3]);
      const ThermalPrinterConfig selectedPrinter = ThermalPrinterConfig(
        name: 'Thermal-1',
        macAddress: '11:22:33:44',
        paperSize: ThermalPrinterPaperSize.mm80,
      );
      when(() => thermalReceiptService.getSavedPrinter()).thenAnswer((_) async => null);
      when(() => usbReceiptService.getSavedPrinter()).thenAnswer((_) async => null);
      when(
        () => appReceiptPdfService.buildReceiptPdf(
          receipt: any(named: 'receipt'),
          paperSize: selectedPrinter.paperSize,
        ),
      ).thenAnswer((_) async => pdfBytes);
      when(
        () => thermalReceiptService.savePreferredPrinter(selectedPrinter),
      ).thenAnswer((_) async {});
      when(
        () => thermalReceiptService.printPdfReceipt(
          pdfBytes: pdfBytes,
          printer: selectedPrinter,
        ),
      ).thenAnswer((_) async => null);

      final PrintActionCoordinator coordinator = PrintActionCoordinator(
        printService: printService,
        appReceiptPdfService: appReceiptPdfService,
        thermalReceiptService: thermalReceiptService,
        usbReceiptService: usbReceiptService,
        salesInvoicesController: salesInvoicesController,
        selectPrintOption: (
          BuildContext _, {
          required bool hasSavedThermalPrinter,
          required bool hasSavedUsbPrinter,
        }
        ) async => SalesInvoicePrintOption.thermalReceipt,
        selectThermalPrinter: (
          BuildContext _, {
          required List<ThermalPrinterDevice> printers,
          ThermalPrinterConfig? savedPrinter,
          String? helperMessage,
          Future<bool> Function(ThermalPrinterDevice printer)? onPair,
          Future<ThermalPrinterPickerRefreshResult> Function()? onRefreshPrinters,
          bool autoRefresh = false,
        }) async => selectedPrinter,
      );

      await coordinator.showPrintActions(context, invoice: invoice);

      verify(() => thermalReceiptService.savePreferredPrinter(selectedPrinter)).called(1);
      verify(
        () => appReceiptPdfService.buildReceiptPdf(
          receipt: any(named: 'receipt'),
          paperSize: selectedPrinter.paperSize,
        ),
      ).called(1);
      verify(
        () => thermalReceiptService.printPdfReceipt(
          pdfBytes: pdfBytes,
          printer: selectedPrinter,
        ),
      ).called(1);
      verifyNever(
        () => printService.fetchServerPdfBytes(
          any(),
          printFormat: any(named: 'printFormat'),
        ),
      );
    });

    testWidgets('choose thermal printer saves printer without printing', (
      WidgetTester tester,
    ) async {
      final BuildContext context = await pumpHost(tester);
      final SalesInvoiceEntity invoice = buildInvoice();
      const ThermalPrinterConfig selectedPrinter = ThermalPrinterConfig(
        name: 'Thermal-2',
        macAddress: '22:33:44:55',
      );

      when(() => thermalReceiptService.getSavedPrinter()).thenAnswer((_) async => null);
      when(() => usbReceiptService.getSavedPrinter()).thenAnswer((_) async => null);
      when(
        () => thermalReceiptService.savePreferredPrinter(selectedPrinter),
      ).thenAnswer((_) async {});

      final PrintActionCoordinator coordinator = PrintActionCoordinator(
        printService: printService,
        appReceiptPdfService: appReceiptPdfService,
        thermalReceiptService: thermalReceiptService,
        usbReceiptService: usbReceiptService,
        salesInvoicesController: salesInvoicesController,
        selectPrintOption: (
          BuildContext _, {
          required bool hasSavedThermalPrinter,
          required bool hasSavedUsbPrinter,
        }
        ) async => SalesInvoicePrintOption.chooseThermalPrinter,
        selectThermalPrinter: (
          BuildContext _, {
          required List<ThermalPrinterDevice> printers,
          ThermalPrinterConfig? savedPrinter,
          String? helperMessage,
          Future<bool> Function(ThermalPrinterDevice printer)? onPair,
          Future<ThermalPrinterPickerRefreshResult> Function()? onRefreshPrinters,
          bool autoRefresh = false,
        }) async => selectedPrinter,
      );

      await coordinator.showPrintActions(context, invoice: invoice);

      verify(() => thermalReceiptService.savePreferredPrinter(selectedPrinter)).called(1);
      verifyNever(() => printService.fetchServerPdfBytes(any(), printFormat: any(named: 'printFormat')));
      verifyNever(
        () => thermalReceiptService.printPdfReceipt(
          pdfBytes: any(named: 'pdfBytes'),
          printer: any(named: 'printer'),
        ),
      );
    });

    testWidgets('usb receipt flow chooses and saves a printer before printing when none is saved', (
      WidgetTester tester,
    ) async {
      final BuildContext context = await pumpHost(tester);
      final SalesInvoiceEntity invoice = buildInvoice();
      const UsbPrinterConfig selectedPrinter = UsbPrinterConfig(
        name: 'USB POS',
        vendorId: '1234',
        productId: '5678',
        address: 'USB001',
      );
      const UsbPrinterDevice discoveredPrinter = UsbPrinterDevice(
        name: 'USB POS',
        vendorId: '1234',
        productId: '5678',
        address: 'USB001',
      );
      int savedPrinterReads = 0;

      when(() => thermalReceiptService.getSavedPrinter()).thenAnswer((_) async => null);
      when(() => usbReceiptService.getSavedPrinter()).thenAnswer((_) async {
        savedPrinterReads += 1;
        return savedPrinterReads <= 2 ? null : selectedPrinter;
      });
      when(() => usbReceiptService.ensureUsbReady()).thenAnswer((_) async => null);
      when(() => usbReceiptService.discoverUsbPrinters()).thenAnswer(
        (_) async => const <UsbPrinterDevice>[discoveredPrinter],
      );
      when(
        () => usbReceiptService.savePreferredPrinter(selectedPrinter),
      ).thenAnswer((_) async {});
      when(
        () => appReceiptPdfService.buildReceiptPdf(
          receipt: any(named: 'receipt'),
          paperSize: selectedPrinter.paperSize,
        ),
      ).thenAnswer((_) async => Uint8List.fromList(<int>[4, 5, 6]));
      when(
        () => usbReceiptService.printPdfReceipt(
          pdfBytes: any(named: 'pdfBytes'),
          printer: selectedPrinter,
        ),
      ).thenAnswer((_) async => null);

      final PrintActionCoordinator coordinator = PrintActionCoordinator(
        printService: printService,
        appReceiptPdfService: appReceiptPdfService,
        thermalReceiptService: thermalReceiptService,
        usbReceiptService: usbReceiptService,
        salesInvoicesController: salesInvoicesController,
        selectPrintOption: (
          BuildContext _, {
          required bool hasSavedThermalPrinter,
          required bool hasSavedUsbPrinter,
        }
        ) async => SalesInvoicePrintOption.usbReceipt,
        selectUsbPrinter: (
          BuildContext _, {
          required List<UsbPrinterDevice> printers,
          UsbPrinterConfig? savedPrinter,
        }) async => selectedPrinter,
      );

      await coordinator.showPrintActions(context, invoice: invoice);

      verify(() => usbReceiptService.ensureUsbReady()).called(1);
      verify(() => usbReceiptService.discoverUsbPrinters()).called(1);
      verify(() => usbReceiptService.savePreferredPrinter(selectedPrinter)).called(1);
      verify(
        () => appReceiptPdfService.buildReceiptPdf(
          receipt: any(named: 'receipt'),
          paperSize: selectedPrinter.paperSize,
        ),
      ).called(1);
      verify(
        () => usbReceiptService.printPdfReceipt(
          pdfBytes: any(named: 'pdfBytes'),
          printer: selectedPrinter,
        ),
      ).called(1);
    });

    testWidgets('showPrintActionsForId loads invoice details before delegating to print flow', (
      WidgetTester tester,
    ) async {
      final BuildContext context = await pumpHost(tester);
      final SalesInvoiceEntity invoice = buildInvoice(id: 'ACC-SINV-2026-0099');
      const ServerPrintFormatOption selectedFormat = ServerPrintFormatOption(
        label: 'Compact',
        serverValue: 'Compact',
      );

      when(
        () => salesInvoicesController.getSalesInvoiceDetail('ACC-SINV-2026-0099'),
      ).thenAnswer((_) async => invoice);
      when(() => thermalReceiptService.getSavedPrinter()).thenAnswer((_) async => null);
      when(() => usbReceiptService.getSavedPrinter()).thenAnswer((_) async => null);
      when(() => printService.fetchServerPrintFormats()).thenAnswer(
        (_) async => <ServerPrintFormatOption>[selectedFormat],
      );
      when(
        () => printService.shareServerPdf(
          invoice,
          printFormat: selectedFormat.serverValue,
        ),
      ).thenAnswer((_) async => null);

      final PrintActionCoordinator coordinator = PrintActionCoordinator(
        printService: printService,
        appReceiptPdfService: appReceiptPdfService,
        thermalReceiptService: thermalReceiptService,
        usbReceiptService: usbReceiptService,
        salesInvoicesController: salesInvoicesController,
        selectPrintOption: (
          BuildContext _, {
          required bool hasSavedThermalPrinter,
          required bool hasSavedUsbPrinter,
        }
        ) async => SalesInvoicePrintOption.sharePdf,
        selectServerPrintFormat: (
          BuildContext _, {
          required List<ServerPrintFormatOption> printFormats,
          String title = 'Choose Print Format',
          String description = 'Use a server print format for this sales invoice.',
          String? selectedServerValue,
        }) async => selectedFormat,
      );

      await coordinator.showPrintActionsForId(
        context,
        salesInvoiceId: 'ACC-SINV-2026-0099',
      );
      await tester.pumpAndSettle();

      verify(
        () => salesInvoicesController.getSalesInvoiceDetail('ACC-SINV-2026-0099'),
      ).called(1);
      verify(
        () => printService.shareServerPdf(
          invoice,
          printFormat: selectedFormat.serverValue,
        ),
      ).called(1);
    });

    testWidgets('browser preview flow resolves session and opens WebView preview', (
      WidgetTester tester,
    ) async {
      final BuildContext context = await pumpHost(tester);
      final SalesInvoiceEntity invoice = buildInvoice(id: 'ACC-SINV-2026-0200');
      final SessionEntity session = buildSession(
        username: 'cashier@example.com',
      );
      const ServerPrintFormatOption selectedFormat = ServerPrintFormatOption(
        label: 'POS SI V3',
        serverValue: 'POS SI V3',
      );

      SessionEntity? previewSession;
      String? previewInvoiceId;
      String? previewFormat;
      String? previewLanguageCode;

      when(() => thermalReceiptService.getSavedPrinter()).thenAnswer((_) async => null);
      when(() => usbReceiptService.getSavedPrinter()).thenAnswer((_) async => null);
      when(() => printService.fetchServerPrintFormats()).thenAnswer(
        (_) async => <ServerPrintFormatOption>[selectedFormat],
      );

      final PrintActionCoordinator coordinator = PrintActionCoordinator(
        printService: printService,
        appReceiptPdfService: appReceiptPdfService,
        thermalReceiptService: thermalReceiptService,
        usbReceiptService: usbReceiptService,
        salesInvoicesController: salesInvoicesController,
        loadSession: () async => session,
        selectPrintOption: (
          BuildContext _, {
          required bool hasSavedThermalPrinter,
          required bool hasSavedUsbPrinter,
        }) async => SalesInvoicePrintOption.browserPrint,
        selectServerPrintFormat: (
          BuildContext _, {
          required List<ServerPrintFormatOption> printFormats,
          String title = 'Choose Print Format',
          String description = 'Use a server print format for this sales invoice.',
          String? selectedServerValue,
        }) async => selectedFormat,
        openPrintPreview: (
          BuildContext _, {
          required SessionEntity session,
          required String salesInvoiceId,
          String? printFormat,
          bool noLetterhead = false,
          String? languageCode,
        }) async {
          previewSession = session;
          previewInvoiceId = salesInvoiceId;
          previewFormat = printFormat;
          previewLanguageCode = languageCode;
          return null;
        },
      );

      await coordinator.showPrintActions(context, invoice: invoice);

      expect(previewSession, session);
      expect(previewInvoiceId, invoice.id);
      expect(previewFormat, selectedFormat.serverValue);
      expect(previewLanguageCode, isNotEmpty);
      verifyNever(
        () => printService.printServerPdf(
          any(),
          printFormat: any(named: 'printFormat'),
        ),
      );
    });
  });
}
