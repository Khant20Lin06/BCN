import 'package:flutter/material.dart';
import 'package:frappe_mobile_item_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:frappe_mobile_item_app/core/error/failure.dart';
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
import 'package:frappe_mobile_item_app/features/items/domain/entities/item_entity.dart';
import 'package:frappe_mobile_item_app/features/items/domain/entities/item_transaction_meta.dart';
import 'package:frappe_mobile_item_app/features/items/domain/entities/item_uom_row.dart';
import 'package:frappe_mobile_item_app/features/pos/data/datasources/pos_local_ds.dart';
import 'package:frappe_mobile_item_app/features/pos/domain/entities/pos_cart_models.dart';
import 'package:frappe_mobile_item_app/features/pos/presentation/controllers/pos_checkout_draft_controller.dart';
import 'package:frappe_mobile_item_app/features/pos/presentation/widgets/pos_add_to_cart_sheet.dart';
import 'package:frappe_mobile_item_app/features/pos_profiles/domain/entities/pos_profile_entity.dart';
import 'package:frappe_mobile_item_app/features/pos_profiles/presentation/controllers/pos_profiles_controller.dart';
import 'package:frappe_mobile_item_app/features/sales_invoices/presentation/controllers/sales_invoices_controller.dart';

import '../../../../test_helpers/session_test_fixtures.dart';

class _MockSalesInvoicesController extends Mock
    implements SalesInvoicesController {}

class _MockPosProfilesController extends Mock implements PosProfilesController {}

class _FakePosLocalDataSource extends Fake implements PosLocalDataSource {
  @override
  Future<PosCheckoutDraft> loadOpenCartDraft({required String userKey}) async {
    return PosCheckoutDraft.initial();
  }

  @override
  Future<void> saveCheckoutInfo({
    required String userKey,
    required PosCheckoutDraft draft,
  }) async {}

  @override
  Future<void> savePaymentDraft({
    required String userKey,
    required PosCheckoutDraft draft,
  }) async {}

  @override
  Future<void> saveSubmissionState({
    required String userKey,
    required PosCheckoutDraft draft,
  }) async {}
}

class _FakeAuthRepository implements AuthRepository {
  const _FakeAuthRepository(this.session);

  final SessionEntity session;

  @override
  Future<Either<Failure, SessionEntity?>> getSession() async {
    return Right<Failure, SessionEntity?>(session);
  }

  @override
  Future<Either<Failure, SessionEntity>> login(LoginInput input) async {
    return Right<Failure, SessionEntity>(session);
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
    state = AuthState(
      status: AuthStatus.authenticated,
      session: seededSession,
    );
  }

  final SessionEntity seededSession;

  @override
  Future<void> initialize() async {
    state = AuthState(
      status: AuthStatus.authenticated,
      session: seededSession,
    );
  }
}

Future<void> _selectUom(
  WidgetTester tester, {
  required String currentUom,
  required int uomCount,
  required String nextUom,
}) async {
  final Finder uomField = find.byKey(
    ValueKey<String>('pos-uom-ITEM-001-$currentUom-$uomCount'),
  );
  await tester.ensureVisible(uomField);
  await tester.tap(uomField);
  await tester.pumpAndSettle();
  await tester.tap(find.text(nextUom).last);
  await tester.pumpAndSettle();
}

