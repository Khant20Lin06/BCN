import 'package:flutter/material.dart';
import 'package:frappe_mobile_item_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:talker_flutter/talker_flutter.dart';

import 'package:frappe_mobile_item_app/core/error/failure.dart';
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
import 'package:frappe_mobile_item_app/features/purchase_invoices/domain/entities/purchase_invoice_entity.dart';
import 'package:frappe_mobile_item_app/features/purchase_invoices/presentation/controllers/purchase_invoices_controller.dart';
import 'package:frappe_mobile_item_app/features/purchase_invoices/presentation/pages/purchase_invoice_list_page.dart';
import 'package:frappe_mobile_item_app/features/purchase_invoices/presentation/state/purchase_invoices_state.dart';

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

class _TestPurchaseInvoicesListController extends PurchaseInvoicesController {
  _TestPurchaseInvoicesListController({
    required List<PurchaseInvoiceEntity> invoices,
  }) : _seededInvoices = invoices,
       super(_MockFrappeApiClient()) {
    state = PurchaseInvoicesState(
      status: PurchaseInvoicesStatus.success,
      purchaseInvoices: invoices,
      searchQuery: '',
      hasMore: false,
      isLoadingMore: false,
    );
  }

  final List<PurchaseInvoiceEntity> _seededInvoices;

  @override
  Future<void> loadPurchaseInvoices({bool resetSearch = true}) async {
    state = PurchaseInvoicesState(
      status: PurchaseInvoicesStatus.success,
      purchaseInvoices: _seededInvoices,
      searchQuery: '',
      hasMore: false,
      isLoadingMore: false,
    );
  }

  @override
  Future<void> loadMorePurchaseInvoices() async {}

  @override
  Future<void> prefetchItemOptions({int? limit}) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  PurchaseInvoiceEntity buildInvoice() {
    return const PurchaseInvoiceEntity(
      id: 'ACC-PINV-2026-0001',
      supplier: 'Asia Supplier',
      company: 'BCN Trading',
      currency: 'MMK',
      warehouse: 'Stores - BT',
      updateStock: true,
      isPaid: false,
      paymentMode: '',
      cashBankAccount: '',
      paymentAmount: 0,
      outstandingAmount: 125000,
      status: 'Overdue',
      docStatus: 1,
      isReturn: false,
      grandTotal: 125000,
    );
  }

  testWidgets('overdue purchase invoices expose payment action in row menu', (
    WidgetTester tester,
  ) async {
    final _TestPurchaseInvoicesListController controller =
        _TestPurchaseInvoicesListController(
      invoices: <PurchaseInvoiceEntity>[buildInvoice()],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          authControllerProvider.overrideWith(
            (Ref ref) => _TestAuthController(
              ref: ref,
              seededSession: buildSession(
                username: 'cashier@example.com',
                permissions: <String, PermissionFlags>{
                  AppModule.purchaseInvoices.key: fullCrudPermission,
                },
              ),
            ),
          ),
          purchaseInvoicesControllerProvider.overrideWith(
            (Ref ref) => controller,
          ),
          frappeRealtimeServiceProvider.overrideWith(
            (Ref ref) => _FakeFrappeRealtimeService(),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: PurchaseInvoiceListPage(),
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
}
