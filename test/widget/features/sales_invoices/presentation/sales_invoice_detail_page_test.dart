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
import 'package:frappe_mobile_item_app/core/printing/sales_invoice_pdf_service.dart';
import 'package:frappe_mobile_item_app/core/printing/thermal_receipt_service.dart';
import 'package:frappe_mobile_item_app/core/printing/usb_receipt_service.dart';
import 'package:frappe_mobile_item_app/core/printing/wifi_receipt_service.dart';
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
import 'package:frappe_mobile_item_app/features/sales_invoices/presentation/pages/sales_invoice_detail_page.dart';

import '../../../../test_helpers/session_test_fixtures.dart';

class _MockFrappeApiClient extends Mock implements FrappeApiClient {}

class _MockSalesInvoicePdfService extends Mock implements SalesInvoicePdfService {}

class _MockThermalReceiptService extends Mock implements ThermalReceiptService {}

class _MockUsbReceiptService extends Mock implements UsbReceiptService {}

class _MockWifiReceiptService extends Mock implements WifiReceiptService {}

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

class _TestSalesInvoicesController extends SalesInvoicesController {
  _TestSalesInvoicesController({
    required SalesInvoiceEntity invoice,
    this.submitFailure,
    this.cancelFailure,
  }) : _currentInvoice = invoice,
       super(_MockFrappeApiClient(), logger: Talker());

  SalesInvoiceEntity _currentInvoice;
  final Failure? submitFailure;
  final Failure? cancelFailure;

  int detailLoads = 0;
  int submitCalls = 0;
  int cancelCalls = 0;
  int payCalls = 0;
  int loadSalesInvoicesCalls = 0;

  @override
  Future<SalesInvoiceEntity> getSalesInvoiceDetail(String id) async {
    detailLoads += 1;
    return _currentInvoice;
  }

  @override
  Future<void> loadSalesInvoices({bool resetSearch = true}) async {
    loadSalesInvoicesCalls += 1;
  }

  @override
  Future<Failure?> submitSalesInvoice(String id) async {
    submitCalls += 1;
    if (submitFailure != null) {
      return submitFailure;
    }
    _currentInvoice = SalesInvoiceEntity(
      id: _currentInvoice.id,
      docstatus: 1,
      customer: _currentInvoice.customer,
      company: _currentInvoice.company,
      postingDate: _currentInvoice.postingDate,
      dueDate: _currentInvoice.dueDate,
      currency: _currentInvoice.currency,
      priceList: _currentInvoice.priceList,
      sourceWarehouse: _currentInvoice.sourceWarehouse,
      updateStock: _currentInvoice.updateStock,
      isPos: _currentInvoice.isPos,
      paymentMode: _currentInvoice.paymentMode,
      cashBankAccount: _currentInvoice.cashBankAccount,
      paymentAmount: _currentInvoice.paymentAmount,
      outstandingAmount: _currentInvoice.outstandingAmount,
      grandTotal: _currentInvoice.grandTotal,
      status: 'Submitted',
      isReturn: _currentInvoice.isReturn,
      returnAgainst: _currentInvoice.returnAgainst,
      amendedFrom: _currentInvoice.amendedFrom,
      items: _currentInvoice.items,
      creation: _currentInvoice.creation,
      modified: _currentInvoice.modified,
    );
    return null;
  }

  @override
  Future<Failure?> cancelSalesInvoice(String id) async {
    cancelCalls += 1;
    if (cancelFailure != null) {
      return cancelFailure;
    }
    _currentInvoice = SalesInvoiceEntity(
      id: _currentInvoice.id,
      docstatus: 2,
      customer: _currentInvoice.customer,
      company: _currentInvoice.company,
      postingDate: _currentInvoice.postingDate,
      dueDate: _currentInvoice.dueDate,
      currency: _currentInvoice.currency,
      priceList: _currentInvoice.priceList,
      sourceWarehouse: _currentInvoice.sourceWarehouse,
      updateStock: _currentInvoice.updateStock,
      isPos: _currentInvoice.isPos,
      paymentMode: _currentInvoice.paymentMode,
      cashBankAccount: _currentInvoice.cashBankAccount,
      paymentAmount: _currentInvoice.paymentAmount,
      outstandingAmount: _currentInvoice.outstandingAmount,
      grandTotal: _currentInvoice.grandTotal,
      status: 'Cancelled',
      isReturn: _currentInvoice.isReturn,
      returnAgainst: _currentInvoice.returnAgainst,
      amendedFrom: _currentInvoice.amendedFrom,
      items: _currentInvoice.items,
      creation: _currentInvoice.creation,
      modified: _currentInvoice.modified,
    );
    return null;
  }

  @override
  Future<List<String>> fetchModeOfPaymentOptions() async {
    return const <String>['Cash', 'KBZ Pay'];
  }

  @override
  Future<List<String>> fetchCashBankAccountOptions() async {
    return const <String>['Cash - BT', 'KBZ Pay - BT'];
  }

