import 'dart:async';

import 'package:flutter/material.dart';
import 'package:erpnext_mobile/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:erpnext_mobile/core/error/failure.dart';
import 'package:erpnext_mobile/core/network/frappe_api_client.dart';
import 'package:erpnext_mobile/core/permissions/permission_flags.dart';
import 'package:erpnext_mobile/core/utils/app_date_format.dart';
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
import 'package:erpnext_mobile/features/customers/presentation/controllers/customers_controller.dart';
import 'package:erpnext_mobile/features/pos/data/datasources/pos_local_ds.dart';
import 'package:erpnext_mobile/features/pos/domain/entities/pos_cart_models.dart';
import 'package:erpnext_mobile/features/pos/presentation/controllers/pos_checkout_draft_controller.dart';
import 'package:erpnext_mobile/features/pos/presentation/widgets/pos_information_sheet.dart';
import 'package:erpnext_mobile/features/pos_profiles/domain/entities/pos_profile_entity.dart';
import 'package:erpnext_mobile/features/pos_profiles/presentation/controllers/pos_profiles_controller.dart';
import 'package:erpnext_mobile/features/pos_profiles/presentation/state/pos_profiles_state.dart';
import 'package:erpnext_mobile/features/sales_invoices/presentation/controllers/sales_invoices_controller.dart';

import '../../../../test_helpers/session_test_fixtures.dart';

class _MockSalesInvoicesController extends Mock
    implements SalesInvoicesController {}

class _MockCustomersController extends Mock implements CustomersController {}

class _MockFrappeApiClient extends Mock implements FrappeApiClient {}

class _TestPosProfilesController extends PosProfilesController {
  _TestPosProfilesController(this.profile) : super(_MockFrappeApiClient()) {
    state = PosProfilesState(
      status: PosProfilesStatus.success,
      posProfiles: <PosProfileEntity>[profile],
      searchQuery: '',
      companies: <String>[profile.company],
      warehouses: <String>[profile.warehouse],
    );
  }

  final PosProfileEntity profile;

  @override
  Future<PosProfileEntity?> getDefaultPosProfileForUser(String username) async {
    return profile;
  }
}

class _MockPosLocalDataSource extends Mock implements PosLocalDataSource {}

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

class _DelayedPosCheckoutDraftController extends PosCheckoutDraftController {
  _DelayedPosCheckoutDraftController({
    required this.saveCompleter,
    String seededCampaign = '',
  }) : super(localDataSource: _MockPosLocalDataSource(), userKey: '') {
    state = state.copyWith(campaign: seededCampaign);
  }

  final Completer<void> saveCompleter;
  int saveInfoCallCount = 0;

  @override
  Future<void> saveInfo({
    required String customer,
    required String warehouse,
    required String priceList,
    String campaign = '',
    required String email,
    required String phoneNumber,
    required String date,
  }) async {
    saveInfoCallCount += 1;
    state = state.copyWith(
      customer: customer,
      warehouse: warehouse,
      priceList: priceList,
      campaign: campaign,
      email: email,
      phoneNumber: phoneNumber,
      date: date,
    );
    await saveCompleter.future;
  }
}

