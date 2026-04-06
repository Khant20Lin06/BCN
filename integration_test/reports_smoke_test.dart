import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:talker_flutter/talker_flutter.dart';

import 'package:frappe_mobile_item_app/core/error/app_exception.dart';
import 'package:frappe_mobile_item_app/core/error/failure.dart';
import 'package:frappe_mobile_item_app/core/network/frappe_api_client.dart';
import 'package:frappe_mobile_item_app/core/realtime/frappe_realtime_service.dart';
import 'package:frappe_mobile_item_app/core/storage/secure_storage_service.dart';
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
import 'package:frappe_mobile_item_app/features/reports/data/datasources/available_batch_report_remote_ds.dart';
import 'package:frappe_mobile_item_app/features/reports/data/datasources/frappe_report_remote_ds.dart';
import 'package:frappe_mobile_item_app/features/reports/domain/entities/app_report_catalog.dart';
import 'package:frappe_mobile_item_app/features/reports/domain/entities/frappe_report_filter_seed.dart';
import 'package:frappe_mobile_item_app/features/reports/domain/entities/frappe_report_result.dart';
import 'package:frappe_mobile_item_app/features/reports/presentation/pages/available_batch_report_page.dart';
import 'package:frappe_mobile_item_app/features/reports/presentation/pages/frappe_report_page.dart';

class _MockFrappeApiClient extends Mock implements FrappeApiClient {}

class _MemorySecureStorageService extends SecureStorageService {
  _MemorySecureStorageService() : super(const FlutterSecureStorage());
}

class _FakeAuthRepository implements AuthRepository {
  const _FakeAuthRepository();

  @override
  Future<Either<Failure, SessionEntity?>> getSession() async {
    return const Right<Failure, SessionEntity?>(null);
  }

