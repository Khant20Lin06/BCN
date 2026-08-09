import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:erpnext_mobile/core/error/failure.dart';
import 'package:erpnext_mobile/features/items/domain/entities/item_batch_option.dart';
import 'package:erpnext_mobile/features/pos/domain/entities/pos_cart_models.dart';
import 'package:erpnext_mobile/features/pos/presentation/controllers/pos_cart_controller.dart';
import 'package:erpnext_mobile/features/pos/presentation/controllers/pos_checkout_draft_controller.dart';
import 'package:erpnext_mobile/features/pos/presentation/controllers/pos_checkout_flow_controller.dart';
import 'package:erpnext_mobile/features/pos_profiles/domain/entities/pos_profile_entity.dart';
import 'package:erpnext_mobile/features/pos_profiles/presentation/controllers/pos_profiles_controller.dart';
import 'package:erpnext_mobile/features/sales_invoices/presentation/controllers/sales_invoices_controller.dart';

import '../../../../test_helpers/pos_test_fixtures.dart';

class _MockSalesInvoicesController extends Mock
    implements SalesInvoicesController {}

class _MockPosProfilesController extends Mock
    implements PosProfilesController {}

class _MockPosCartController extends Mock implements PosCartController {}

class _MockPosCheckoutDraftController extends Mock
    implements PosCheckoutDraftController {}