void main() {
  late _MockSalesInvoicesController salesInvoicesController;
  late _MockCustomersController customersController;
  late _TestPosProfilesController posProfilesController;

  setUp(() {
    AppDateFormat.updateDisplayFormat('dd/mm/yyyy');
    salesInvoicesController = _MockSalesInvoicesController();
    customersController = _MockCustomersController();
    posProfilesController = _TestPosProfilesController(
      const PosProfileEntity(
        id: 'POS-BT',
        company: 'BCN Trading',
        warehouse: 'Stores - BT',
        priceList: 'Standard Selling',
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
      () => salesInvoicesController.fetchInitialCustomerOptions(
        limit: any(named: 'limit'),
      ),
    ).thenAnswer(
      (_) async => const <SalesInvoiceCustomerOption>[
        SalesInvoiceCustomerOption(value: 'Walk In', label: 'Walk In'),
      ],
    );
    when(
      () => salesInvoicesController.fetchWarehouseOptions(),
    ).thenAnswer((_) async => const <String>['Stores - BT']);
    when(
      () => salesInvoicesController.fetchPriceListOptions(),
    ).thenAnswer((_) async => const <String>['Standard Selling']);
    when(
      () => salesInvoicesController.fetchCampaignOptions(),
    ).thenAnswer((_) async => const <String>['Way Retail']);
  });

  tearDown(() {
    AppDateFormat.reset();
  });

  testWidgets('disables submit button while POS checkout info is saving', (
    WidgetTester tester,
  ) async {
    final SessionEntity session = buildSession(
      username: 'cashier@example.com',
      permissions: <String, PermissionFlags>{},
    );
    final Completer<void> saveCompleter = Completer<void>();
    final _DelayedPosCheckoutDraftController draftController =
        _DelayedPosCheckoutDraftController(
          saveCompleter: saveCompleter,
          seededCampaign: 'Way Retail',
        );

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          authControllerProvider.overrideWith(
            (Ref ref) => _TestAuthController(ref: ref, seededSession: session),
          ),
          posCheckoutDraftProvider.overrideWith((Ref ref) => draftController),
          salesInvoicesControllerProvider.overrideWith(
            (Ref ref) => salesInvoicesController,
          ),
          customersControllerProvider.overrideWith(
            (Ref ref) => customersController,
          ),
          posProfilesControllerProvider.overrideWith(
            (Ref ref) => posProfilesController,
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: PosInformationSheet(
              initialDraft: PosCheckoutDraft.initial().copyWith(
                customer: 'Walk In',
                warehouse: 'Stores - BT',
                priceList: 'Standard Selling',
                email: 'walkin@example.com',
                phoneNumber: '09123456789',
                date: '2026-04-07',
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('07/04/2026'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('pos-info-campaign-field')),
      findsNothing,
    );

    final Finder submitButton = find.byKey(
      const ValueKey<String>('pos-info-submit-button'),
    );

    await tester.ensureVisible(submitButton);
    await tester.pumpAndSettle();
    await tester.tap(submitButton);
    await tester.pump();

    expect(draftController.saveInfoCallCount, 1);
    expect(draftController.state.date, '2026-04-07');
    expect(draftController.state.campaign, 'Way Retail');

    saveCompleter.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('shows and saves the optional campaign for POS callers', (
    WidgetTester tester,
  ) async {
    final SessionEntity session = buildSession(
      username: 'cashier@example.com',
      permissions: <String, PermissionFlags>{},
    );
    final Completer<void> saveCompleter = Completer<void>();
    final _DelayedPosCheckoutDraftController draftController =
        _DelayedPosCheckoutDraftController(saveCompleter: saveCompleter);

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          authControllerProvider.overrideWith(
            (Ref ref) => _TestAuthController(ref: ref, seededSession: session),
          ),
          posCheckoutDraftProvider.overrideWith((Ref ref) => draftController),
          salesInvoicesControllerProvider.overrideWith(
            (Ref ref) => salesInvoicesController,
          ),
          customersControllerProvider.overrideWith(
            (Ref ref) => customersController,
          ),
          posProfilesControllerProvider.overrideWith(
            (Ref ref) => posProfilesController,
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: PosInformationSheet(
              showCampaign: true,
              initialDraft: PosCheckoutDraft.initial().copyWith(
                customer: 'Walk In',
                warehouse: 'Stores - BT',
                priceList: 'Standard Selling',
                campaign: 'Way Retail',
                email: 'walkin@example.com',
                phoneNumber: '09123456789',
                date: '2026-04-07',
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('pos-info-campaign-field')),
      findsOneWidget,
    );
    expect(find.text('Way Retail'), findsOneWidget);

    final Finder submitButton = find.byKey(
      const ValueKey<String>('pos-info-submit-button'),
    );
    await tester.ensureVisible(submitButton);
    await tester.pumpAndSettle();
    await tester.tap(submitButton);
    await tester.pump();

    expect(draftController.saveInfoCallCount, 1);
    expect(draftController.state.campaign, 'Way Retail');

    saveCompleter.complete();
    await tester.pumpAndSettle();
  });
}
