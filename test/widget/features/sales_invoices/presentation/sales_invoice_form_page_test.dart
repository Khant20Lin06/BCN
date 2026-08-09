import 'package:flutter/material.dart';
import 'package:erpnext_mobile/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:talker_flutter/talker_flutter.dart';

import 'package:erpnext_mobile/core/error/failure.dart';
import 'package:erpnext_mobile/core/feedback/app_message_overlay.dart';
import 'package:erpnext_mobile/core/network/frappe_api_client.dart';
import 'package:erpnext_mobile/core/permissions/app_permission_resolver.dart';
import 'package:erpnext_mobile/core/permissions/permission_flags.dart';
import 'package:erpnext_mobile/core/realtime/frappe_realtime_service.dart';
import 'package:erpnext_mobile/core/utils/either.dart';
import 'package:erpnext_mobile/features/auth/domain/entities/login_input.dart';
import 'package:erpnext_mobile/features/auth/domain/entities/session_entity.dart';
import 'package:erpnext_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:erpnext_mobile/features/auth/domain/usecases/get_session_usecase.dart';
import 'package:erpnext_mobile/features/auth/domain/usecases/login_usecase.dart';
import 'package:erpnext_mobile/features/auth/domain/usecases/logout_usecase.dart';
import 'package:erpnext_mobile/features/auth/domain/usecases/request_password_reset_usecase.dart';
import 'package:erpnext_mobile/features/auth/presentation/controllers/auth_controller.dart';
import 'package:erpnext_mobile/features/auth/presentation/state/auth_state.dart';
import 'package:erpnext_mobile/features/items/domain/entities/item_batch_option.dart';
import 'package:erpnext_mobile/features/items/domain/entities/item_transaction_meta.dart';
import 'package:erpnext_mobile/features/items/domain/entities/item_uom_row.dart';
import 'package:erpnext_mobile/features/sales_invoices/domain/entities/sales_invoice_entity.dart';
import 'package:erpnext_mobile/features/sales_invoices/presentation/controllers/sales_invoices_controller.dart';
import 'package:erpnext_mobile/features/sales_invoices/presentation/pages/sales_invoice_form_page.dart';

import '../../../../test_helpers/session_test_fixtures.dart';

class _MockFrappeApiClient extends Mock implements FrappeApiClient {}

class _FakeAuthRepository implements AuthRepository {
  const _FakeAuthRepository(this.session);

  final SessionEntity? session;

  @override
  Future<Either<Failure, SessionEntity?>> getSession() async {
    return Right<Failure, SessionEntity?>(session);
  }

  @override
  Future<Either<Failure, SessionEntity>> login(LoginInput input) async {
    return Right<Failure, SessionEntity>(
      session ??
          buildSession(
            username: input.email,
            permissions: <String, PermissionFlags>{
              AppModule.salesInvoices.key: fullCrudPermission,
            },
          ),
    );
  }

  @override
  Future<Either<Failure, void>> logout() async {
    return const Right<Failure, void>(null);
  }

  @override
  Future<Either<Failure, String>> requestPasswordReset(String email) async {
    return const Right<Failure, String>('sent');
  }
}

class _TestAuthController extends AuthController {
  _TestAuthController({required super.ref, required this.seededSession})
    : super(
        loginUseCase: LoginUseCase(_FakeAuthRepository(seededSession)),
        getSessionUseCase: GetSessionUseCase(
          _FakeAuthRepository(seededSession),
        ),
        logoutUseCase: LogoutUseCase(_FakeAuthRepository(seededSession)),
        requestPasswordResetUseCase: RequestPasswordResetUseCase(
          _FakeAuthRepository(seededSession),
        ),
      ) {
    state = seededSession == null
        ? const AuthState(status: AuthStatus.unauthenticated)
        : AuthState(status: AuthStatus.authenticated, session: seededSession);
  }

  final SessionEntity? seededSession;

  @override
  Future<void> initialize() async {
    state = seededSession == null
        ? const AuthState(status: AuthStatus.unauthenticated)
        : AuthState(status: AuthStatus.authenticated, session: seededSession);
  }
}

class _FakeFrappeRealtimeService extends FrappeRealtimeService {
  _FakeFrappeRealtimeService() : super(logger: Talker());

  @override
  Stream<FrappeRealtimeEvent> eventsForDoctype(String doctype) {
    return const Stream<FrappeRealtimeEvent>.empty();
  }

  @override
  Future<void> syncSession(SessionEntity? session) async {}

  @override
  Future<void> retainDoctype(String doctype) async {}

  @override
  Future<void> releaseDoctype(String doctype) async {}
}