  @override
  Future<SalesInvoicePaymentResult> paySalesInvoice({
    required String salesInvoiceId,
    required String postingDate,
    required String paymentMode,
    required String cashBankAccount,
    required double paidAmount,
  }) async {
    payCalls += 1;
    return const SalesInvoicePaymentResult(
      paymentEntryId: 'ACC-PAY-2026-0001',
    );
  }
}

class _TestPrintActionCoordinator extends PrintActionCoordinator {
  _TestPrintActionCoordinator({required SalesInvoicesController salesController})
    : super(
        printService: _MockSalesInvoicePdfService(),
        thermalReceiptService: _MockThermalReceiptService(),
        usbReceiptService: _MockUsbReceiptService(),
        wifiReceiptService: _MockWifiReceiptService(),
        salesInvoicesController: salesController,
      );

  int printCalls = 0;
  int prepareCalls = 0;
  SalesInvoiceEntity? lastInvoice;

  @override
  Future<void> prepareSavedSetup(
    BuildContext context, {
    required SalesInvoiceEntity invoice,
  }) async {
    prepareCalls += 1;
    lastInvoice = invoice;
  }

  @override
  Future<void> showPrintActions(
    BuildContext context, {
      required SalesInvoiceEntity invoice,
  }) async {
    printCalls += 1;
    lastInvoice = invoice;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  SessionEntity buildInvoiceSession() {
    return buildSession(
      username: 'cashier@example.com',
      roles: const <String>['BCN Eazy POS Cashier'],
      permissions: <String, PermissionFlags>{
        AppModule.salesInvoices.key: fullCrudPermission,
      },
    );
  }

  SalesInvoiceEntity buildInvoice({
    required int docstatus,
    required String status,
    double? outstandingAmount,
  }) {
    return SalesInvoiceEntity(
      id: 'ACC-SINV-2026-0001',
      docstatus: docstatus,
      customer: 'Walk In',
      company: 'BCN Trading',
      postingDate: DateTime(2026, 3, 28),
      dueDate: DateTime(2026, 4, 10),
      currency: 'MMK',
      priceList: 'Standard Selling',
      sourceWarehouse: 'Stores - BT',
      updateStock: true,
      isPos: true,
      paymentMode: 'Cash',
      paymentAmount: 3500,
      cashBankAccount: 'Cash - BT',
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

  Future<void> pumpDetail(
    WidgetTester tester, {
    required _TestSalesInvoicesController salesController,
    _TestPrintActionCoordinator? printCoordinator,
    SessionEntity? session,
    void Function(String? returnAgainstInvoiceId)? onPosRouteBuild,
  }) async {
    final GoRouter router = GoRouter(
      initialLocation: '/sales-invoices/ACC-SINV-2026-0001',
      routes: <RouteBase>[
        GoRoute(
          path: '/sales-invoices/:id',
          builder: (BuildContext context, GoRouterState state) {
            return Scaffold(
              body: Stack(
                children: const <Widget>[
                  SalesInvoiceDetailPage(
                    salesInvoiceId: 'ACC-SINV-2026-0001',
                  ),
                  AppMessageOverlay(),
                ],
              ),
            );
          },
        ),
        if (onPosRouteBuild != null)
          GoRoute(
            path: '/pos/cart',
            builder: (BuildContext context, GoRouterState state) {
              final String? returnAgainstInvoiceId = state.extra is Map
                  ? (state.extra as Map)['returnAgainstInvoiceId']?.toString()
                  : null;
              onPosRouteBuild(returnAgainstInvoiceId);
              return const Scaffold(body: Text('POS Route'));
            },
          ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          authControllerProvider.overrideWith(
            (Ref ref) => _TestAuthController(
              ref: ref,
              seededSession: session ?? buildInvoiceSession(),
            ),
          ),
          salesInvoicesControllerProvider.overrideWith(
            (Ref ref) => salesController,
          ),
          printActionCoordinatorProvider.overrideWith(
            (Ref ref) =>
                printCoordinator ??
                _TestPrintActionCoordinator(salesController: salesController),
          ),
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
  }

  group('SalesInvoiceDetailPage actions', () {
    testWidgets('routes print button to print action coordinator', (
      WidgetTester tester,
    ) async {
      final _TestSalesInvoicesController controller = _TestSalesInvoicesController(
        invoice: buildInvoice(docstatus: 1, status: 'Paid'),
      );
      final _TestPrintActionCoordinator printCoordinator =
          _TestPrintActionCoordinator(salesController: controller);

      await pumpDetail(
        tester,
        salesController: controller,
        printCoordinator: printCoordinator,
      );

      expect(printCoordinator.prepareCalls, 1);
      expect(printCoordinator.lastInvoice?.id, 'ACC-SINV-2026-0001');

      await tester.tap(find.widgetWithText(OutlinedButton, 'Print'));
      await tester.pumpAndSettle();

      expect(printCoordinator.printCalls, 1);
      expect(printCoordinator.lastInvoice?.id, 'ACC-SINV-2026-0001');
    });

    testWidgets('submit success shows success message and refreshes detail state', (
      WidgetTester tester,
    ) async {
      final _TestSalesInvoicesController controller = _TestSalesInvoicesController(
        invoice: buildInvoice(docstatus: 0, status: 'Draft'),
      );

      await pumpDetail(tester, salesController: controller);

      await tester.ensureVisible(find.text('Submit Sales Invoice'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Submit Sales Invoice'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Submit'));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(controller.submitCalls, 1);
      expect(find.text('Sales invoice submitted.'), findsOneWidget);
      expect(find.text('Cancel Sales Invoice'), findsOneWidget);
      expect(find.text('Submit Sales Invoice'), findsNothing);
      expect(controller.detailLoads, greaterThanOrEqualTo(2));
    });

    testWidgets('submit failure shows failure message and keeps draft actions', (
      WidgetTester tester,
    ) async {
      final _TestSalesInvoicesController controller = _TestSalesInvoicesController(
        invoice: buildInvoice(docstatus: 0, status: 'Draft'),
        submitFailure: const ValidationFailure(message: 'Submit blocked.'),
      );

      await pumpDetail(tester, salesController: controller);

      await tester.ensureVisible(find.text('Submit Sales Invoice'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Submit Sales Invoice'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Submit'));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(controller.submitCalls, 1);
      expect(find.text('Submit blocked.'), findsOneWidget);
      expect(find.text('Submit Sales Invoice'), findsOneWidget);
      expect(find.text('Cancel Sales Invoice'), findsNothing);
      expect(controller.detailLoads, 1);
    });

    testWidgets('cancel success shows success message and refreshes cancelled actions', (
      WidgetTester tester,
    ) async {
      final _TestSalesInvoicesController controller = _TestSalesInvoicesController(
        invoice: buildInvoice(docstatus: 1, status: 'Submitted'),
      );

      await pumpDetail(tester, salesController: controller);

      await tester.ensureVisible(find.text('Cancel Sales Invoice'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel Sales Invoice'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel Invoice'));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(controller.cancelCalls, 1);
      expect(
        find.text('Sales invoice cancelled. You can amend or delete it now.'),
        findsOneWidget,
      );
      expect(find.text('Amend Sales Invoice'), findsOneWidget);
      expect(find.text('Cancel Sales Invoice'), findsNothing);
      expect(controller.detailLoads, greaterThanOrEqualTo(2));
    });

    testWidgets('cancel failure shows failure message and keeps submitted actions', (
      WidgetTester tester,
    ) async {
      final _TestSalesInvoicesController controller = _TestSalesInvoicesController(
        invoice: buildInvoice(docstatus: 1, status: 'Submitted'),
        cancelFailure: const ServerFailure(message: 'Cancel blocked.'),
      );

      await pumpDetail(tester, salesController: controller);

      await tester.ensureVisible(find.text('Cancel Sales Invoice'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel Sales Invoice'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel Invoice'));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(controller.cancelCalls, 1);
      expect(find.text('Cancel blocked.'), findsOneWidget);
      expect(find.text('Cancel Sales Invoice'), findsOneWidget);
      expect(find.text('Amend Sales Invoice'), findsNothing);
      expect(controller.detailLoads, 1);
    });

    testWidgets('create return action opens POS route with source invoice id', (
      WidgetTester tester,
    ) async {
      final _TestSalesInvoicesController controller = _TestSalesInvoicesController(
        invoice: buildInvoice(docstatus: 1, status: 'Submitted'),
      );
      String? capturedReturnAgainstInvoiceId;

      await pumpDetail(
        tester,
        salesController: controller,
        onPosRouteBuild: (String? returnAgainstInvoiceId) {
          capturedReturnAgainstInvoiceId = returnAgainstInvoiceId;
        },
      );

      await tester.ensureVisible(find.text('Create Return Invoice'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create Return Invoice'));
      await tester.pumpAndSettle();

      expect(find.text('POS Route'), findsOneWidget);
      expect(capturedReturnAgainstInvoiceId, 'ACC-SINV-2026-0001');
    });

    testWidgets('payment action opens payment sheet for overdue invoice', (
      WidgetTester tester,
    ) async {
      final _TestSalesInvoicesController controller = _TestSalesInvoicesController(
        invoice: buildInvoice(
          docstatus: 1,
          status: 'Overdue',
          outstandingAmount: 1200,
        ),
      );

      await pumpDetail(tester, salesController: controller);

      await tester.ensureVisible(find.text('Payment'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Payment'));
      await tester.pumpAndSettle();

      expect(find.text('Proceed to Payment'), findsOneWidget);
      expect(find.text('Sales Invoice'), findsOneWidget);
    });
  });
}
