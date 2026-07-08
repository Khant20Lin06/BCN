import 'package:flutter/material.dart';
import 'package:frappe_mobile_item_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:frappe_mobile_item_app/core/error/failure.dart';
import 'package:frappe_mobile_item_app/core/feedback/app_message_overlay.dart';
import 'package:frappe_mobile_item_app/features/purchase_invoices/domain/entities/purchase_invoice_entity.dart';
import 'package:frappe_mobile_item_app/features/purchase_invoices/presentation/controllers/purchase_invoices_controller.dart';
import 'package:frappe_mobile_item_app/features/purchase_invoices/presentation/widgets/purchase_invoice_payment_sheet.dart';

class _MockPurchaseInvoicesController extends Mock
    implements PurchaseInvoicesController {}

void main() {
  late _MockPurchaseInvoicesController controller;

  setUp(() {
    controller = _MockPurchaseInvoicesController();

    when(
      () => controller.fetchModeOfPaymentOptions(),
    ).thenAnswer((_) async => const <String>['Cash', 'Bank Transfer']);
    when(
      () => controller.fetchCashBankAccountOptions(),
    ).thenAnswer((_) async => const <String>['Cash - BT', 'Bank - BT']);
    when(
      () => controller.payPurchaseInvoice(
        purchaseInvoiceId: any(named: 'purchaseInvoiceId'),
        postingDate: any(named: 'postingDate'),
        paymentMode: any(named: 'paymentMode'),
        cashBankAccount: any(named: 'cashBankAccount'),
        paidAmount: any(named: 'paidAmount'),
      ),
    ).thenAnswer(
      (_) async => const PurchaseInvoicePaymentResult(
        failure: ValidationFailure(message: 'blocked'),
      ),
    );
  });

  const PurchaseInvoiceEntity invoice = PurchaseInvoiceEntity(
    id: 'ACC-PINV-2026-0001',
    supplier: 'Asia Supplier',
    company: 'BCN Trading',
    currency: 'MMK',
    warehouse: 'Stores - BT',
    updateStock: true,
    isPaid: false,
    paymentMode: '',
    cashBankAccount: '',
    paymentAmount: 0,
    outstandingAmount: 10000,
    status: 'Overdue',
    docStatus: 1,
    isReturn: false,
    grandTotal: 10000,
  );

  testWidgets('confirm payment sends overdue invoice payment request', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          purchaseInvoicesControllerProvider.overrideWith(
            (Ref ref) => controller,
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Stack(
              children: <Widget>[
                PurchaseInvoicePaymentSheet(purchaseInvoice: invoice),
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
      () => controller.payPurchaseInvoice(
        purchaseInvoiceId: 'ACC-PINV-2026-0001',
        postingDate: any(named: 'postingDate'),
        paymentMode: 'Cash',
        cashBankAccount: 'Cash - BT',
        paidAmount: 10000,
      ),
    ).called(1);
  });
}
