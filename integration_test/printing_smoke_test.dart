import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:frappe_mobile_item_app/core/network/frappe_api_client.dart';
import 'package:frappe_mobile_item_app/core/printing/sales_invoice_pdf_service.dart';
import 'package:frappe_mobile_item_app/core/printing/thermal_printer_config.dart';
import 'package:frappe_mobile_item_app/core/printing/thermal_printer_device.dart';
import 'package:frappe_mobile_item_app/core/printing/thermal_receipt_service.dart';
import 'package:frappe_mobile_item_app/core/printing/usb_printer_config.dart';
import 'package:frappe_mobile_item_app/core/printing/usb_printer_device.dart';
import 'package:frappe_mobile_item_app/core/printing/usb_receipt_service.dart';
import 'package:frappe_mobile_item_app/core/printing/wifi_printer_config.dart';
import 'package:frappe_mobile_item_app/core/printing/wifi_receipt_service.dart';
import 'package:frappe_mobile_item_app/core/storage/secure_storage_service.dart';
import 'package:frappe_mobile_item_app/features/sales_invoices/domain/entities/sales_invoice_entity.dart';
import 'package:frappe_mobile_item_app/features/sales_invoices/presentation/controllers/print_action_coordinator.dart';
import 'package:frappe_mobile_item_app/features/sales_invoices/presentation/controllers/sales_invoices_controller.dart';
import 'package:frappe_mobile_item_app/features/sales_invoices/presentation/utils/sales_invoice_print_actions.dart';

class _MockFrappeApiClient extends Mock implements FrappeApiClient {}

class _MockSalesInvoicesController extends Mock implements SalesInvoicesController {}

class _MemorySecureStorageService extends SecureStorageService {
  _MemorySecureStorageService() : super(const FlutterSecureStorage());
}

class _FakeSalesInvoicePdfService extends SalesInvoicePdfService {
  _FakeSalesInvoicePdfService() : super(_MockFrappeApiClient());

  String? lastPrintFormat;
  String? lastSharedFormat;
  String? lastFetchedPdfFormat;

  static const ServerPrintFormatOption compact = ServerPrintFormatOption(
    label: 'Compact',
    serverValue: 'Compact',
  );

  @override
  Future<List<ServerPrintFormatOption>> fetchServerPrintFormats({
    String doctype = 'Sales Invoice',
  }) async {
    return const <ServerPrintFormatOption>[
      ServerPrintFormatOption.standard(),
      compact,
    ];
  }

  @override
  Future<String?> printServerPdf(
    SalesInvoiceEntity invoice, {
    String? printFormat,
  }) async {
    lastPrintFormat = printFormat;
    return null;
  }

  @override
  Future<String?> shareServerPdf(
    SalesInvoiceEntity invoice, {
    String? printFormat,
  }) async {
    lastSharedFormat = printFormat;
    return null;
  }

  @override
  Future<Uint8List> fetchServerPdfBytes(
    SalesInvoiceEntity invoice, {
    String? printFormat,
  }) async {
    lastFetchedPdfFormat = printFormat;
    return Uint8List.fromList(<int>[37, 80, 68, 70]);
  }
}

class _FakeThermalReceiptService extends ThermalReceiptService {
  _FakeThermalReceiptService(super.storageService);

  ThermalPrinterConfig? savedPrinter;
  String? savedPrintFormat;
  ThermalPrinterConfig? lastPrintedPrinter;
  Uint8List? lastPrintedPdfBytes;

  static const ThermalPrinterDevice discoveredPrinter = ThermalPrinterDevice(
    name: 'BT Counter',
    macAddress: 'AA:BB:CC:DD',
    isPaired: true,
  );

  @override
  Future<String?> ensureBluetoothReady({bool forDiscovery = false}) async {
    return null;
  }

  @override
  Future<List<ThermalPrinterDevice>> discoverNearbyPrinters() async {
    return const <ThermalPrinterDevice>[discoveredPrinter];
  }

  @override
  Future<ThermalPrinterConfig?> getSavedPrinter() async => savedPrinter;

  @override
  Future<void> savePreferredPrinter(ThermalPrinterConfig printer) async {
    savedPrinter = printer;
  }

  @override
  Future<void> savePreferredPrintFormat(String? printFormat) async {
    savedPrintFormat = printFormat;
  }

  @override
  Future<String?> getPreferredPrintFormat() async => savedPrintFormat;

  @override
  Future<bool> pairPrinter(String macAddress) async => true;

  @override
  Future<String?> printServerPdfReceipt({
    required Uint8List pdfBytes,
    required ThermalPrinterConfig printer,
  }) async {
    lastPrintedPdfBytes = pdfBytes;
    lastPrintedPrinter = printer;
    return null;
  }
}

class _FakeUsbReceiptService extends UsbReceiptService {
  _FakeUsbReceiptService(super.storageService);

  UsbPrinterConfig? savedPrinter;
  UsbPrinterConfig? lastPrintedPrinter;

  static const UsbPrinterDevice discoveredPrinter = UsbPrinterDevice(
    name: 'USB Counter',
    vendorId: '1234',
    productId: '5678',
    address: 'USB001',
  );

  @override
  Future<String?> ensureUsbReady() async => null;

  @override
  Future<List<UsbPrinterDevice>> discoverUsbPrinters() async {
    return const <UsbPrinterDevice>[discoveredPrinter];
  }

  @override
  Future<UsbPrinterConfig?> getSavedPrinter() async => savedPrinter;

