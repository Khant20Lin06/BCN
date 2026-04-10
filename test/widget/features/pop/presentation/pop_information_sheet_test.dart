import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:frappe_mobile_item_app/core/error/failure.dart';
import 'package:frappe_mobile_item_app/core/permissions/permission_flags.dart';
import 'package:frappe_mobile_item_app/core/utils/app_date_format.dart';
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
import 'package:frappe_mobile_item_app/features/pop/data/datasources/pop_local_ds.dart';
import 'package:frappe_mobile_item_app/features/pop/domain/entities/pop_models.dart';
import 'package:frappe_mobile_item_app/features/pop/presentation/controllers/pop_checkout_draft_controller.dart';
import 'package:frappe_mobile_item_app/features/pop/presentation/widgets/pop_information_sheet.dart';
import 'package:frappe_mobile_item_app/features/pos_profiles/domain/entities/pos_profile_entity.dart';
import 'package:frappe_mobile_item_app/features/pos_profiles/presentation/controllers/pos_profiles_controller.dart';
import 'package:frappe_mobile_item_app/features/purchase_invoices/presentation/controllers/purchase_invoices_controller.dart';

import '../../../../test_helpers/session_test_fixtures.dart';

class _MockPurchaseInvoicesController extends Mock
    implements PurchaseInvoicesController {}

class _MockPosProfilesController extends Mock
    implements PosProfilesController {}

class _MockPopLocalDataSource extends Mock implements PopLocalDataSource {}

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
            permissions: <String, PermissionFlags>{},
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
    state = AuthState(status: AuthStatus.authenticated, session: seededSession);
  }

  final SessionEntity seededSession;

  @override
  Future<void> initialize() async {
    state = AuthState(status: AuthStatus.authenticated, session: seededSession);
  }
}

class _DelayedPopCheckoutDraftController extends PopCheckoutDraftController {
  _DelayedPopCheckoutDraftController({required this.saveCompleter})
    : super(localDataSource: _MockPopLocalDataSource(), userKey: '');

  final Completer<void> saveCompleter;
  int saveUserInfoCallCount = 0;

  @override
  Future<void> saveUserInfo({
    required String supplier,
    required String company,
    required String warehouse,
    required String postingDate,
    required String dueDate,
    required String currency,
  }) async {
    saveUserInfoCallCount += 1;
    state = state.copyWith(
      supplier: supplier,
      company: company,
      warehouse: warehouse,
      postingDate: postingDate,
      dueDate: dueDate,
      currency: currency,
    );
    await saveCompleter.future;
  }
}

void main() {
  late _MockPurchaseInvoicesController purchaseInvoicesController;
  late _MockPosProfilesController posProfilesController;

  setUp(() {
    AppDateFormat.updateDisplayFormat('dd/mm/yyyy');
    purchaseInvoicesController = _MockPurchaseInvoicesController();
    posProfilesController = _MockPosProfilesController();

    when(
      () => purchaseInvoicesController.fetchCompanyOptions(),
    ).thenAnswer((_) async => const <String>['BCN Trading']);
    when(
      () => purchaseInvoicesController.fetchWarehouseOptions(),
    ).thenAnswer((_) async => const <String>['Stores - BT']);
    when(
      () => purchaseInvoicesController.fetchCurrencyOptions(),
    ).thenAnswer((_) async => const <String>['MMK']);
    when(
      () => purchaseInvoicesController.fetchInitialSupplierOptions(
        limit: any(named: 'limit'),
      ),
    ).thenAnswer(
      (_) async => const <PurchaseInvoiceSupplierOption>[
        PurchaseInvoiceSupplierOption(
          value: 'SUP-001',
          label: 'Asia Co., Ltd. 1044',
        ),
      ],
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
        priceList: 'Standard Buying',
        currency: 'MMK',
        customer: '',
        defaultUsers: <String>['cashier@example.com'],
        modeOfPayment: 'Cash',
        writeOffAccount: '',
        writeOffCostCenter: '',
        writeOffLimit: 0,
        disabled: false,
      ),
    );
  });

  tearDown(() {
    AppDateFormat.reset();
  });

  testWidgets('disables submit button while POP user info is saving', (
    WidgetTester tester,
  ) async {
    final SessionEntity session = buildSession(
      username: 'cashier@example.com',
      permissions: <String, PermissionFlags>{},
    );
    final Completer<void> saveCompleter = Completer<void>();
    final _DelayedPopCheckoutDraftController draftController =
        _DelayedPopCheckoutDraftController(saveCompleter: saveCompleter);

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          authControllerProvider.overrideWith(
            (Ref ref) => _TestAuthController(ref: ref, seededSession: session),
          ),
          popCheckoutDraftProvider.overrideWith((Ref ref) => draftController),
          purchaseInvoicesControllerProvider.overrideWith(
            (Ref ref) => purchaseInvoicesController,
          ),
          posProfilesControllerProvider.overrideWith(
            (Ref ref) => posProfilesController,
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: PopInformationSheet(
              initialDraft: PopCheckoutDraft.initial().copyWith(
                supplier: 'SUP-001',
                company: 'BCN Trading',
                warehouse: 'Stores - BT',
                postingDate: '2026-04-07',
                dueDate: '2026-04-07',
                currency: 'MMK',
              ),
              totalAmount: 25000,
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('07/04/2026'), findsNWidgets(2));

    final Finder submitButton = find.byKey(
      const ValueKey<String>('pop-info-submit-button'),
    );

    await tester.tap(submitButton);
    await tester.pump();

    expect(draftController.saveUserInfoCallCount, 1);
    expect(draftController.state.postingDate, '2026-04-07');
    expect(draftController.state.dueDate, '2026-04-07');

    saveCompleter.complete();
    await tester.pumpAndSettle();
  });
}
