import 'package:flutter/material.dart';
import 'package:frappe_mobile_item_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:frappe_mobile_item_app/core/error/failure.dart';
import 'package:frappe_mobile_item_app/core/feedback/app_message_overlay.dart';
import 'package:frappe_mobile_item_app/features/sales_invoices/domain/entities/sales_invoice_entity.dart';
import 'package:frappe_mobile_item_app/features/sales_invoices/presentation/controllers/sales_invoices_controller.dart';
import 'package:frappe_mobile_item_app/features/sales_invoices/presentation/widgets/sales_invoice_payment_sheet.dart';

class _MockSalesInvoicesController extends Mock
    implements SalesInvoicesController {}

void main() {
  late _MockSalesInvoicesController controller;

  setUp(() {
    controller = _MockSalesInvoicesController();

    when(
      () => controller.fetchModeOfPaymentOptions(),
    ).thenAnswer((_) async => const <String>['Cash', 'KBZ Pay']);
    when(
      () => controller.fetchCashBankAccountOptions(),
    ).thenAnswer((_) async => const <String>['Cash - BT', 'KBZ Pay - BT']);
    when(
      () => controller.paySalesInvoice(
        salesInvoiceId: any(named: 'salesInvoiceId'),
        postingDate: any(named: 'postingDate'),
        paymentMode: any(named: 'paymentMode'),
        cashBankAccount: any(named: 'cashBankAccount'),
        paidAmount: any(named: 'paidAmount'),
      ),
    ).thenAnswer(
      (_) async => const SalesInvoicePaymentResult(
        failure: ValidationFailure(message: 'blocked'),
      ),
    );
  });

  const SalesInvoiceEntity invoice = SalesInvoiceEntity(
    id: 'ACC-SINV-2026-0001',
    docstatus: 1,
    customer: 'Walk In',
    company: 'BCN Trading',
    dueDate: null,
    currency: 'MMK',
    priceList: 'Standard Selling',
    sourceWarehouse: 'Stores - BT',
    updateStock: true,
    isPos: true,
    paymentMode: '',
    paymentAmount: 0,
    cashBankAccount: '',
    outstandingAmount: 10000,
    grandTotal: 10000,
    status: 'Overdue',
    isReturn: false,
  );

  testWidgets('confirm payment sends overdue sales invoice payment request', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          salesInvoicesControllerProvider.overrideWith(
            (Ref ref) => controller,
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Stack(
              children: <Widget>[
                SalesInvoicePaymentSheet(salesInvoice: invoice),
                AppMessageOverlay(),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    await tester.tap(find.text('Cash'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Confirm Payment'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm Payment'));
    await tester.pumpAndSettle();

    verify(
      () => controller.paySalesInvoice(
        salesInvoiceId: 'ACC-SINV-2026-0001',
        postingDate: any(named: 'postingDate'),
        paymentMode: 'Cash',
        cashBankAccount: 'Cash - BT',
        paidAmount: 10000,
      ),
    ).called(1);
  });
}
