import 'package:flutter/material.dart';
import 'package:frappe_mobile_item_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'package:frappe_mobile_item_app/core/printing/sales_invoice_pdf_service.dart';
import 'package:frappe_mobile_item_app/core/printing/thermal_receipt_service.dart';
import 'package:frappe_mobile_item_app/core/printing/usb_receipt_service.dart';
import 'package:frappe_mobile_item_app/core/printing/wifi_receipt_service.dart';
import 'package:frappe_mobile_item_app/features/pos/presentation/utils/pos_checkout_success.dart';
import 'package:frappe_mobile_item_app/features/sales_invoices/presentation/controllers/print_action_coordinator.dart';
import 'package:frappe_mobile_item_app/features/sales_invoices/presentation/controllers/sales_invoices_controller.dart';

class _MockPrintService extends Mock implements SalesInvoicePdfService {}

class _MockThermalReceiptService extends Mock implements ThermalReceiptService {}

class _MockUsbReceiptService extends Mock implements UsbReceiptService {}

class _MockWifiReceiptService extends Mock implements WifiReceiptService {}

class _MockSalesInvoicesController extends Mock implements SalesInvoicesController {}

class _TestPrintActionCoordinator extends PrintActionCoordinator {
  _TestPrintActionCoordinator()
    : super(
        printService: _MockPrintService(),
        thermalReceiptService: _MockThermalReceiptService(),
        usbReceiptService: _MockUsbReceiptService(),
        wifiReceiptService: _MockWifiReceiptService(),
        salesInvoicesController: _MockSalesInvoicesController(),
      );

  int prepareByIdCalls = 0;
  int printByIdCalls = 0;
  String? lastPreparedInvoiceId;
  String? lastPrintedInvoiceId;

  @override
  Future<void> prepareSavedSetupForId(
    BuildContext context, {
    required String salesInvoiceId,
  }) async {
    prepareByIdCalls += 1;
    lastPreparedInvoiceId = salesInvoiceId;
  }

  @override
  Future<void> printWithSavedSetupForId(
    BuildContext context, {
    required String salesInvoiceId,
  }) async {
    printByIdCalls += 1;
    lastPrintedInvoiceId = salesInvoiceId;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('POS success dialog primes print setup before user confirms printing', (
    WidgetTester tester,
  ) async {
    final _TestPrintActionCoordinator coordinator =
        _TestPrintActionCoordinator();

    final GoRouter router = GoRouter(
      initialLocation: '/',
      routes: <RouteBase>[
        GoRoute(
          path: '/',
          builder: (BuildContext context, GoRouterState state) {
            return ProviderScope(
              overrides: <Override>[
                printActionCoordinatorProvider.overrideWithValue(coordinator),
              ],
              child: Consumer(
                builder: (BuildContext context, WidgetRef ref, Widget? child) {
                  return Scaffold(
                    body: Center(
                      child: ElevatedButton(
                        onPressed: () => showSalesInvoiceSuccessAndReturnToPos(
                          context,
                          ref,
                          invoiceId: 'ACC-SINV-2026-0900',
                        ),
                        child: const Text('Open Success'),
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
        GoRoute(
          path: '/pos',
          builder: (BuildContext context, GoRouterState state) =>
              const Scaffold(body: Text('POS Home')),
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
    ));
    await tester.tap(find.text('Open Success'));
    await tester.pumpAndSettle();

    expect(find.text('Do you want to print it now?'), findsOneWidget);
    expect(coordinator.prepareByIdCalls, 1);
    expect(coordinator.lastPreparedInvoiceId, 'ACC-SINV-2026-0900');

    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();

    expect(coordinator.printByIdCalls, 1);
    expect(coordinator.lastPrintedInvoiceId, 'ACC-SINV-2026-0900');
    expect(find.text('POS Home'), findsOneWidget);
  });
}
