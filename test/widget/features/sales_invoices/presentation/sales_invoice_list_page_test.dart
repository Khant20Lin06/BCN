import 'package:flutter/material.dart';
import 'package:frappe_mobile_item_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:talker_flutter/talker_flutter.dart';

import 'package:frappe_mobile_item_app/core/error/failure.dart';
import 'package:frappe_mobile_item_app/core/feedback/app_message_overlay.dart';
import 'package:frappe_mobile_item_app/core/network/frappe_api_client.dart';
import 'package:frappe_mobile_item_app/core/permissions/app_permission_resolver.dart';
import 'package:frappe_mobile_item_app/core/permissions/permission_flags.dart';
import 'package:frappe_mobile_item_app/core/realtime/frappe_realtime_service.dart';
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
import 'package:frappe_mobile_item_app/features/sales_invoices/domain/entities/sales_invoice_entity.dart';
import 'package:frappe_mobile_item_app/features/sales_invoices/presentation/controllers/print_action_coordinator.dart';
import 'package:frappe_mobile_item_app/features/sales_invoices/presentation/controllers/sales_invoices_controller.dart';
import 'package:frappe_mobile_item_app/features/sales_invoices/presentation/pages/sales_invoice_list_page.dart';
import 'package:frappe_mobile_item_app/features/sales_invoices/presentation/state/sales_invoices_state.dart';

import '../../../../test_helpers/session_test_fixtures.dart';

class _MockFrappeApiClient extends Mock implements FrappeApiClient {}

class _MockPrintActionCoordinator extends Mock implements PrintActionCoordinator {}

class _FakeBuildContext extends Fake implements BuildContext {}

class _FakeSalesInvoiceEntity extends Fake implements SalesInvoiceEntity {}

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

class _TestSalesInvoicesListController extends SalesInvoicesController {
  _TestSalesInvoicesListController({required List<SalesInvoiceEntity> invoices})
      : _seededInvoices = invoices,
        super(_MockFrappeApiClient(), logger: Talker()) {
    state = SalesInvoicesState(
      status: SalesInvoicesStatus.success,
      salesInvoices: invoices,
      searchQuery: '',
      hasMore: false,
      isLoadingMore: false,
    );
  }

  final List<SalesInvoiceEntity> _seededInvoices;
  int loadCalls = 0;

  @override
  Future<void> loadSalesInvoices({bool resetSearch = true}) async {
    loadCalls += 1;
    state = SalesInvoicesState(
      status: SalesInvoicesStatus.success,
      salesInvoices: _seededInvoices,
      searchQuery: '',
      hasMore: false,
      isLoadingMore: false,
    );
  }

  @override
  Future<void> loadMoreSalesInvoices() async {}