class _TestSalesInvoicesController extends SalesInvoicesController {
  _TestSalesInvoicesController({
    required this.invoice,
    this.customerOptions = const <SalesInvoiceCustomerOption>[],
    this.modeOfPaymentOptions = const <String>['Cash'],
    this.itemMeta = const ItemTransactionMeta(
      itemCode: 'ITEM-001',
      uomRows: <ItemUomRow>[ItemUomRow(uom: 'Nos', conversionFactor: 1)],
      hasBatchNo: false,
      hasSerialNo: false,
      hasExpiryDate: false,
    ),
    this.itemRatesByUom = const <String, double>{'nos': 3500},
    this.stockValidationResult =
        const SalesInvoiceStockValidationResult.valid(),
  }) : super(_MockFrappeApiClient(), logger: Talker());

  final SalesInvoiceEntity invoice;
  final List<SalesInvoiceCustomerOption> customerOptions;
  final List<String> modeOfPaymentOptions;
  final ItemTransactionMeta itemMeta;
  final Map<String, double> itemRatesByUom;
  final SalesInvoiceStockValidationResult stockValidationResult;
  final List<String> currencyOptions = const <String>['MMK'];
  final List<String> priceListOptions = const <String>['Standard Selling'];
  final List<String> warehouseOptions = const <String>['Stores - BT'];
  final Map<String, String> priceListCurrencyMap = const <String, String>{
    'Standard Selling': 'MMK',
  };
  final List<SalesInvoiceItemOption> itemOptions =
      const <SalesInvoiceItemOption>[
        SalesInvoiceItemOption(
          value: 'ITEM-001',
          label: 'Wireless Mouse',
          itemCode: 'ITEM-001',
          stockUom: 'Nos',
        ),
      ];
  final List<ItemBatchOption> batchOptions = const <ItemBatchOption>[];

  int updateCalls = 0;
  int createCalls = 0;
  int stockValidationCalls = 0;

  @override
  Future<List<SalesInvoiceCustomerOption>> fetchInitialCustomerOptions({
    int limit = 20,
  }) async {
    return customerOptions;
  }

  @override
  Future<List<String>> fetchCurrencyOptions() async => currencyOptions;

  @override
  Future<List<String>> fetchPriceListOptions() async => priceListOptions;

  @override
  Future<Map<String, String>> fetchPriceListCurrencyMap() async {
    return priceListCurrencyMap;
  }

  @override
  Future<List<String>> fetchWarehouseOptions() async => warehouseOptions;

  @override
  Future<List<String>> fetchModeOfPaymentOptions() async {
    return modeOfPaymentOptions;
  }

  @override
  Future<List<SalesInvoiceItemOption>> fetchInitialItemOptions({
    int? limit,
  }) async {
    return itemOptions;
  }

  @override
  Future<List<SalesInvoiceItemOption>> fetchItemOptions({
    String query = '',
    int? limit,
  }) async {
    return itemOptions;
  }

  @override
  Future<SalesInvoiceEntity> getSalesInvoiceDetail(String id) async => invoice;

  @override
  Future<ItemTransactionMeta> fetchItemTransactionMeta(String itemCode) async {
    return itemMeta;
  }

  @override
  Future<List<ItemBatchOption>> fetchValidBatchOptions({
    required String itemCode,
    required String warehouse,
    required String postingDate,
    required double qty,
  }) async {
    return batchOptions;
  }

  @override
  Future<Map<String, Map<String, double>>> fetchItemRateMap({
    required String priceList,
    required Iterable<String> itemCodes,
    String? postingDate,
  }) async {
    return <String, Map<String, double>>{
      for (final String code in itemCodes) code.trim(): itemRatesByUom,
    };
  }

  @override
  Future<SalesInvoiceStockValidationResult> validateStockAvailability({
    required String warehouse,
    required List<SalesInvoiceLineInput> lines,
  }) async {
    stockValidationCalls += 1;
    return stockValidationResult;
  }

  @override
  Future<Failure?> updateSalesInvoice({
    required String id,
    required bool isReturn,
    String? returnAgainst,
    required String customer,
    required String postingDate,
    required String currency,
    required String priceList,
    String? sourceWarehouse,
    required bool updateStock,
    required bool isPos,
    String? paymentMode,
    double? paymentAmount,
    String? customerEmail,
    String? customerPhoneNumber,
    required List<SalesInvoiceLineInput> lines,
  }) async {
    updateCalls += 1;
    return null;
  }

