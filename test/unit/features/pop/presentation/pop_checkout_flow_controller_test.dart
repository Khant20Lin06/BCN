import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:frappe_mobile_item_app/core/error/failure.dart';
import 'package:frappe_mobile_item_app/features/pop/domain/entities/pop_models.dart';
import 'package:frappe_mobile_item_app/features/pop/presentation/controllers/pop_cart_controller.dart';
import 'package:frappe_mobile_item_app/features/pop/presentation/controllers/pop_checkout_draft_controller.dart';
import 'package:frappe_mobile_item_app/features/pop/presentation/controllers/pop_checkout_flow_controller.dart';
import 'package:frappe_mobile_item_app/features/purchase_invoices/presentation/controllers/purchase_invoices_controller.dart';

class _MockPurchaseInvoicesController extends Mock
    implements PurchaseInvoicesController {}

class _MockPopCartController extends Mock implements PopCartController {}

class _MockPopCheckoutDraftController extends Mock
    implements PopCheckoutDraftController {}

void main() {
  late _MockPurchaseInvoicesController purchaseInvoicesController;
  late _MockPopCartController popCartController;
  late _MockPopCheckoutDraftController checkoutDraftController;

  setUpAll(() {
    registerFallbackValue(const <PurchaseInvoiceLineInput>[]);
  });

  setUp(() {
    purchaseInvoicesController = _MockPurchaseInvoicesController();
    popCartController = _MockPopCartController();
    checkoutDraftController = _MockPopCheckoutDraftController();

    when(
      () => purchaseInvoicesController.ensureBatchesExistForLines(any()),
    ).thenAnswer((_) async => null);
    when(() => popCartController.clear()).thenAnswer((_) async {});
    when(() => checkoutDraftController.clear()).thenAnswer((_) async {});
    when(
      () => checkoutDraftController.markCreatedNotSubmitted(any()),
    ).thenAnswer((_) async {});
    when(
      () => checkoutDraftController.markSubmitFailed(any()),
    ).thenAnswer((_) async {});
  });

  PopCheckoutFlowController buildController() {
    return PopCheckoutFlowController(
      purchaseInvoicesController: purchaseInvoicesController,
      cartController: popCartController,
      checkoutDraftController: checkoutDraftController,
    );
  }

  group('PopCheckoutFlowController', () {
    test('saveDraft validates required user information', () async {
      final PopCheckoutFlowController controller = buildController();

      final PopCheckoutFlowResult result = await controller.saveDraft(
        cartEntries: <PopCartEntry>[buildPopCartEntry()],
        checkoutDraft: buildCheckoutDraft(supplier: ''),
      );

      expect(result.type, PopCheckoutFlowResultType.validationError);
      expect(result.message, 'Supplier is required.');
      verifyNever(
        () => purchaseInvoicesController.createPurchaseInvoiceAndReturnId(
          supplier: any(named: 'supplier'),
          company: any(named: 'company'),
          postingDate: any(named: 'postingDate'),
          dueDate: any(named: 'dueDate'),
          currency: any(named: 'currency'),
          isPaid: any(named: 'isPaid'),
          paymentMode: any(named: 'paymentMode'),
          cashBankAccount: any(named: 'cashBankAccount'),
          paymentAmount: any(named: 'paymentAmount'),
          warehouse: any(named: 'warehouse'),
          lines: any(named: 'lines'),
        ),
      );
    });

    test('submit stops before invoice creation when batch creation fails', () async {
      final PopCheckoutFlowController controller = buildController();

      when(
        () => purchaseInvoicesController.ensureBatchesExistForLines(any()),
      ).thenAnswer(
        (_) async => const ValidationFailure(
          message: 'ERPNext could not create Batch No BATCH-NEW-01 before checkout.',
        ),
      );

      final PopCheckoutFlowResult result = await controller.submit(
        cartEntries: <PopCartEntry>[
          buildPopCartEntry(batchNo: 'BATCH-NEW-01'),
        ],
        checkoutDraft: buildCheckoutDraft(),
      );

      expect(result.type, PopCheckoutFlowResultType.failure);
      expect(
        result.failure?.message,
        'ERPNext could not create Batch No BATCH-NEW-01 before checkout.',
      );
      verify(
        () => purchaseInvoicesController.ensureBatchesExistForLines(any()),
      ).called(1);
      verifyNever(
        () => purchaseInvoicesController.createPurchaseInvoiceAndReturnId(
          supplier: any(named: 'supplier'),
          company: any(named: 'company'),
          postingDate: any(named: 'postingDate'),
          dueDate: any(named: 'dueDate'),
          currency: any(named: 'currency'),
          isPaid: any(named: 'isPaid'),
          paymentMode: any(named: 'paymentMode'),
          cashBankAccount: any(named: 'cashBankAccount'),
          paymentAmount: any(named: 'paymentAmount'),
          warehouse: any(named: 'warehouse'),
          lines: any(named: 'lines'),
        ),
      );
    });

    test('submit marks created then pending when submit step fails', () async {
      final PopCheckoutFlowController controller = buildController();

      when(
        () => purchaseInvoicesController.createPurchaseInvoiceAndReturnId(
          supplier: any(named: 'supplier'),
          company: any(named: 'company'),
          postingDate: any(named: 'postingDate'),
          dueDate: any(named: 'dueDate'),
          currency: any(named: 'currency'),
          isPaid: any(named: 'isPaid'),
          paymentMode: any(named: 'paymentMode'),
          cashBankAccount: any(named: 'cashBankAccount'),
          paymentAmount: any(named: 'paymentAmount'),
          warehouse: any(named: 'warehouse'),
          lines: any(named: 'lines'),
        ),
      ).thenAnswer(
        (_) async => const PurchaseInvoiceCreateResult(
          invoiceId: 'ACC-PINV-2026-0001',
        ),
      );
      when(
        () => purchaseInvoicesController.submitPurchaseInvoice(
          'ACC-PINV-2026-0001',
        ),
      ).thenAnswer(
        (_) async => const ServerFailure(message: 'Submit blocked.'),
      );

      final PopCheckoutFlowResult result = await controller.submit(
        cartEntries: <PopCartEntry>[buildPopCartEntry()],
        checkoutDraft: buildCheckoutDraft(),
      );

      expect(result.type, PopCheckoutFlowResultType.draftCreatedPendingSubmit);
      expect(result.invoiceId, 'ACC-PINV-2026-0001');
      verify(
        () => checkoutDraftController.markCreatedNotSubmitted(
          'ACC-PINV-2026-0001',
        ),
      ).called(1);
      verify(
        () => checkoutDraftController.markSubmitFailed('ACC-PINV-2026-0001'),
      ).called(1);
      verifyNever(() => popCartController.clear());
      verifyNever(() => checkoutDraftController.clear());
    });

    test('submit clears local state and maps purchase invoice payload on success', () async {
      final PopCheckoutFlowController controller = buildController();
      List<PurchaseInvoiceLineInput>? capturedLines;
      double? capturedPaymentAmount;
      String? capturedWarehouse;

      when(
        () => purchaseInvoicesController.createPurchaseInvoiceAndReturnId(
          supplier: any(named: 'supplier'),
          company: any(named: 'company'),
          postingDate: any(named: 'postingDate'),
          dueDate: any(named: 'dueDate'),
          currency: any(named: 'currency'),
          isPaid: any(named: 'isPaid'),
          paymentMode: any(named: 'paymentMode'),
          cashBankAccount: any(named: 'cashBankAccount'),
          paymentAmount: any(named: 'paymentAmount'),
          warehouse: any(named: 'warehouse'),
          lines: captureAny(named: 'lines'),
        ),
      ).thenAnswer((Invocation invocation) async {
        capturedLines =
            invocation.namedArguments[#lines] as List<PurchaseInvoiceLineInput>;
        capturedPaymentAmount =
            invocation.namedArguments[#paymentAmount] as double?;
        capturedWarehouse = invocation.namedArguments[#warehouse] as String?;
        return const PurchaseInvoiceCreateResult(
          invoiceId: 'ACC-PINV-2026-0002',
        );
      });
      when(
        () => purchaseInvoicesController.submitPurchaseInvoice(
          'ACC-PINV-2026-0002',
        ),
      ).thenAnswer((_) async => null);

      final PopCheckoutFlowResult result = await controller.submit(
        cartEntries: <PopCartEntry>[
          buildPopCartEntry(
            item: buildPopCatalogItem(
              itemCode: 'IT-677',
              hasBatchNo: true,
              createNewBatch: true,
              hasExpiryDate: true,
            ),
            qty: 2,
            rate: 3500,
            uom: 'Box',
            conversionFactor: 6,
            batchNo: 'BATCH-01',
            serialNo: 'SN-01',
            expiryDate: '2028-03-23',
          ),
        ],
        checkoutDraft: buildCheckoutDraft(
          isPaid: true,
          paymentMode: 'Cash',
          cashBankAccount: 'Cash - BT',
        ),
      );

      expect(result.type, PopCheckoutFlowResultType.success);
      expect(result.invoiceId, 'ACC-PINV-2026-0002');
      expect(capturedWarehouse, 'Stores - BT');
      expect(capturedPaymentAmount, 7000);
      expect(capturedLines, isNotNull);
      expect(capturedLines, hasLength(1));
      expect(capturedLines!.single.itemCode, 'IT-677');
      expect(capturedLines!.single.itemId, 'ITEM-001');
      expect(capturedLines!.single.qty, 2);
      expect(capturedLines!.single.rate, 3500);
      expect(capturedLines!.single.uom, 'Box');
      expect(capturedLines!.single.conversionFactor, 6);
      expect(capturedLines!.single.warehouse, 'Stores - BT');
      expect(capturedLines!.single.batchNo, 'BATCH-01');
      expect(capturedLines!.single.serialNo, 'SN-01');
      expect(capturedLines!.single.expiryDate, '2028-03-23');
      verify(
        () => checkoutDraftController.markCreatedNotSubmitted(
          'ACC-PINV-2026-0002',
        ),
      ).called(1);
      verify(() => popCartController.clear()).called(1);
      verify(() => checkoutDraftController.clear()).called(1);
    });

    test('submit strips batch data for items that do not support batch tracking', () async {
      final PopCheckoutFlowController controller = buildController();
      List<PurchaseInvoiceLineInput>? capturedLines;

      when(
        () => purchaseInvoicesController.createPurchaseInvoiceAndReturnId(
          supplier: any(named: 'supplier'),
          company: any(named: 'company'),
          postingDate: any(named: 'postingDate'),
          dueDate: any(named: 'dueDate'),
          currency: any(named: 'currency'),
          isPaid: any(named: 'isPaid'),
          paymentMode: any(named: 'paymentMode'),
          cashBankAccount: any(named: 'cashBankAccount'),
          paymentAmount: any(named: 'paymentAmount'),
          warehouse: any(named: 'warehouse'),
          lines: captureAny(named: 'lines'),
        ),
      ).thenAnswer((Invocation invocation) async {
        capturedLines =
            invocation.namedArguments[#lines] as List<PurchaseInvoiceLineInput>;
        return const PurchaseInvoiceCreateResult(
          invoiceId: 'ACC-PINV-2026-0003',
        );
      });
      when(
        () => purchaseInvoicesController.submitPurchaseInvoice(
          'ACC-PINV-2026-0003',
        ),
      ).thenAnswer((_) async => null);

      final PopCheckoutFlowResult result = await controller.submit(
        cartEntries: <PopCartEntry>[
          buildPopCartEntry(
            batchNo: 'BATCH-NEW-01',
            expiryDate: '2028-03-23',
          ),
        ],
        checkoutDraft: buildCheckoutDraft(),
      );

      expect(result.type, PopCheckoutFlowResultType.success);
      expect(capturedLines, isNotNull);
      expect(capturedLines!.single.batchNo, isEmpty);
      expect(capturedLines!.single.expiryDate, isNull);
    });
  });
}

PopCatalogItem buildPopCatalogItem({
  String id = 'ITEM-001',
  String label = 'Wireless mouse',
  String itemCode = 'IT-677',
  String stockUom = 'Unit',
  String? barcode = '4897022620240',
  String? currency = 'MMK',
  double? suggestedRate = 3500,
  bool hasBatchNo = false,
  bool createNewBatch = false,
  bool hasExpiryDate = false,
}) {
  return PopCatalogItem(
    id: id,
    label: label,
    itemCode: itemCode,
    stockUom: stockUom,
    barcode: barcode,
    currency: currency,
    suggestedRate: suggestedRate,
    hasBatchNo: hasBatchNo,
    createNewBatch: createNewBatch,
    hasExpiryDate: hasExpiryDate,
  );
}

PopCartEntry buildPopCartEntry({
  String id = 'cart-1',
  PopCatalogItem? item,
  String uom = 'Unit',
  double conversionFactor = 1,
  String batchNo = '',
  String serialNo = '',
  String expiryDate = '',
  double qty = 1,
  double rate = 3500,
}) {
  return PopCartEntry(
    id: id,
    item: item ?? buildPopCatalogItem(),
    uom: uom,
    conversionFactor: conversionFactor,
    batchNo: batchNo,
    serialNo: serialNo,
    expiryDate: expiryDate,
    qty: qty,
    rate: rate,
  );
}

PopCheckoutDraft buildCheckoutDraft({
  String supplier = 'BT Supplier',
  String company = 'BCN Trading',
  String warehouse = 'Stores - BT',
  String postingDate = '2026-04-03',
  String dueDate = '2026-04-03',
  String currency = 'MMK',
  bool isPaid = false,
  String paymentMode = '',
  String cashBankAccount = '',
  double paidAmount = 0,
  PopCheckoutStatus status = PopCheckoutStatus.open,
  String serverInvoiceId = '',
}) {
  return PopCheckoutDraft(
    supplier: supplier,
    company: company,
    warehouse: warehouse,
    postingDate: postingDate,
    dueDate: dueDate,
    currency: currency,
    isPaid: isPaid,
    paymentMode: paymentMode,
    cashBankAccount: cashBankAccount,
    paidAmount: paidAmount,
    status: status,
    serverInvoiceId: serverInvoiceId,
  );
}
