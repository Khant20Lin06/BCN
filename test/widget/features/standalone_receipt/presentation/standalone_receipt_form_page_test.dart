import 'package:flutter/material.dart';
import 'package:frappe_mobile_item_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:frappe_mobile_item_app/core/printing/app_receipt_form_input.dart';
import 'package:frappe_mobile_item_app/core/printing/esc_pos_text_receipt_service.dart';
import 'package:frappe_mobile_item_app/core/printing/printer_interface.dart';
import 'package:frappe_mobile_item_app/core/printing/thermal_printer_config.dart';
import 'package:frappe_mobile_item_app/core/printing/thermal_receipt_service.dart';
import 'package:frappe_mobile_item_app/core/printing/usb_receipt_service.dart';
import 'package:frappe_mobile_item_app/core/storage/secure_storage_service.dart';
import 'package:frappe_mobile_item_app/features/standalone_receipt/application/standalone_receipt_print_service.dart';
import 'package:frappe_mobile_item_app/features/standalone_receipt/presentation/pages/standalone_receipt_form_page.dart';

void main() {
  testWidgets('renders standalone receipt form sections', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          standaloneReceiptPrintServiceProvider.overrideWithValue(
            _FakeStandaloneReceiptPrintService(),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: StandaloneReceiptFormPage(),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Receipt Form'), findsOneWidget);
    expect(find.text('Current Printer'), findsOneWidget);
    expect(find.textContaining('Bluetooth printer'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, -700));
    await tester.pumpAndSettle();

    expect(find.text('Metadata', skipOffstage: false), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, -1200));
    await tester.pumpAndSettle();
    expect(find.text('Print Receipt', skipOffstage: false), findsOneWidget);
  });
}

class _FakeStandaloneReceiptPrintService extends StandaloneReceiptPrintService {
  _FakeStandaloneReceiptPrintService()
    : super(
        storageService: const SecureStorageService(FlutterSecureStorage()),
        escPosTextReceiptService: EscPosTextReceiptService(),
        thermalReceiptService: ThermalReceiptService(
          const SecureStorageService(FlutterSecureStorage()),
        ),
        usbReceiptService: UsbReceiptService(
          const SecureStorageService(FlutterSecureStorage()),
        ),
      );

  @override
  Future<StandaloneReceiptPrinterStatus> getPrinterStatus() async {
    return const StandaloneReceiptPrinterStatus(
      interface: PrinterInterface.bluetooth,
      printerName: 'BT Printer',
      paperSize: ThermalPrinterPaperSize.mm58,
    );
  }

  @override
  Future<StandaloneReceiptPrintResult> printReceipt(
    AppReceiptFormInput input,
  ) async {
    return const StandaloneReceiptPrintResult.success('Printed');
  }
}