void main() {
  late _MockSalesInvoicesController salesInvoicesController;
  late _MockPosProfilesController posProfilesController;
  late _MockPosCartController posCartController;
  late _MockPosCheckoutDraftController checkoutDraftController;

  setUpAll(() {
    registerFallbackValue(const <SalesInvoiceLineInput>[]);
    registerFallbackValue(<String>[]);
    registerFallbackValue(const <PosCartEntry>[]);
  });

  setUp(() {
    salesInvoicesController = _MockSalesInvoicesController();
    posProfilesController = _MockPosProfilesController();
    posCartController = _MockPosCartController();
    checkoutDraftController = _MockPosCheckoutDraftController();

    when(() => posCartController.clear()).thenAnswer((_) async {});
    when(
      () => posCartController.replaceEntries(
        any(),
        markOpen: any(named: 'markOpen'),
      ),
    ).thenAnswer((_) async {});
    when(() => checkoutDraftController.clear()).thenAnswer((_) async {});
    when(
      () => checkoutDraftController.markCreatedNotSubmitted(any()),
    ).thenAnswer((_) async {});
    when(
      () => checkoutDraftController.markSubmitFailed(any()),
    ).thenAnswer((_) async {});
    when(
      () => salesInvoicesController.fetchItemRateMap(
        priceList: any(named: 'priceList'),
        itemCodes: any(named: 'itemCodes'),
        postingDate: any(named: 'postingDate'),
      ),
    ).thenAnswer((_) async => const <String, Map<String, double>>{});
    when(
      () => salesInvoicesController.fetchValidBatchOptions(
        itemCode: any(named: 'itemCode'),
        warehouse: any(named: 'warehouse'),
        postingDate: any(named: 'postingDate'),
        qty: any(named: 'qty'),
      ),
    ).thenAnswer(
      (_) async => const <ItemBatchOption>[ItemBatchOption(batchNo: 'A8FBDF5')],
    );
  });

  PosCheckoutFlowController buildController({
    String username = testPosUserKey,
  }) {
    return PosCheckoutFlowController(
      salesInvoicesController: salesInvoicesController,
      posProfilesController: posProfilesController,
      posCartController: posCartController,
      checkoutDraftController: checkoutDraftController,
      username: username,
    );
  }

  group('PosCheckoutFlowController.retryPendingSubmit', () {
    test('returns validation error when no invoice id exists', () async {
      final controller = buildController();
      final PosCheckoutFlowResult result = await controller.retryPendingSubmit(
        buildCheckoutDraft(
          status: PosCheckoutStatus.submitFailed,
          serverInvoiceId: '',
        ),
      );

      expect(result.type, PosCheckoutFlowResultType.validationError);
      expect(result.message, 'No draft invoice found to retry.');
      verifyNever(() => salesInvoicesController.submitSalesInvoice(any()));
    });

    test(
      'marks submit failed and returns failure when retry submit fails',
      () async {
        final controller = buildController();
        const Failure submitFailure = ServerFailure(message: 'Submit blocked.');
        when(
          () =>
              salesInvoicesController.submitSalesInvoice('ACC-SINV-2026-0001'),
        ).thenAnswer((_) async => submitFailure);

        final PosCheckoutFlowResult result = await controller
            .retryPendingSubmit(
              buildCheckoutDraft(
                status: PosCheckoutStatus.submitFailed,
                serverInvoiceId: 'ACC-SINV-2026-0001',
              ),
            );

        expect(result.type, PosCheckoutFlowResultType.failure);
        expect(result.failure, submitFailure);
        verify(
          () => checkoutDraftController.markSubmitFailed('ACC-SINV-2026-0001'),
        ).called(1);
        verifyNever(() => posCartController.clear());
        verifyNever(() => checkoutDraftController.clear());
      },
    );

    test('clears cart and draft when retry submit succeeds', () async {
      final controller = buildController();
      when(
        () => salesInvoicesController.submitSalesInvoice('ACC-SINV-2026-0002'),
      ).thenAnswer((_) async => null);

      final PosCheckoutFlowResult result = await controller.retryPendingSubmit(
        buildCheckoutDraft(
          status: PosCheckoutStatus.submitFailed,
          serverInvoiceId: 'ACC-SINV-2026-0002',
        ),
      );

      expect(result.type, PosCheckoutFlowResultType.success);
      expect(result.invoiceId, 'ACC-SINV-2026-0002');
      verify(() => posCartController.clear()).called(1);
      verify(() => checkoutDraftController.clear()).called(1);
    });
  });

  group('PosCheckoutFlowController.confirmPayment', () {
    test('returns validation error for empty cart', () async {
      final controller = buildController();

      final PosCheckoutFlowResult result = await controller.confirmPayment(
        cartEntries: const <PosCartEntry>[],
        checkoutDraft: buildCheckoutDraft(customer: 'Walk In'),
        paymentMode: 'Cash',
      );

      expect(result.type, PosCheckoutFlowResultType.validationError);
      expect(
        result.message,
        'Cart is empty. Add items before confirming payment.',
      );
    });

    test('returns validation error for empty pay method', () async {
      final controller = buildController();

      final PosCheckoutFlowResult result = await controller.confirmPayment(
        cartEntries: <PosCartEntry>[buildPosCartEntry()],
        checkoutDraft: buildCheckoutDraft(customer: 'Walk In'),
        paymentMode: '   ',
      );

      expect(result.type, PosCheckoutFlowResultType.validationError);
      expect(result.message, 'Select a pay method before confirming payment.');
    });

    test('delegates pending submit checkout to retry flow', () async {
      final controller = buildController();
      when(
        () => salesInvoicesController.submitSalesInvoice('ACC-SINV-2026-0099'),
      ).thenAnswer((_) async => null);

      final PosCheckoutFlowResult result = await controller.confirmPayment(
        cartEntries: <PosCartEntry>[buildPosCartEntry()],
        checkoutDraft: buildCheckoutDraft(
          customer: 'Walk In',
          status: PosCheckoutStatus.submitFailed,
          serverInvoiceId: 'ACC-SINV-2026-0099',
        ),
        paymentMode: 'Cash',
      );

      expect(result.type, PosCheckoutFlowResultType.success);
      expect(result.invoiceId, 'ACC-SINV-2026-0099');
      verify(
        () => salesInvoicesController.submitSalesInvoice('ACC-SINV-2026-0099'),
      ).called(1);
    });

    test(
      'returns validation error when customer is missing after POS profile fallback',
      () async {
        final controller = buildController();
        when(
          () =>
              posProfilesController.getDefaultPosProfileForUser(testPosUserKey),
        ).thenAnswer((_) async => null);

        final PosCheckoutFlowResult result = await controller.confirmPayment(
          cartEntries: <PosCartEntry>[buildPosCartEntry()],
          checkoutDraft: buildCheckoutDraft(
            customer: '',
            warehouse: 'Stores - BT',
          ),
          paymentMode: 'Cash',
        );

        expect(result.type, PosCheckoutFlowResultType.validationError);
        expect(result.message, 'Customer is required for POS checkout.');
      },
    );

    test(
      'returns validation error when warehouse is missing after POS profile fallback',
      () async {
        final controller = buildController();
        when(
          () =>
              posProfilesController.getDefaultPosProfileForUser(testPosUserKey),
        ).thenAnswer(
          (_) async => const PosProfileEntity(
            id: 'POS-1',
            company: 'BCN Trading',
            warehouse: '',
            priceList: 'Standard Selling',
            currency: 'MMK',
            customer: 'Walk In',
            defaultUsers: <String>[testPosUserKey],
            modeOfPayment: 'Cash',
            writeOffAccount: '',
            writeOffCostCenter: '',
            writeOffLimit: 0,
            disabled: false,
          ),
        );

        final PosCheckoutFlowResult result = await controller.confirmPayment(
          cartEntries: <PosCartEntry>[buildPosCartEntry()],
          checkoutDraft: buildCheckoutDraft(customer: '', warehouse: ''),
          paymentMode: 'Cash',
        );

        expect(result.type, PosCheckoutFlowResultType.validationError);
        expect(
          result.message,
          'Warehouse is required. Choose one or configure a default POS Profile warehouse.',
        );
      },
    );

    test(
      'returns validation error when profile currency or price list is missing',
      () async {
        final controller = buildController();
        when(
          () =>
              posProfilesController.getDefaultPosProfileForUser(testPosUserKey),
        ).thenAnswer(
          (_) async => const PosProfileEntity(
            id: 'POS-2',
            company: 'BCN Trading',
            warehouse: 'Stores - BT',
            priceList: '',
            currency: 'MMK',
            customer: 'Walk In',
            defaultUsers: <String>[testPosUserKey],
            modeOfPayment: 'Cash',
            writeOffAccount: '',
            writeOffCostCenter: '',
            writeOffLimit: 0,
            disabled: false,
          ),
        );

        final PosCheckoutFlowResult result = await controller.confirmPayment(
          cartEntries: <PosCartEntry>[buildPosCartEntry()],
          checkoutDraft: buildCheckoutDraft(customer: '', warehouse: ''),
          paymentMode: 'Cash',
        );

        expect(result.type, PosCheckoutFlowResultType.validationError);
        expect(
          result.message,
          'POS Profile is missing currency or selling price list. Please configure the default POS Profile for this user.',
        );
      },
    );

    test(
      'prefers draft price list and forwards the selected campaign',
      () async {
        final controller = buildController();
        String? capturedPriceList;
        String? capturedCampaign;
        double? capturedPaymentAmount;
        List<SalesInvoiceLineInput>? capturedLines;

        when(
          () =>
              posProfilesController.getDefaultPosProfileForUser(testPosUserKey),
        ).thenAnswer(
          (_) async => const PosProfileEntity(
            id: 'POS-DRAFT-PRICE',
            company: 'BCN Trading',
            warehouse: 'Stores - BT',
            priceList: 'Standard Selling',
            currency: 'MMK',
            customer: 'Walk In',
            defaultUsers: <String>[testPosUserKey],
            modeOfPayment: 'Cash',
            writeOffAccount: '',
            writeOffCostCenter: '',
            writeOffLimit: 0,
            disabled: false,
          ),
        );
        when(
          () => salesInvoicesController.fetchItemRateMap(
            priceList: 'Retail Selling',
            itemCodes: any(named: 'itemCodes'),
            postingDate: any(named: 'postingDate'),
          ),
        ).thenAnswer(
          (_) async => const <String, Map<String, double>>{
            'ITEM-001': <String, double>{'card': 3500},
          },
        );
        when(
          () => salesInvoicesController.validateStockAvailability(
            warehouse: any(named: 'warehouse'),
            lines: any(named: 'lines'),
          ),
        ).thenAnswer(
          (_) async => const SalesInvoiceStockValidationResult.valid(),
        );
        when(
          () => salesInvoicesController.createSalesInvoiceWithResult(
            isReturn: any(named: 'isReturn'),
            returnAgainst: any(named: 'returnAgainst'),
            customer: any(named: 'customer'),
            postingDate: any(named: 'postingDate'),
            currency: any(named: 'currency'),
            priceList: any(named: 'priceList'),
            campaign: any(named: 'campaign'),
            sourceWarehouse: any(named: 'sourceWarehouse'),
            updateStock: any(named: 'updateStock'),
            isPos: any(named: 'isPos'),
            paymentMode: any(named: 'paymentMode'),
            paymentAmount: any(named: 'paymentAmount'),
            company: any(named: 'company'),
            posProfile: any(named: 'posProfile'),
            paymentAccount: any(named: 'paymentAccount'),
            customerEmail: any(named: 'customerEmail'),
            customerPhoneNumber: any(named: 'customerPhoneNumber'),
            lines: any(named: 'lines'),
          ),
        ).thenAnswer((Invocation invocation) async {
          capturedPriceList = invocation.namedArguments[#priceList] as String;
          capturedCampaign = invocation.namedArguments[#campaign] as String;
          capturedPaymentAmount =
              invocation.namedArguments[#paymentAmount] as double;
          capturedLines =
              invocation.namedArguments[#lines] as List<SalesInvoiceLineInput>;
          return const SalesInvoiceCreateResult(
            invoiceId: 'ACC-SINV-2026-0105',
          );
        });
        when(
          () =>
              salesInvoicesController.submitSalesInvoice('ACC-SINV-2026-0105'),
        ).thenAnswer((_) async => null);

        final PosCheckoutFlowResult result = await controller.confirmPayment(
          cartEntries: <PosCartEntry>[
            buildPosCartEntry(
              price: 3430,
              originalPrice: 3500,
              discountPercentage: 2,
            ),
          ],
          checkoutDraft: buildCheckoutDraft(
            customer: '',
            warehouse: '',
            priceList: 'Retail Selling',
            campaign: 'Way Retail',
          ),
          paymentMode: 'Cash',
        );

        expect(result.type, PosCheckoutFlowResultType.success);
        expect(capturedPriceList, 'Retail Selling');
        expect(capturedCampaign, 'Way Retail');
        expect(capturedPaymentAmount, 3430);
        expect(capturedLines, hasLength(1));
        expect(capturedLines!.single.rate, 3430);
        verify(
          () => salesInvoicesController.fetchItemRateMap(
            priceList: 'Retail Selling',
            itemCodes: any(named: 'itemCodes'),
            postingDate: any(named: 'postingDate'),
          ),
        ).called(1);
      },
    );

    test(
      'updates changed prices and blocks checkout until user reviews cart',
      () async {
        final controller = buildController();
        final PosCartEntry cartEntry = buildPosCartEntry(price: 3500);
        when(
          () =>
              posProfilesController.getDefaultPosProfileForUser(testPosUserKey),
        ).thenAnswer(
          (_) async => const PosProfileEntity(
            id: 'POS-PRICE',
            company: 'BCN Trading',
            warehouse: 'Stores - BT',
            priceList: 'Standard Selling',
            currency: 'MMK',
            customer: 'Walk In',
            defaultUsers: <String>[testPosUserKey],
            modeOfPayment: 'Cash',
            writeOffAccount: '',
            writeOffCostCenter: '',
            writeOffLimit: 0,
            disabled: false,
          ),
        );
        when(
          () => salesInvoicesController.fetchItemRateMap(
            priceList: 'Standard Selling',
            itemCodes: any(named: 'itemCodes'),
            postingDate: any(named: 'postingDate'),
          ),
        ).thenAnswer(
          (_) async => const <String, Map<String, double>>{
            'ITEM-001': <String, double>{'card': 4200},
          },
        );
        when(
          () => salesInvoicesController.fetchValidBatchOptions(
            itemCode: 'ITEM-001',
            warehouse: 'Stores - BT',
            postingDate: '2026-03-28',
            qty: 1,
          ),
        ).thenAnswer(
          (_) async => const <ItemBatchOption>[
            ItemBatchOption(batchNo: 'A8FBDF5'),
          ],
        );

        final PosCheckoutFlowResult result = await controller.confirmPayment(
          cartEntries: <PosCartEntry>[cartEntry],
          checkoutDraft: buildCheckoutDraft(customer: '', warehouse: ''),
          paymentMode: 'Cash',
        );

        expect(result.type, PosCheckoutFlowResultType.validationError);
        expect(
          result.message,
          'Cart prices were updated. Review highlighted lines and confirm payment again.',
        );
        final VerificationResult captured = verify(
          () => posCartController.replaceEntries(captureAny(), markOpen: false),
        );
        final List<PosCartEntry> replacedEntries =
            captured.captured.single as List<PosCartEntry>;
        expect(replacedEntries.single.price, 4200);
        expect(
          replacedEntries.single.revalidationWarning,
          contains('Price updated to MMK 4,200.00.'),
        );
        verifyNever(
          () => salesInvoicesController.validateStockAvailability(
            warehouse: any(named: 'warehouse'),
            lines: any(named: 'lines'),
          ),
        );
      },
    );

    test('marks invalid batch lines and blocks checkout', () async {
      final controller = buildController();
      final PosCartEntry cartEntry = buildPosCartEntry(batchNo: 'OLD-BATCH');
      when(
        () => posProfilesController.getDefaultPosProfileForUser(testPosUserKey),
      ).thenAnswer(
        (_) async => const PosProfileEntity(
          id: 'POS-BATCH',
          company: 'BCN Trading',
          warehouse: 'Stores - BT',
          priceList: 'Standard Selling',
          currency: 'MMK',
          customer: 'Walk In',
          defaultUsers: <String>[testPosUserKey],
          modeOfPayment: 'Cash',
          writeOffAccount: '',
          writeOffCostCenter: '',
          writeOffLimit: 0,
          disabled: false,
        ),
      );
      when(
        () => salesInvoicesController.fetchValidBatchOptions(
          itemCode: 'ITEM-001',
          warehouse: 'Stores - BT',
          postingDate: '2026-03-28',
          qty: 1,
        ),
      ).thenAnswer(
        (_) async => const <ItemBatchOption>[
          ItemBatchOption(batchNo: 'NEW-BATCH'),
        ],
      );

      final PosCheckoutFlowResult result = await controller.confirmPayment(
        cartEntries: <PosCartEntry>[cartEntry],
        checkoutDraft: buildCheckoutDraft(customer: '', warehouse: ''),
        paymentMode: 'Cash',
      );

      expect(result.type, PosCheckoutFlowResultType.validationError);
      expect(
        result.message,
        'Some cart batches are no longer valid. Review highlighted lines before checkout.',
      );
      final VerificationResult captured = verify(
        () => posCartController.replaceEntries(captureAny(), markOpen: false),
      );
      final List<PosCartEntry> replacedEntries =
          captured.captured.single as List<PosCartEntry>;
      expect(replacedEntries.single.batchNo, 'OLD-BATCH');
      expect(
        replacedEntries.single.revalidationWarning,
        contains('Selected batch is no longer available.'),
      );
      verifyNever(
        () => salesInvoicesController.validateStockAvailability(
          warehouse: any(named: 'warehouse'),
          lines: any(named: 'lines'),
        ),
      );
    });

    test('returns validation error when stock validation fails', () async {
      final controller = buildController();
      when(
        () => posProfilesController.getDefaultPosProfileForUser(testPosUserKey),
      ).thenAnswer(
        (_) async => const PosProfileEntity(
          id: 'POS-3',
          company: 'BCN Trading',
          warehouse: 'Stores - BT',
          priceList: 'Standard Selling',
          currency: 'MMK',
          customer: 'Walk In',
          defaultUsers: <String>[testPosUserKey],
          modeOfPayment: 'Cash',
          writeOffAccount: '',
          writeOffCostCenter: '',
          writeOffLimit: 0,
          disabled: false,
        ),
      );
      when(
        () => salesInvoicesController.validateStockAvailability(
          warehouse: any(named: 'warehouse'),
          lines: any(named: 'lines'),
        ),
      ).thenAnswer(
        (_) async => const SalesInvoiceStockValidationResult.invalid(
          'Insufficient stock for ITEM-001.',
        ),
      );

      final PosCheckoutFlowResult result = await controller.confirmPayment(
        cartEntries: <PosCartEntry>[buildPosCartEntry()],
        checkoutDraft: buildCheckoutDraft(customer: '', warehouse: ''),
        paymentMode: 'Cash',
      );

      expect(result.type, PosCheckoutFlowResultType.validationError);
      expect(result.message, 'Insufficient stock for ITEM-001.');
      verifyNever(
        () => salesInvoicesController.createSalesInvoiceWithResult(
          isReturn: any(named: 'isReturn'),
          returnAgainst: any(named: 'returnAgainst'),
          customer: any(named: 'customer'),
          postingDate: any(named: 'postingDate'),
          currency: any(named: 'currency'),
          priceList: any(named: 'priceList'),
          campaign: any(named: 'campaign'),
          sourceWarehouse: any(named: 'sourceWarehouse'),
          updateStock: any(named: 'updateStock'),
          isPos: any(named: 'isPos'),
          paymentMode: any(named: 'paymentMode'),
          paymentAmount: any(named: 'paymentAmount'),
          company: any(named: 'company'),
          posProfile: any(named: 'posProfile'),
          paymentAccount: any(named: 'paymentAccount'),
          customerEmail: any(named: 'customerEmail'),
          customerPhoneNumber: any(named: 'customerPhoneNumber'),
          lines: any(named: 'lines'),
        ),
      );
    });

    test(
      'submits return checkout with negative lines and skips stock validation',
      () async {
        final controller = buildController();
        bool? capturedIsReturn;
        String? capturedReturnAgainst;
        double? capturedPaymentAmount;
        List<SalesInvoiceLineInput>? capturedLines;

        when(
          () =>
              posProfilesController.getDefaultPosProfileForUser(testPosUserKey),
        ).thenAnswer(
          (_) async => const PosProfileEntity(
            id: 'POS-RETURN',
            company: 'BCN Trading',
            warehouse: 'Stores - BT',
            priceList: 'Standard Selling',
            currency: 'MMK',
            customer: 'Walk In',
            defaultUsers: <String>[testPosUserKey],
            modeOfPayment: 'Cash',
            writeOffAccount: '',
            writeOffCostCenter: '',
            writeOffLimit: 0,
            disabled: false,
          ),
        );
        when(
          () => salesInvoicesController.createSalesInvoiceWithResult(
            isReturn: any(named: 'isReturn'),
            returnAgainst: any(named: 'returnAgainst'),
            customer: any(named: 'customer'),
            postingDate: any(named: 'postingDate'),
            currency: any(named: 'currency'),
            priceList: any(named: 'priceList'),
            campaign: any(named: 'campaign'),
            sourceWarehouse: any(named: 'sourceWarehouse'),
            updateStock: any(named: 'updateStock'),
            isPos: any(named: 'isPos'),
            paymentMode: any(named: 'paymentMode'),
            paymentAmount: any(named: 'paymentAmount'),
            company: any(named: 'company'),
            posProfile: any(named: 'posProfile'),
            paymentAccount: any(named: 'paymentAccount'),
            customerEmail: any(named: 'customerEmail'),
            customerPhoneNumber: any(named: 'customerPhoneNumber'),
            lines: any(named: 'lines'),
          ),
        ).thenAnswer((Invocation invocation) async {
          capturedIsReturn = invocation.namedArguments[#isReturn] as bool;
          capturedReturnAgainst =
              invocation.namedArguments[#returnAgainst] as String?;
          capturedPaymentAmount =
              invocation.namedArguments[#paymentAmount] as double?;
          capturedLines =
              invocation.namedArguments[#lines] as List<SalesInvoiceLineInput>;
          return const SalesInvoiceCreateResult(invoiceId: 'ACC-SINV-RET-0001');
        });
        when(
          () => salesInvoicesController.submitSalesInvoice('ACC-SINV-RET-0001'),
        ).thenAnswer((_) async => null);

        final PosCheckoutFlowResult result = await controller.confirmPayment(
          cartEntries: <PosCartEntry>[
            buildPosCartEntry(
              item: buildTestItem(
                id: 'RET-ITEM-001',
                itemCode: 'RET-ITEM-001',
                hasBatchNo: false,
              ),
              uom: 'Nos',
              conversionFactor: 1,
              batchNo: '',
              expiryDate: '',
              qty: 2,
              price: 4500,
            ),
          ],
          checkoutDraft: buildCheckoutDraft(
            customer: 'Walk In',
            warehouse: 'Stores - BT',
            priceList: 'Standard Selling',
            status: PosCheckoutStatus.returnOpen,
            returnAgainstInvoiceId: 'ACC-SINV-2026-0042',
          ),
          paymentMode: 'Cash',
        );

        expect(result.type, PosCheckoutFlowResultType.success);
        expect(capturedIsReturn, isTrue);
        expect(capturedReturnAgainst, 'ACC-SINV-2026-0042');
        expect(capturedPaymentAmount, -9000);
        expect(capturedLines, isNotNull);
        expect(capturedLines, hasLength(1));
        expect(capturedLines!.single.qty, -2);
        expect(capturedLines!.single.itemCode, 'RET-ITEM-001');
        verifyNever(
          () => salesInvoicesController.fetchItemRateMap(
            priceList: any(named: 'priceList'),
            itemCodes: any(named: 'itemCodes'),
            postingDate: any(named: 'postingDate'),
          ),
        );
        verifyNever(
          () => salesInvoicesController.fetchValidBatchOptions(
            itemCode: any(named: 'itemCode'),
            warehouse: any(named: 'warehouse'),
            postingDate: any(named: 'postingDate'),
            qty: any(named: 'qty'),
          ),
        );
        verifyNever(
          () => salesInvoicesController.validateStockAvailability(
            warehouse: any(named: 'warehouse'),
            lines: any(named: 'lines'),
          ),
        );
      },
    );

    test('returns failure when create invoice fails', () async {
      final controller = buildController();
      const Failure createFailure = ValidationFailure(
        message: 'ERP rejected invoice.',
      );
      when(
        () => posProfilesController.getDefaultPosProfileForUser(testPosUserKey),
      ).thenAnswer(
        (_) async => const PosProfileEntity(
          id: 'POS-4',
          company: 'BCN Trading',
          warehouse: 'Stores - BT',
          priceList: 'Standard Selling',
          currency: 'MMK',
          customer: 'Walk In',
          defaultUsers: <String>[testPosUserKey],
          modeOfPayment: 'Cash',
          writeOffAccount: '',
          writeOffCostCenter: '',
          writeOffLimit: 0,
          disabled: false,
        ),
      );
      when(
        () => salesInvoicesController.validateStockAvailability(
          warehouse: any(named: 'warehouse'),
          lines: any(named: 'lines'),
        ),
      ).thenAnswer(
        (_) async => const SalesInvoiceStockValidationResult.valid(),
      );
      when(
        () => salesInvoicesController.createSalesInvoiceWithResult(
          isReturn: any(named: 'isReturn'),
          returnAgainst: any(named: 'returnAgainst'),
          customer: any(named: 'customer'),
          postingDate: any(named: 'postingDate'),
          currency: any(named: 'currency'),
          priceList: any(named: 'priceList'),
          campaign: any(named: 'campaign'),
          sourceWarehouse: any(named: 'sourceWarehouse'),
          updateStock: any(named: 'updateStock'),
          isPos: any(named: 'isPos'),
          paymentMode: any(named: 'paymentMode'),
          paymentAmount: any(named: 'paymentAmount'),
          company: any(named: 'company'),
          posProfile: any(named: 'posProfile'),
          paymentAccount: any(named: 'paymentAccount'),
          customerEmail: any(named: 'customerEmail'),
          customerPhoneNumber: any(named: 'customerPhoneNumber'),
          lines: any(named: 'lines'),
        ),
      ).thenAnswer(
        (_) async => const SalesInvoiceCreateResult(failure: createFailure),
      );

      final PosCheckoutFlowResult result = await controller.confirmPayment(
        cartEntries: <PosCartEntry>[buildPosCartEntry()],
        checkoutDraft: buildCheckoutDraft(customer: '', warehouse: ''),
        paymentMode: 'Cash',
      );

      expect(result.type, PosCheckoutFlowResultType.failure);
      expect(result.failure, createFailure);
      verifyNever(() => checkoutDraftController.markCreatedNotSubmitted(any()));
      verifyNever(() => posCartController.clear());
      verifyNever(() => checkoutDraftController.clear());
    });

    test('marks created then submit failed when submit step fails', () async {
      final controller = buildController();
      const Failure submitFailure = ServerFailure(message: 'Submit failed.');
      when(
        () => posProfilesController.getDefaultPosProfileForUser(testPosUserKey),
      ).thenAnswer(
        (_) async => const PosProfileEntity(
          id: 'POS-5',
          company: 'BCN Trading',
          warehouse: 'Stores - BT',
          priceList: 'Standard Selling',
          currency: 'MMK',
          customer: 'Walk In',
          defaultUsers: <String>[testPosUserKey],
          modeOfPayment: 'Cash',
          writeOffAccount: '',
          writeOffCostCenter: '',
          writeOffLimit: 0,
          disabled: false,
        ),
      );
      when(
        () => salesInvoicesController.validateStockAvailability(
          warehouse: any(named: 'warehouse'),
          lines: any(named: 'lines'),
        ),
      ).thenAnswer(
        (_) async => const SalesInvoiceStockValidationResult.valid(),
      );
      when(
        () => salesInvoicesController.createSalesInvoiceWithResult(
          isReturn: any(named: 'isReturn'),
          returnAgainst: any(named: 'returnAgainst'),
          customer: any(named: 'customer'),
          postingDate: any(named: 'postingDate'),
          currency: any(named: 'currency'),
          priceList: any(named: 'priceList'),
          campaign: any(named: 'campaign'),
          sourceWarehouse: any(named: 'sourceWarehouse'),
          updateStock: any(named: 'updateStock'),
          isPos: any(named: 'isPos'),
          paymentMode: any(named: 'paymentMode'),
          paymentAmount: any(named: 'paymentAmount'),
          company: any(named: 'company'),
          posProfile: any(named: 'posProfile'),
          paymentAccount: any(named: 'paymentAccount'),
          customerEmail: any(named: 'customerEmail'),
          customerPhoneNumber: any(named: 'customerPhoneNumber'),
          lines: any(named: 'lines'),
        ),
      ).thenAnswer(
        (_) async =>
            const SalesInvoiceCreateResult(invoiceId: 'ACC-SINV-2026-0100'),
      );
      when(
        () => salesInvoicesController.submitSalesInvoice('ACC-SINV-2026-0100'),
      ).thenAnswer((_) async => submitFailure);

      final PosCheckoutFlowResult result = await controller.confirmPayment(
        cartEntries: <PosCartEntry>[buildPosCartEntry()],
        checkoutDraft: buildCheckoutDraft(customer: '', warehouse: ''),
        paymentMode: 'Cash',
      );

      expect(result.type, PosCheckoutFlowResultType.draftCreatedPendingSubmit);
      expect(result.invoiceId, 'ACC-SINV-2026-0100');
      expect(result.message, contains('ACC-SINV-2026-0100'));
      verify(
        () => checkoutDraftController.markCreatedNotSubmitted(
          'ACC-SINV-2026-0100',
        ),
      ).called(1);
      verify(
        () => checkoutDraftController.markSubmitFailed('ACC-SINV-2026-0100'),
      ).called(1);
      verifyNever(() => posCartController.clear());
      verifyNever(() => checkoutDraftController.clear());
    });

    test(
      'clears cart and draft on successful checkout and maps line payload',
      () async {
        final controller = buildController();
        List<SalesInvoiceLineInput>? capturedLines;
        String? capturedCustomerEmail;
        String? capturedCustomerPhoneNumber;

        when(
          () =>
              posProfilesController.getDefaultPosProfileForUser(testPosUserKey),
        ).thenAnswer(
          (_) async => const PosProfileEntity(
            id: 'POS-6',
            company: 'BCN Trading',
            warehouse: 'Stores - BT',
            priceList: 'Standard Selling',
            currency: 'MMK',
            customer: 'Walk In',
            defaultUsers: <String>[testPosUserKey],
            modeOfPayment: 'Cash',
            writeOffAccount: '',
            writeOffCostCenter: '',
            writeOffLimit: 0,
            disabled: false,
          ),
        );
        when(
          () => salesInvoicesController.validateStockAvailability(
            warehouse: any(named: 'warehouse'),
            lines: any(named: 'lines'),
          ),
        ).thenAnswer(
          (_) async => const SalesInvoiceStockValidationResult.valid(),
        );
        when(
          () => salesInvoicesController.createSalesInvoiceWithResult(
            isReturn: any(named: 'isReturn'),
            returnAgainst: any(named: 'returnAgainst'),
            customer: any(named: 'customer'),
            postingDate: any(named: 'postingDate'),
            currency: any(named: 'currency'),
            priceList: any(named: 'priceList'),
            campaign: any(named: 'campaign'),
            sourceWarehouse: any(named: 'sourceWarehouse'),
            updateStock: any(named: 'updateStock'),
            isPos: any(named: 'isPos'),
            paymentMode: any(named: 'paymentMode'),
            paymentAmount: any(named: 'paymentAmount'),
            company: any(named: 'company'),
            posProfile: any(named: 'posProfile'),
            paymentAccount: any(named: 'paymentAccount'),
            customerEmail: any(named: 'customerEmail'),
            customerPhoneNumber: any(named: 'customerPhoneNumber'),
            lines: captureAny(named: 'lines'),
          ),
        ).thenAnswer((Invocation invocation) async {
          capturedLines =
              invocation.namedArguments[#lines] as List<SalesInvoiceLineInput>;
          capturedCustomerEmail =
              invocation.namedArguments[#customerEmail] as String?;
          capturedCustomerPhoneNumber =
              invocation.namedArguments[#customerPhoneNumber] as String?;
          return const SalesInvoiceCreateResult(
            invoiceId: 'ACC-SINV-2026-0101',
          );
        });
        when(
          () =>
              salesInvoicesController.submitSalesInvoice('ACC-SINV-2026-0101'),
        ).thenAnswer((_) async => null);

        final PosCheckoutFlowResult result = await controller.confirmPayment(
          cartEntries: <PosCartEntry>[
            buildPosCartEntry(
              item: buildTestItem(itemCode: 'IT-677'),
              uom: 'Card',
              conversionFactor: 12,
              batchNo: 'A8FBDF5',
              expiryDate: '2028-03-23',
              qty: 2,
              price: 3500,
            ),
          ],
          checkoutDraft: buildCheckoutDraft(
            customer: '',
            warehouse: '',
            email: 'walkin@example.com',
            phoneNumber: '09123456789',
          ),
          paymentMode: 'Cash',
        );

        expect(result.type, PosCheckoutFlowResultType.success);
        expect(result.invoiceId, 'ACC-SINV-2026-0101');
        expect(capturedLines, isNotNull);
        expect(capturedLines, hasLength(1));
        expect(capturedLines!.single.itemCode, 'IT-677');
        expect(capturedLines!.single.uom, 'Card');
        expect(capturedLines!.single.conversionFactor, 12);
        expect(capturedLines!.single.batchNo, 'A8FBDF5');
        expect(capturedLines!.single.expiryDate, '2028-03-23');
        expect(capturedLines!.single.warehouse, 'Stores - BT');
        expect(capturedLines!.single.rate, 3500);
        expect(capturedCustomerEmail, 'walkin@example.com');
        expect(capturedCustomerPhoneNumber, '09123456789');
        verify(
          () => checkoutDraftController.markCreatedNotSubmitted(
            'ACC-SINV-2026-0101',
          ),
        ).called(1);
        verify(() => posCartController.clear()).called(1);
        verify(() => checkoutDraftController.clear()).called(1);
      },
    );
  });
}