void main() {
  late _MockSalesInvoicesController salesInvoicesController;
  late _MockPosProfilesController posProfilesController;
  late PosCheckoutDraftController checkoutDraftController;
  late Map<String, double> itemRatesByUom;

  const ItemEntity item = ItemEntity(
    id: 'ITEM-001',
    itemCode: 'ITEM-001',
    itemName: 'body lotion',
    itemGroup: 'Products',
    stockUom: 'Unit',
    description: 'Body lotion',
    stockQty: 10,
    disabled: false,
    hasVariants: false,
    maintainStock: true,
    valuationRate: 33000,
    standardRate: 33000,
    modified: null,
  );

  Widget buildSheet() {
    final SessionEntity session = buildSession(
      username: 'cashier@example.com',
    );
    return ProviderScope(
      overrides: <Override>[
        authControllerProvider.overrideWith(
          (Ref ref) => _TestAuthController(ref: ref, seededSession: session),
        ),
        salesInvoicesControllerProvider.overrideWith(
          (Ref ref) => salesInvoicesController,
        ),
        posProfilesControllerProvider.overrideWith(
          (Ref ref) => posProfilesController,
        ),
        posCheckoutDraftProvider.overrideWith(
          (Ref ref) => checkoutDraftController,
        ),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: PosAddToCartSheet(item: item),
        ),
      ),
    );
  }

  setUp(() {
    salesInvoicesController = _MockSalesInvoicesController();
    posProfilesController = _MockPosProfilesController();
    checkoutDraftController = PosCheckoutDraftController(
      localDataSource: _FakePosLocalDataSource(),
      userKey: 'cashier@example.com',
    );

    when(
      () => posProfilesController.getDefaultPosProfileForUser(
        'cashier@example.com',
      ),
    ).thenAnswer(
      (_) async => const PosProfileEntity(
        id: 'POS-BT',
        company: 'BCN Trading',
        warehouse: 'Stores - BT',
        priceList: 'Retail Selling',
        currency: 'MMK',
        customer: 'Walk In',
        defaultUsers: <String>['cashier@example.com'],
        modeOfPayment: 'Cash',
        writeOffAccount: '',
        writeOffCostCenter: '',
        writeOffLimit: 0,
        disabled: false,
      ),
    );

    when(
      () => salesInvoicesController.fetchItemTransactionMeta('ITEM-001'),
    ).thenAnswer(
      (_) async => const ItemTransactionMeta(
        itemCode: 'ITEM-001',
        uomRows: <ItemUomRow>[
          ItemUomRow(uom: 'Unit', conversionFactor: 1),
        ],
        hasBatchNo: false,
        hasSerialNo: false,
        hasExpiryDate: false,
      ),
    );
    when(
      () => salesInvoicesController.fetchItemRateMap(
        priceList: 'Retail Selling',
        itemCodes: any(named: 'itemCodes'),
      ),
    ).thenAnswer(
      (_) async => <String, Map<String, double>>{
        'ITEM-001': itemRatesByUom,
      },
    );
    itemRatesByUom = <String, double>{'': 33000};
  });

  testWidgets('qty plus and minus buttons update total', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(buildSheet());
    await tester.pumpAndSettle();

    expect(find.text('33,000.00'), findsOneWidget);

    await tester.tap(
      find.byKey(
        const ValueKey<String>('pos-add-to-cart-qty-increment'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('66,000.00'), findsOneWidget);

    await tester.tap(
      find.byKey(
        const ValueKey<String>('pos-add-to-cart-qty-decrement'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('33,000.00'), findsOneWidget);
  });

  testWidgets('qty value stays centered between minus and plus buttons', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(buildSheet());
    await tester.pumpAndSettle();

    final Finder qtyField = find
        .ancestor(
          of: find.byKey(
            const ValueKey<String>('pos-add-to-cart-qty-increment'),
          ),
          matching: find.byType(TextFormField),
        )
        .first;

    final EditableText qtyEditable = tester.widget<EditableText>(
      find.descendant(
        of: qtyField,
        matching: find.byType(EditableText),
      ),
    );

    expect(qtyEditable.textAlign, TextAlign.center);
  });

  testWidgets('changing UOM uses an explicit item price for that UOM', (
    WidgetTester tester,
  ) async {
    when(
      () => salesInvoicesController.fetchItemTransactionMeta('ITEM-001'),
    ).thenAnswer(
      (_) async => const ItemTransactionMeta(
        itemCode: 'ITEM-001',
        uomRows: <ItemUomRow>[
          ItemUomRow(uom: 'Unit', conversionFactor: 1),
          ItemUomRow(uom: 'Box', conversionFactor: 12),
        ],
        hasBatchNo: false,
        hasSerialNo: false,
        hasExpiryDate: false,
      ),
    );
    itemRatesByUom = <String, double>{'unit': 33000, 'box': 360000};

    await tester.pumpWidget(buildSheet());
    await tester.pumpAndSettle();

    await _selectUom(
      tester,
      currentUom: 'Unit',
      uomCount: 2,
      nextUom: 'Box',
    );

    expect(find.text('360,000.00'), findsWidgets);
  });

  testWidgets(
    'changing UOM derives the price from conversion factor when only base UOM rate exists',
    (WidgetTester tester,
  ) async {
    when(
      () => salesInvoicesController.fetchItemTransactionMeta('ITEM-001'),
    ).thenAnswer(
      (_) async => const ItemTransactionMeta(
        itemCode: 'ITEM-001',
        uomRows: <ItemUomRow>[
          ItemUomRow(uom: 'Unit', conversionFactor: 1),
          ItemUomRow(uom: 'Box', conversionFactor: 12),
        ],
        hasBatchNo: false,
        hasSerialNo: false,
        hasExpiryDate: false,
      ),
    );
    itemRatesByUom = <String, double>{'unit': 33000};

    await tester.pumpWidget(buildSheet());
    await tester.pumpAndSettle();

    await _selectUom(
      tester,
      currentUom: 'Unit',
      uomCount: 2,
      nextUom: 'Box',
    );

    expect(find.text('396,000.00'), findsWidgets);
  });
}
