import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:frappe_mobile_item_app/core/error/failure.dart';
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
import 'package:frappe_mobile_item_app/features/pop/domain/entities/pop_models.dart';
import 'package:frappe_mobile_item_app/features/pop/presentation/widgets/pop_payment_sheet.dart';
import 'package:frappe_mobile_item_app/features/pos_profiles/domain/entities/pos_profile_entity.dart';
import 'package:frappe_mobile_item_app/features/pos_profiles/presentation/controllers/pos_profiles_controller.dart';
import 'package:frappe_mobile_item_app/features/purchase_invoices/presentation/controllers/purchase_invoices_controller.dart';

import '../../../../test_helpers/session_test_fixtures.dart';

class _MockPurchaseInvoicesController extends Mock
    implements PurchaseInvoicesController {}

class _MockPosProfilesController extends Mock implements PosProfilesController {}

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

void main() {
  late _MockPurchaseInvoicesController purchaseInvoicesController;
  late _MockPosProfilesController posProfilesController;

  setUp(() {
    purchaseInvoicesController = _MockPurchaseInvoicesController();
    posProfilesController = _MockPosProfilesController();

    when(
      () => purchaseInvoicesController.fetchModeOfPaymentOptions(),
    ).thenAnswer((_) async => const <String>['Cash', 'Bank Transfer']);
    when(
      () => purchaseInvoicesController.fetchCashBankAccountOptions(),
    ).thenAnswer((_) async => const <String>['Cash - BT', 'Bank - BT']);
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
  });

  testWidgets(
    'seeds cash/bank account from POS profile payment mode when POP payment draft is empty',
    (WidgetTester tester) async {
      final SessionEntity session = buildSession(
        username: 'cashier@example.com',
        permissions: <String, PermissionFlags>{
          AppModule.purchaseInvoices.key: fullCrudPermission,
        },
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            authControllerProvider.overrideWith(
              (Ref ref) => _TestAuthController(
                ref: ref,
                seededSession: session,
              ),
            ),
            purchaseInvoicesControllerProvider.overrideWith(
              (Ref ref) => purchaseInvoicesController,
            ),
            posProfilesControllerProvider.overrideWith(
              (Ref ref) => posProfilesController,
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: PopPaymentSheet(
                cartEntries: <PopCartEntry>[
                  PopCartEntry(
                    id: 'cart-1',
                    item: const PopCatalogItem(
                      id: 'ITEM-001',
                      label: 'Wireless mouse',
                      itemCode: 'IT-677',
                      stockUom: 'Unit',
                    ),
                    uom: 'Unit',
                    conversionFactor: 1,
                    batchNo: '',
                    serialNo: '',
                    expiryDate: '',
                    qty: 2,
                    rate: 3500,
                  ),
                ],
                checkoutDraft: PopCheckoutDraft.initial().copyWith(
                  supplier: 'Asia Co., Ltd. 1044',
                  company: 'BCN Trading',
                  warehouse: 'Stores - BT',
                  currency: 'MMK',
                  isPaid: true,
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Cash - BT'), findsOneWidget);
      expect(find.text('Cash'), findsOneWidget);
    },
  );
}