  @override
  Future<Failure?> createSalesInvoice({
    String? salesInvoiceId,
    String? amendedFrom,
    required bool isReturn,
    String? returnAgainst,
    required String customer,
    required String postingDate,
    required String currency,
    required String priceList,
    String? campaign,
    String? sourceWarehouse,
    required bool updateStock,
    required bool isPos,
    String? paymentMode,
    double? paymentAmount,
    String? customerEmail,
    String? customerPhoneNumber,
    required List<SalesInvoiceLineInput> lines,
  }) async {
    createCalls += 1;
    return null;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  SessionEntity buildEditableSession() {
    return buildSession(
      username: 'cashier@example.com',
      roles: const <String>['BCN Eazy POS Cashier'],
      permissions: <String, PermissionFlags>{
        AppModule.salesInvoices.key: fullCrudPermission,
      },
    );
  }

  SalesInvoiceEntity buildInvoice({
    String customer = 'Walk In',
    bool isPos = false,
    String paymentMode = 'Cash',
  }) {
    return SalesInvoiceEntity(
      id: 'ACC-SINV-2026-0001',
      docstatus: 0,
      customer: customer,
      postingDate: DateTime(2026, 3, 28),
      currency: 'MMK',
      priceList: 'Standard Selling',
      sourceWarehouse: 'Stores - BT',
      updateStock: true,
      isPos: isPos,
      paymentMode: paymentMode,
      paymentAmount: 3500,
      grandTotal: 3500,
      status: 'Draft',
      isReturn: false,
      items: const <SalesInvoiceLineEntity>[
        SalesInvoiceLineEntity(
          itemCode: 'ITEM-001',
          qty: 1,
          rate: 3500,
          warehouse: 'Stores - BT',
          uom: 'Nos',
          conversionFactor: 1,
        ),
      ],
    );
  }

  Future<void> pumpForm(
    WidgetTester tester, {
    required _TestSalesInvoicesController salesController,
    SessionEntity? session,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          authControllerProvider.overrideWith(
            (Ref ref) => _TestAuthController(
              ref: ref,
              seededSession: session ?? buildEditableSession(),
            ),
          ),
          salesInvoicesControllerProvider.overrideWith(
            (Ref ref) => salesController,
          ),
          frappeRealtimeServiceProvider.overrideWith(
            (Ref ref) => _FakeFrappeRealtimeService(),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Stack(
              children: <Widget>[
                const SalesInvoiceFormPage(
                  salesInvoiceId: 'ACC-SINV-2026-0001',
                ),
                const AppMessageOverlay(),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pumpAndSettle();
  }

  Finder saveButton() => find.widgetWithText(FilledButton, 'Save');

  Future<void> selectUom(
    WidgetTester tester, {
    required String currentUom,
    required int uomCount,
    required String nextUom,
  }) async {
    final Finder uomField = find.byKey(
      ValueKey<String>('sales-invoice-uom-0-$currentUom-$uomCount'),
    );
    await tester.ensureVisible(uomField);
    await tester.tap(uomField);
    await tester.pumpAndSettle();
    await tester.tap(find.text(nextUom).last);
    await tester.pumpAndSettle();
  }

  group('SalesInvoiceFormPage validation', () {
    testWidgets('shows inline customer required validation before submit', (
      WidgetTester tester,
    ) async {
      final _TestSalesInvoicesController controller =
          _TestSalesInvoicesController(
            invoice: buildInvoice(customer: ''),
            customerOptions: const <SalesInvoiceCustomerOption>[],
          );

      await pumpForm(tester, salesController: controller);
      await tester.tap(saveButton());
      await tester.pumpAndSettle();

      expect(find.text('Customer is required.'), findsOneWidget);
      expect(controller.updateCalls, 0);
      expect(controller.stockValidationCalls, 0);
    });

    testWidgets('blocks save when a batch-managed line has no batch number', (
      WidgetTester tester,
    ) async {
      final _TestSalesInvoicesController controller =
          _TestSalesInvoicesController(
            invoice: buildInvoice(),
            itemMeta: const ItemTransactionMeta(
              itemCode: 'ITEM-001',
              uomRows: <ItemUomRow>[
                ItemUomRow(uom: 'Nos', conversionFactor: 1),
              ],
              hasBatchNo: true,
              hasSerialNo: false,
              hasExpiryDate: false,
            ),
          );

      await pumpForm(tester, salesController: controller);
      await tester.tap(saveButton());
      await tester.pumpAndSettle();

      expect(find.text('Batch No is required in line 1.'), findsOneWidget);
      expect(controller.updateCalls, 0);
      expect(controller.stockValidationCalls, 0);
    });

    testWidgets(
      'requires mode of payment for POS invoices before stock check',
      (WidgetTester tester) async {
        final _TestSalesInvoicesController controller =
            _TestSalesInvoicesController(
              invoice: buildInvoice(isPos: true, paymentMode: ''),
              modeOfPaymentOptions: const <String>[],
            );

        await pumpForm(tester, salesController: controller);
        await tester.tap(saveButton());
        await tester.pumpAndSettle();

        expect(
          find.text('Mode of Payment is required for POS invoices.'),
          findsOneWidget,
        );
        expect(controller.updateCalls, 0);
        expect(controller.stockValidationCalls, 0);
      },
    );

    testWidgets('shows stock validation message and skips update submit', (
      WidgetTester tester,
    ) async {
      final _TestSalesInvoicesController controller =
          _TestSalesInvoicesController(
            invoice: buildInvoice(isPos: false),
            stockValidationResult:
                const SalesInvoiceStockValidationResult.invalid(
                  'Insufficient stock for Wireless Mouse.',
                ),
          );

      await pumpForm(tester, salesController: controller);
      await tester.tap(saveButton());
      await tester.pumpAndSettle();

      expect(
        find.text('Insufficient stock for Wireless Mouse.'),
        findsOneWidget,
      );
      expect(controller.stockValidationCalls, 1);
      expect(controller.updateCalls, 0);
    });

    testWidgets('rejects zero qty before stock validation and update', (
      WidgetTester tester,
    ) async {
      final _TestSalesInvoicesController controller =
          _TestSalesInvoicesController(invoice: buildInvoice());

      await pumpForm(tester, salesController: controller);
      await tester.enterText(
        find.byWidgetPredicate(
          (Widget widget) =>
              widget is EditableText && widget.controller.text == '1',
        ),
        '0',
      );
      await tester.pump();
      await tester.tap(saveButton());
      await tester.pumpAndSettle();

      expect(find.text('Qty must not be 0 in line 1.'), findsOneWidget);
      expect(controller.stockValidationCalls, 0);
      expect(controller.updateCalls, 0);
    });

    testWidgets('qty plus and minus buttons update the line total', (
      WidgetTester tester,
    ) async {
      final _TestSalesInvoicesController controller =
          _TestSalesInvoicesController(invoice: buildInvoice());

      await pumpForm(tester, salesController: controller);

      expect(find.text('Total 3,500.00'), findsOneWidget);

      final Finder incrementButton = find.byKey(
        const ValueKey<String>('sales-invoice-line-0-qty-increment'),
      );
      await tester.ensureVisible(incrementButton);
      await tester.pumpAndSettle();
      await tester.tap(incrementButton);
      await tester.pumpAndSettle();

      expect(find.text('Total 7,000.00'), findsOneWidget);

      final Finder decrementButton = find.byKey(
        const ValueKey<String>('sales-invoice-line-0-qty-decrement'),
      );
      await tester.ensureVisible(decrementButton);
      await tester.pumpAndSettle();
      await tester.tap(decrementButton);
      await tester.pumpAndSettle();

      expect(find.text('Total 3,500.00'), findsOneWidget);
    });

    testWidgets('changing UOM uses an explicit item price for that UOM', (
      WidgetTester tester,
    ) async {
      final _TestSalesInvoicesController controller =
          _TestSalesInvoicesController(
            invoice: buildInvoice(),
            itemMeta: const ItemTransactionMeta(
              itemCode: 'ITEM-001',
              uomRows: <ItemUomRow>[
                ItemUomRow(uom: 'Nos', conversionFactor: 1),
                ItemUomRow(uom: 'Box', conversionFactor: 12),
              ],
              hasBatchNo: false,
              hasSerialNo: false,
              hasExpiryDate: false,
            ),
            itemRatesByUom: const <String, double>{'nos': 3500, 'box': 40000},
          );

      await pumpForm(tester, salesController: controller);

      await selectUom(tester, currentUom: 'Nos', uomCount: 2, nextUom: 'Box');

      expect(find.text('Total 40,000.00'), findsOneWidget);
    });

    testWidgets(
      'changing UOM derives the price from conversion factor when no explicit UOM rate exists',
      (WidgetTester tester) async {
        final _TestSalesInvoicesController controller =
            _TestSalesInvoicesController(
              invoice: buildInvoice(),
              itemMeta: const ItemTransactionMeta(
                itemCode: 'ITEM-001',
                uomRows: <ItemUomRow>[
                  ItemUomRow(uom: 'Nos', conversionFactor: 1),
                  ItemUomRow(uom: 'Box', conversionFactor: 12),
                ],
                hasBatchNo: false,
                hasSerialNo: false,
                hasExpiryDate: false,
              ),
              itemRatesByUom: const <String, double>{'nos': 3500},
            );

        await pumpForm(tester, salesController: controller);

        await selectUom(tester, currentUom: 'Nos', uomCount: 2, nextUom: 'Box');

        expect(find.text('Total 42,000.00'), findsOneWidget);
      },
    );
  });
}