  @override
  Future<void> savePreferredPrinter(UsbPrinterConfig printer) async {
    savedPrinter = printer;
  }

  @override
  Future<String?> printSalesReceipt({
    required SalesInvoiceEntity invoice,
    required UsbPrinterConfig printer,
  }) async {
    lastPrintedPrinter = printer;
    return null;
  }
}

class _FakeWifiReceiptService extends WifiReceiptService {
  _FakeWifiReceiptService(super.storageService);

  @override
  Future<WifiPrinterConfig?> getSavedPrinter() async => null;
}

class _PrintingSmokeHarness extends ConsumerWidget {
  const _PrintingSmokeHarness({required this.invoice});

  final SalesInvoiceEntity invoice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () => showSalesInvoicePrintActions(
            context,
            ref,
            invoice: invoice,
          ),
          child: const Text('Open Print Actions'),
        ),
      ),
    );
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late _MemorySecureStorageService storageService;
  late _FakeSalesInvoicePdfService printService;
  late _FakeThermalReceiptService thermalReceiptService;
  late _FakeUsbReceiptService usbReceiptService;
  late _FakeWifiReceiptService wifiReceiptService;
  late _MockSalesInvoicesController salesInvoicesController;

  SalesInvoiceEntity buildInvoice() {
    return SalesInvoiceEntity(
      id: 'ACC-SINV-2026-0010',
      docstatus: 1,
      customer: 'Walk In',
      postingDate: DateTime(2026, 3, 30),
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

  setUp(() {
    storageService = _MemorySecureStorageService();
    printService = _FakeSalesInvoicePdfService();
    thermalReceiptService = _FakeThermalReceiptService(storageService);
    usbReceiptService = _FakeUsbReceiptService(storageService);
    wifiReceiptService = _FakeWifiReceiptService(storageService);
    salesInvoicesController = _MockSalesInvoicesController();
  });

  testWidgets('opens print actions, print format picker, thermal chooser, and USB chooser', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          printActionCoordinatorProvider.overrideWithValue(
            PrintActionCoordinator(
              printService: printService,
              thermalReceiptService: thermalReceiptService,
              usbReceiptService: usbReceiptService,
              wifiReceiptService: wifiReceiptService,
              salesInvoicesController: salesInvoicesController,
            ),
          ),
        ],
        child: MaterialApp(home: _PrintingSmokeHarness(invoice: buildInvoice())),
      ),
    );

    await _openPrintActions(tester);
    await _pumpUntilVisible(tester, find.text('Print A4 / PDF'));
    expect(find.text('Choose Thermal Printer'), findsOneWidget);
    expect(find.text('Choose USB Printer'), findsOneWidget);

    await tester.tap(find.text('Print A4 / PDF'));
    await tester.pumpAndSettle();
    await _pumpUntilVisible(tester, find.text('Choose Print Format'));
    expect(find.text('Compact'), findsOneWidget);
    await tester.tap(find.text('Compact'));
    await tester.pumpAndSettle();
    expect(printService.lastPrintFormat, 'Compact');

    await _openPrintActions(tester);
    await _pumpUntilVisible(tester, find.text('Print Receipt'));
    await tester.tap(find.text('Print Receipt'));
    await tester.pumpAndSettle();
    await _pumpUntilVisible(tester, find.text('Choose Bluetooth Printer'));
    await _pumpUntilVisible(tester, find.text('BT Counter'));
    await tester.tap(find.text('BT Counter'));
    await tester.pumpAndSettle();
    await _pumpUntilVisible(tester, find.text('Choose Receipt Format'));
    await tester.tap(find.text('Compact'));
    await tester.pumpAndSettle();
    expect(thermalReceiptService.savedPrinter?.displayName, 'BT Counter');
    expect(thermalReceiptService.savedPrintFormat, 'Compact');
    expect(
      thermalReceiptService.lastPrintedPdfBytes,
      isNotNull,
    );

    await _openPrintActions(tester);
    await _pumpUntilVisible(tester, find.text('Choose Thermal Printer'));
    await tester.tap(find.text('Choose Thermal Printer'));
    await tester.pumpAndSettle();
    await _pumpUntilVisible(tester, find.text('Choose Bluetooth Printer'));
    expect(find.text('BT Counter'), findsOneWidget);
    await tester.tap(find.text('BT Counter'));
    await tester.pumpAndSettle();
    await _pumpUntilVisible(tester, find.text('Choose Receipt Format'));
    await tester.tap(find.text('Compact'));
    await tester.pumpAndSettle();
    expect(thermalReceiptService.savedPrintFormat, 'Compact');

    await _openPrintActions(tester);
    await _pumpUntilVisible(tester, find.text('Choose USB Printer'));
    await tester.tap(find.text('Choose USB Printer'));
    await tester.pumpAndSettle();
    await _pumpUntilVisible(tester, find.text('Choose USB Printer'));
    await _pumpUntilVisible(tester, find.text('USB Counter'));
    expect(find.text('58 mm'), findsOneWidget);
    expect(find.text('80 mm'), findsOneWidget);
    await tester.tap(find.text('USB Counter'));
    await tester.pumpAndSettle();
    expect(usbReceiptService.savedPrinter?.displayName, 'USB Counter');
  });
}

Future<void> _openPrintActions(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(ElevatedButton, 'Open Print Actions'));
  await tester.pumpAndSettle();
}

Future<void> _pumpUntilVisible(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 10),
}) async {
  final DateTime deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) {
      return;
    }
  }
  fail('Timed out waiting for ${finder.describeMatch(Plurality.many)}.');
}