  @override
  Future<Either<Failure, SessionEntity>> login(LoginInput input) async {
    return const Left<Failure, SessionEntity>(
      ValidationFailure(message: 'Not used in smoke test.'),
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

class _SmokeAuthController extends AuthController {
  _SmokeAuthController({required super.ref})
    : super(
        loginUseCase: LoginUseCase(const _FakeAuthRepository()),
        getSessionUseCase: GetSessionUseCase(const _FakeAuthRepository()),
        logoutUseCase: LogoutUseCase(const _FakeAuthRepository()),
        requestPasswordResetUseCase: RequestPasswordResetUseCase(
          const _FakeAuthRepository(),
        ),
      ) {
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  @override
  Future<void> initialize() async {
    state = const AuthState(status: AuthStatus.unauthenticated);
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

class _SuccessFrappeReportRemoteDataSource extends FrappeReportRemoteDataSource {
  _SuccessFrappeReportRemoteDataSource({
    required this.seed,
    required this.result,
  }) : super(
         apiClient: _MockFrappeApiClient(),
         storageService: _MemorySecureStorageService(),
         logger: Talker(),
       );

  final FrappeReportFilterSeed seed;
  final FrappeReportResult result;
  int fetchSeedCalls = 0;
  int fetchReportCalls = 0;

  @override
  Future<FrappeReportFilterSeed> fetchFilterSeed(
    AppReportDefinition definition,
  ) async {
    fetchSeedCalls += 1;
    return seed;
  }

  @override
  Future<FrappeReportResult> fetchReport(
    AppReportDefinition definition, {
    bool forceRefresh = false,
    Map<String, dynamic>? overrideFilters,
  }) async {
    fetchReportCalls += 1;
    return result;
  }
}

class _FlakyAvailableBatchReportRemoteDataSource
    extends AvailableBatchReportRemoteDataSource {
  _FlakyAvailableBatchReportRemoteDataSource({
    required this.seed,
    required this.result,
  }) : super(
         apiClient: _MockFrappeApiClient(),
         storageService: _MemorySecureStorageService(),
         logger: Talker(),
       );

  final FrappeReportFilterSeed seed;
  final FrappeReportResult result;
  int fetchSeedCalls = 0;
  int fetchReportCalls = 0;

  @override
  Future<FrappeReportFilterSeed> fetchFilterSeed() async {
    fetchSeedCalls += 1;
    return seed;
  }

  @override
  Future<FrappeReportResult> fetchReport({
    bool forceRefresh = false,
    Map<String, dynamic>? overrideFilters,
  }) async {
    fetchReportCalls += 1;
    if (fetchReportCalls == 1) {
      throw AppException(message: 'Unable to load the report from the server.');
    }
    return result;
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('generic report opens and refreshes with table data', (
    WidgetTester tester,
  ) async {
    final _SuccessFrappeReportRemoteDataSource dataSource =
        _SuccessFrappeReportRemoteDataSource(
          seed: FrappeReportFilterSeed(
            companyOptions: const <String>['BCN Trading'],
            defaultCompany: 'BCN Trading',
            defaultFromDate: DateTime(2026, 3, 30),
            defaultToDate: DateTime(2026, 3, 30),
            showCompany: true,
            showFromDate: true,
            showToDate: true,
          ),
          result: const FrappeReportResult(
            columns: <FrappeReportColumn>[
              FrappeReportColumn(label: 'Item Group', fieldname: 'item_group'),
              FrappeReportColumn(label: 'Amount', fieldname: 'amount'),
            ],
            rows: <List<dynamic>>[
              <dynamic>['Medicine', 17500],
            ],
            summary: <FrappeReportSummaryItem>[],
          ),
        );

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          secureStorageServiceProvider.overrideWithValue(
            _MemorySecureStorageService(),
          ),
          authControllerProvider.overrideWith((Ref ref) {
            final _SmokeAuthController controller = _SmokeAuthController(
              ref: ref,
            );
            controller.initialize();
            return controller;
          }),
          frappeRealtimeServiceProvider.overrideWith(
            (Ref ref) => _FakeFrappeRealtimeService(),
          ),
          frappeReportRemoteDataSourceProvider.overrideWithValue(dataSource),
        ],
        child: MaterialApp(
          home: Scaffold(
            drawer: const Drawer(),
            body: FrappeReportPage(
              definition: AppReportCatalog.bySlug('bcn-sales-summary-by-item')!,
            ),
          ),
        ),
      ),
    );

    await _pumpUntilVisible(tester, find.text('BCN Sales Summary by Item'));
    await _pumpUntilVisible(tester, find.text('Medicine'));
    expect(find.text('17,500'), findsOneWidget);
    expect(dataSource.fetchSeedCalls, 1);
    expect(dataSource.fetchReportCalls, 1);

    await tester.tap(find.byTooltip('Refresh'));
    await tester.pumpAndSettle();

    expect(dataSource.fetchReportCalls, 2);
    expect(find.text('Medicine'), findsOneWidget);
  });

  testWidgets('available batch report shows retry state then recovers on retry', (
    WidgetTester tester,
  ) async {
    final _FlakyAvailableBatchReportRemoteDataSource dataSource =
        _FlakyAvailableBatchReportRemoteDataSource(
          seed: FrappeReportFilterSeed(
            companyOptions: const <String>['BCN Trading'],
            defaultCompany: 'BCN Trading',
            defaultDate: DateTime(2026, 3, 30),
            showCompany: true,
            showDate: true,
          ),
          result: const FrappeReportResult(
            columns: <FrappeReportColumn>[
              FrappeReportColumn(label: 'Batch No', fieldname: 'batch_no'),
              FrappeReportColumn(
                label: 'Balance Qty',
                fieldname: 'balance_qty',
              ),
            ],
            rows: <List<dynamic>>[
              <dynamic>['A8FBDF5', 95],
            ],
            summary: <FrappeReportSummaryItem>[],
          ),
        );

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          secureStorageServiceProvider.overrideWithValue(
            _MemorySecureStorageService(),
          ),
          authControllerProvider.overrideWith((Ref ref) {
            final _SmokeAuthController controller = _SmokeAuthController(
              ref: ref,
            );
            controller.initialize();
            return controller;
          }),
          frappeRealtimeServiceProvider.overrideWith(
            (Ref ref) => _FakeFrappeRealtimeService(),
          ),
          availableBatchReportRemoteDataSourceProvider.overrideWithValue(
            dataSource,
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(
            drawer: Drawer(),
            body: AvailableBatchReportPage(),
          ),
        ),
      ),
    );

    await _pumpUntilVisible(tester, find.text('Available Batch Report'));
    await _pumpUntilVisible(tester, find.text('Unable to load report'));
    await _pumpUntilVisible(tester, find.text('Retry'));
    expect(dataSource.fetchReportCalls, 1);

    _invokeButton(tester, _findButtonByLabel('Retry'));
    await tester.pumpAndSettle();

    await _pumpUntilVisible(tester, find.text('A8FBDF5'));
    expect(find.text('95'), findsOneWidget);
    expect(dataSource.fetchReportCalls, 2);
  });
}

Future<void> _pumpUntilVisible(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 10),
}) async {
  final DateTime deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) {
      return;
    }
  }
  fail('Timed out waiting for ${finder.describeMatch(Plurality.many)}.');
}

Finder _findButtonByLabel(String label) {
  return find.ancestor(
    of: find.text(label).first,
    matching: find.byWidgetPredicate(
      (Widget widget) => widget is ButtonStyleButton,
    ),
  ).first;
}

void _invokeButton(WidgetTester tester, Finder finder) {
  final ButtonStyleButton button = tester.widget<ButtonStyleButton>(finder);
  final VoidCallback? onPressed = button.onPressed;
  expect(onPressed, isNotNull);
  onPressed!.call();
}