  @override
  Future<void> prefetchItemOptions({int? limit}) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    registerFallbackValue(_FakeBuildContext());
    registerFallbackValue(_FakeSalesInvoiceEntity());
  });

  SalesInvoiceEntity buildInvoice({
    double? outstandingAmount,
    String status = 'Submitted',
  }) {
    return SalesInvoiceEntity(
      id: 'ACC-SINV-2026-0001',
      docstatus: 1,
      customer: 'Walk In',
      postingDate: null,
      currency: 'MMK',
      priceList: 'Standard Selling',
      sourceWarehouse: 'Stores - BT',
      updateStock: true,
      isPos: true,
      paymentMode: 'Cash',
      paymentAmount: 3500,
      outstandingAmount: outstandingAmount,
      grandTotal: 3500,
      status: status,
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

  testWidgets('return action opens POS route with source invoice id', (
    WidgetTester tester,
  ) async {
    final _TestSalesInvoicesListController controller =
        _TestSalesInvoicesListController(invoices: <SalesInvoiceEntity>[
      buildInvoice(),
    ]);
    String? capturedReturnAgainstInvoiceId;

    final GoRouter router = GoRouter(
      initialLocation: '/sales-invoices',
      routes: <RouteBase>[
        GoRoute(
          path: '/sales-invoices',
          builder: (BuildContext context, GoRouterState state) {
            return const Scaffold(
              body: Stack(
                children: <Widget>[
                  SalesInvoiceListPage(),
                  AppMessageOverlay(),
                ],
              ),
            );
          },
        ),
        GoRoute(
          path: '/pos/cart',
          builder: (BuildContext context, GoRouterState state) {
            final String? returnAgainstInvoiceId = state.extra is Map
                ? (state.extra as Map)['returnAgainstInvoiceId']?.toString()
                : null;
            capturedReturnAgainstInvoiceId = returnAgainstInvoiceId;
            return const Scaffold(body: Text('POS Route'));
          },
        ),
      ],
    );
    final _MockPrintActionCoordinator printCoordinator =
        _MockPrintActionCoordinator();
    when(
      () => printCoordinator.prepareSavedSetup(
        any(),
        invoice: any(named: 'invoice'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => printCoordinator.printWithSavedSetup(
        any(),
        invoice: any(named: 'invoice'),
      ),
    ).thenAnswer((_) async {});

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          authControllerProvider.overrideWith(
            (Ref ref) => _TestAuthController(
              ref: ref,
              seededSession: buildSession(
                username: 'cashier@example.com',
                roles: const <String>['BCN Eazy POS Cashier'],
                permissions: <String, PermissionFlags>{
                  AppModule.salesInvoices.key: fullCrudPermission,
                },
              ),
            ),
          ),
          salesInvoicesControllerProvider.overrideWith((Ref ref) => controller),
          printActionCoordinatorProvider.overrideWithValue(printCoordinator),
          frappeRealtimeServiceProvider.overrideWith(
            (Ref ref) => _FakeFrappeRealtimeService(),
          ),
        ],
        child: MaterialApp.router(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );

    await tester.pump();
    await tester.pumpAndSettle();

    await tester.tap(find.byType(PopupMenuButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Return'));
    await tester.pumpAndSettle();

    expect(find.text('POS Route'), findsOneWidget);
    expect(capturedReturnAgainstInvoiceId, 'ACC-SINV-2026-0001');
  });

  testWidgets('payment action appears for submitted invoice with outstanding amount', (
    WidgetTester tester,
  ) async {
    final _TestSalesInvoicesListController controller =
        _TestSalesInvoicesListController(invoices: <SalesInvoiceEntity>[
      buildInvoice(outstandingAmount: 1200, status: 'Overdue'),
    ]);
    final _MockPrintActionCoordinator printCoordinator =
        _MockPrintActionCoordinator();
    when(
      () => printCoordinator.prepareSavedSetup(
        any(),
        invoice: any(named: 'invoice'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => printCoordinator.printWithSavedSetup(
        any(),
        invoice: any(named: 'invoice'),
      ),
    ).thenAnswer((_) async {});

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          authControllerProvider.overrideWith(
            (Ref ref) => _TestAuthController(
              ref: ref,
              seededSession: buildSession(
                username: 'cashier@example.com',
                roles: const <String>['BCN Eazy POS Cashier'],
                permissions: <String, PermissionFlags>{
                  AppModule.salesInvoices.key: fullCrudPermission,
                },
              ),
            ),
          ),
          salesInvoicesControllerProvider.overrideWith((Ref ref) => controller),
          printActionCoordinatorProvider.overrideWithValue(printCoordinator),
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
                SalesInvoiceListPage(),
                AppMessageOverlay(),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pumpAndSettle();

    await tester.tap(find.byType(PopupMenuButton<String>).first);
    await tester.pumpAndSettle();

    expect(find.text('Payment'), findsOneWidget);
  });

  testWidgets('print action primes saved setup and prints with the list invoice', (
    WidgetTester tester,
  ) async {
    final SalesInvoiceEntity invoice = buildInvoice();
    final _TestSalesInvoicesListController controller =
        _TestSalesInvoicesListController(invoices: <SalesInvoiceEntity>[
      invoice,
    ]);
    final _MockPrintActionCoordinator printCoordinator =
        _MockPrintActionCoordinator();
    int prepareCalls = 0;
    when(
      () => printCoordinator.prepareSavedSetup(
        any(),
        invoice: any(named: 'invoice'),
      ),
    ).thenAnswer((_) async {
      prepareCalls += 1;
    });
    when(
      () => printCoordinator.printWithSavedSetup(
        any(),
        invoice: any(named: 'invoice'),
      ),
    ).thenAnswer((_) async {});

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          authControllerProvider.overrideWith(
            (Ref ref) => _TestAuthController(
              ref: ref,
              seededSession: buildSession(
                username: 'cashier@example.com',
                roles: const <String>['BCN Eazy POS Cashier'],
                permissions: <String, PermissionFlags>{
                  AppModule.salesInvoices.key: fullCrudPermission,
                },
              ),
            ),
          ),
          salesInvoicesControllerProvider.overrideWith((Ref ref) => controller),
          printActionCoordinatorProvider.overrideWithValue(printCoordinator),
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
                SalesInvoiceListPage(),
                AppMessageOverlay(),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pumpAndSettle();

    expect(prepareCalls, greaterThanOrEqualTo(1));

    await tester.tap(find.byType(PopupMenuButton<String>).first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Print'));
    await tester.pumpAndSettle();

    verify(
      () => printCoordinator.printWithSavedSetup(
        any(),
        invoice: invoice,
      ),
    ).called(1);
  });
}
