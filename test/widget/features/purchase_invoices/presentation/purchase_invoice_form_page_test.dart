import 'package:flutter/material.dart';
import 'package:frappe_mobile_item_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:frappe_mobile_item_app/core/error/failure.dart';
import 'package:frappe_mobile_item_app/core/network/frappe_api_client.dart';
import 'package:frappe_mobile_item_app/core/permissions/app_permission_resolver.dart';
import 'package:frappe_mobile_item_app/core/permissions/permission_flags.dart';
import 'package:frappe_mobile_item_app/core/utils/either.dart';
import 'package:frappe_mobile_item_app/features/auth/domain/entities/login_input.dart';
import 'package:frappe_mobile_item_app/features/auth/domain/entities/session_entity.dart';
import 'package:frappe_mobile_item_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:frappe_mobile_item_app/features/auth/domain/usecases/get_session_usecase.dart';
import 'package:frappe_mobile_item_app/features/auth/domain/usecases/login_usecase.dart';
import 'package:frappe_mobile_item_app/features/auth/domain/usecases/logout_usecase.dart';
import 'package:frappe_mobile_item_app/features/auth/domain/usecases/request_password_reset_usecase.dart';
import 'package:frappe_mobile_item_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:frappe_mobile_item_app/features/auth/presentation/state/auth_state.dart';
import 'package:frappe_mobile_item_app/features/items/domain/entities/item_batch_option.dart';
import 'package:frappe_mobile_item_app/features/items/domain/entities/item_transaction_meta.dart';
import 'package:frappe_mobile_item_app/features/items/domain/entities/item_uom_row.dart';
import 'package:frappe_mobile_item_app/features/purchase_invoices/domain/entities/purchase_invoice_entity.dart';
import 'package:frappe_mobile_item_app/features/purchase_invoices/presentation/controllers/purchase_invoices_controller.dart';
import 'package:frappe_mobile_item_app/features/purchase_invoices/presentation/pages/purchase_invoice_form_page.dart';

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
              AppModule.purchaseInvoices.key: fullCrudPermission,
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
  _TestAuthController({
    required super.ref,
    required this.seededSession,
  }) : super(
         loginUseCase: LoginUseCase(_FakeAuthRepository(seededSession)),
         getSessionUseCase: GetSessionUseCase(_FakeAuthRepository(seededSession)),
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

class _TestPurchaseInvoicesController extends PurchaseInvoicesController {
  _TestPurchaseInvoicesController({
    required this.invoice,
    this.itemMeta = const ItemTransactionMeta(
      itemCode: 'ITEM-001',
      uomRows: <ItemUomRow>[ItemUomRow(uom: 'Nos', conversionFactor: 1)],
      hasBatchNo: false,
      hasSerialNo: false,
      hasExpiryDate: false,
    ),
    this.itemRatesByUom = const <String, double>{'nos': 500},
  }) : super(_MockFrappeApiClient());

  final PurchaseInvoiceEntity invoice;
  final ItemTransactionMeta itemMeta;
  final Map<String, double> itemRatesByUom;
  final List<ItemBatchOption> batchOptions = const <ItemBatchOption>[];

  @override
  Future<List<PurchaseInvoiceSupplierOption>> fetchInitialSupplierOptions({
    int limit = 20,
  }) async {
    return const <PurchaseInvoiceSupplierOption>[
      PurchaseInvoiceSupplierOption(value: 'abc', label: 'abc'),
    ];
  }

  @override
  Future<List<String>> fetchCompanyOptions() async {
    return const <String>['BCN Trading'];
  }

  @override
  Future<List<String>> fetchCurrencyOptions() async {
    return const <String>['MMK'];
  }

  @override
  Future<List<String>> fetchWarehouseOptions() async {
    return const <String>['Stores - BT'];
  }

  @override
  Future<List<String>> fetchModeOfPaymentOptions() async {
    return const <String>['Cash'];
  }

  @override
  Future<List<String>> fetchCashBankAccountOptions() async {
    return const <String>['1110 - Cash - BT'];
  }

  @override
  Future<List<PurchaseInvoiceItemOption>> fetchInitialItemOptions({
    int? limit,
  }) async {
    return const <PurchaseInvoiceItemOption>[
      PurchaseInvoiceItemOption(
        value: 'ITEM-001',
        label: 'Green Tea',
        itemCode: 'ITEM-001',
        stockUom: 'Nos',
      ),
    ];
  }

  @override
  Future<List<PurchaseInvoiceItemOption>> fetchItemOptions({
    String query = '',
    int? limit,
  }) async {
    return fetchInitialItemOptions(limit: limit);
  }

  @override
  Future<PurchaseInvoiceEntity> getPurchaseInvoiceDetail(String id) async {
    return invoice;
  }

  @override
  Future<ItemTransactionMeta> fetchItemTransactionMeta(String itemCode) async {
    return itemMeta;
  }

  @override
  Future<List<ItemBatchOption>> fetchValidBatchOptions({
    required String itemCode,
    String itemId = '',
    required String warehouse,
    required String postingDate,
    required double qty,
  }) async {
    return batchOptions;
  }

  @override
  Future<Map<String, Map<String, double>>> fetchItemRateMap({
    required Iterable<String> itemCodes,
  }) async {
    return <String, Map<String, double>>{
      for (final String code in itemCodes) code: itemRatesByUom,
    };
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  SessionEntity buildEditableSession() {
    return buildSession(
      username: 'buyer@example.com',
      permissions: <String, PermissionFlags>{
        AppModule.purchaseInvoices.key: fullCrudPermission,
      },
    );
  }

  PurchaseInvoiceEntity buildInvoice() {
    return const PurchaseInvoiceEntity(
      id: 'ACC-PINV-2026-0001',
      supplier: 'abc',
      company: 'BCN Trading',
      currency: 'MMK',
      warehouse: 'Stores - BT',
      updateStock: true,
      isPaid: false,
      paymentMode: '',
      cashBankAccount: '',
      paymentAmount: null,
      status: 'Draft',
      docStatus: 0,
      isReturn: false,
      postingDate: null,
      dueDate: null,
      grandTotal: 500,
      items: <PurchaseInvoiceLineEntity>[
        PurchaseInvoiceLineEntity(
          itemCode: 'ITEM-001',
          qty: 1,
          rate: 500,
          warehouse: 'Stores - BT',
          uom: 'Nos',
          conversionFactor: 1,
        ),
      ],
    );
  }

  Future<void> pumpForm(
    WidgetTester tester, {
    required _TestPurchaseInvoicesController controller,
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
          purchaseInvoicesControllerProvider.overrideWith(
            (Ref ref) => controller,
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: PurchaseInvoiceFormPage(
              purchaseInvoiceId: 'ACC-PINV-2026-0001',
            ),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pumpAndSettle();
  }

  Future<void> selectUom(
    WidgetTester tester, {
    required int lineId,
    required String currentUom,
    required int uomCount,
    required String nextUom,
  }) async {
    final Finder uomField = find.byKey(
      ValueKey<String>('purchase-uom-$lineId-$currentUom-$uomCount'),
    );
    await tester.ensureVisible(uomField);
    await tester.tap(uomField);
    await tester.pumpAndSettle();
    await tester.tap(find.text(nextUom).last);
    await tester.pumpAndSettle();
  }

  testWidgets('qty plus and minus buttons update purchase line total', (
    WidgetTester tester,
  ) async {
    final _TestPurchaseInvoicesController controller =
        _TestPurchaseInvoicesController(
      invoice: buildInvoice(),
    );

    await pumpForm(tester, controller: controller);

    expect(find.text('Line Total 500.00'), findsOneWidget);

    final Finder incrementButton = find.byKey(
      const ValueKey<String>('purchase-invoice-line-1-qty-increment'),
    );
    await tester.ensureVisible(incrementButton);
    await tester.pumpAndSettle();
    await tester.tap(
      incrementButton,
    );
    await tester.pumpAndSettle();

    expect(find.text('Line Total 1,000.00'), findsOneWidget);

    final Finder decrementButton = find.byKey(
      const ValueKey<String>('purchase-invoice-line-1-qty-decrement'),
    );
    await tester.ensureVisible(decrementButton);
    await tester.pumpAndSettle();
    await tester.tap(
      decrementButton,
    );
    await tester.pumpAndSettle();

    expect(find.text('Line Total 500.00'), findsOneWidget);
  });

  testWidgets('changing UOM uses an explicit item price for that UOM', (
    WidgetTester tester,
  ) async {
    final _TestPurchaseInvoicesController controller =
        _TestPurchaseInvoicesController(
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
      itemRatesByUom: const <String, double>{'nos': 500, 'box': 6000},
    );

    await pumpForm(tester, controller: controller);

    await selectUom(
      tester,
      lineId: 1,
      currentUom: 'Nos',
      uomCount: 2,
      nextUom: 'Box',
    );

    expect(find.text('Line Total 6,000.00'), findsOneWidget);
  });

  testWidgets(
    'changing UOM derives the price from conversion factor when only base UOM rate exists',
    (WidgetTester tester) async {
      final _TestPurchaseInvoicesController controller =
          _TestPurchaseInvoicesController(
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
        itemRatesByUom: const <String, double>{'nos': 500},
      );

      await pumpForm(tester, controller: controller);

      await selectUom(
        tester,
        lineId: 1,
        currentUom: 'Nos',
        uomCount: 2,
        nextUom: 'Box',
      );

      expect(find.text('Line Total 6,000.00'), findsOneWidget);
    },
  );
}
