import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:talker_flutter/talker_flutter.dart';

import 'package:frappe_mobile_item_app/app/app.dart';
import 'package:frappe_mobile_item_app/core/error/failure.dart';
import 'package:frappe_mobile_item_app/core/network/frappe_api_client.dart';
import 'package:frappe_mobile_item_app/core/permissions/app_permission_resolver.dart';
import 'package:frappe_mobile_item_app/core/permissions/permission_flags.dart';
import 'package:frappe_mobile_item_app/core/realtime/frappe_realtime_service.dart';
import 'package:frappe_mobile_item_app/core/storage/local_database.dart';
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
import 'package:frappe_mobile_item_app/features/customers/data/datasources/customer_remote_ds.dart';
import 'package:frappe_mobile_item_app/features/customers/domain/entities/customer_entity.dart';
import 'package:frappe_mobile_item_app/features/customers/presentation/controllers/customers_controller.dart';
import 'package:frappe_mobile_item_app/features/items/domain/entities/item_batch_option.dart';
import 'package:frappe_mobile_item_app/features/items/domain/entities/item_entity.dart';
import 'package:frappe_mobile_item_app/features/items/domain/entities/item_transaction_meta.dart';
import 'package:frappe_mobile_item_app/features/items/domain/entities/item_uom_row.dart';
import 'package:frappe_mobile_item_app/features/items/domain/usecases/get_item_groups_usecase.dart';
import 'package:frappe_mobile_item_app/features/items/domain/value_objects/item_query.dart';
import 'package:frappe_mobile_item_app/features/items/presentation/state/items_state.dart';
import 'package:frappe_mobile_item_app/features/pos/data/datasources/pos_local_ds.dart';
import 'package:frappe_mobile_item_app/features/pos/data/repositories/pos_catalog_repository_impl.dart';
import 'package:frappe_mobile_item_app/features/pos/presentation/controllers/pos_catalog_controller.dart';
import 'package:frappe_mobile_item_app/features/pos_profiles/domain/entities/pos_profile_entity.dart';
import 'package:frappe_mobile_item_app/features/pos_profiles/presentation/controllers/pos_profiles_controller.dart';
import 'package:frappe_mobile_item_app/features/sales_invoices/presentation/controllers/sales_invoices_controller.dart';

import '../test/test_helpers/pos_test_fixtures.dart';
import '../test/test_helpers/session_test_fixtures.dart';

class _MockFrappeApiClient extends Mock implements FrappeApiClient {}

class _MockPosCatalogRepository extends Mock implements PosCatalogRepositoryImpl {}

class _MockGetItemGroupsUseCase extends Mock implements GetItemGroupsUseCase {}

class _MemorySecureStorageService extends SecureStorageService {
  _MemorySecureStorageService({String? preferredBaseUrl})
    : _preferredBaseUrl = preferredBaseUrl,
      super(const FlutterSecureStorage());

  String? _preferredBaseUrl;
  SessionEntity? _session;

  @override
  Future<void> saveSession(SessionEntity session) async {
    _session = session;
    _preferredBaseUrl = session.baseUrl;
  }

  @override
  Future<SessionEntity?> getSession() async => _session;

  @override
  Future<void> clearSession() async {
    _session = null;
  }

  @override
  Future<void> savePreferredBaseUrl(String baseUrl) async {
    _preferredBaseUrl = baseUrl.trim();
  }

  @override
  Future<String?> getPreferredBaseUrl() async => _preferredBaseUrl;

  @override
  Future<void> clearPreferredBaseUrl() async {
    _preferredBaseUrl = null;
  }
}

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({
    required this.loginSession,
    required this.storageService,
  });

  final SessionEntity loginSession;
  final _MemorySecureStorageService storageService;

  @override
  Future<Either<Failure, SessionEntity?>> getSession() async {
    return Right<Failure, SessionEntity?>(await storageService.getSession());
  }

  @override
  Future<Either<Failure, SessionEntity>> login(LoginInput input) async {
    final SessionEntity session = loginSession.copyWith(username: input.email.trim());
    await storageService.saveSession(session);
    return Right<Failure, SessionEntity>(session);
  }

  @override
  Future<Either<Failure, void>> logout() async {
    await storageService.clearSession();
    return const Right<Failure, void>(null);
  }

  @override
  Future<Either<Failure, String>> requestPasswordReset(String email) async {
    return const Right<Failure, String>('sent');
  }
}

class _SmokeAuthController extends AuthController {
  _SmokeAuthController({
    required super.ref,
    required SessionEntity loginSession,
    required _MemorySecureStorageService storageService,
  }) : super(
         loginUseCase: LoginUseCase(
           _FakeAuthRepository(
             loginSession: loginSession,
             storageService: storageService,
           ),
         ),
         getSessionUseCase: GetSessionUseCase(
           _FakeAuthRepository(
             loginSession: loginSession,
             storageService: storageService,
           ),
         ),
         logoutUseCase: LogoutUseCase(
           _FakeAuthRepository(
             loginSession: loginSession,
             storageService: storageService,
           ),
         ),
         requestPasswordResetUseCase: RequestPasswordResetUseCase(
           _FakeAuthRepository(
             loginSession: loginSession,
             storageService: storageService,
           ),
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

class _TestPosCatalogController extends PosCatalogController {
  _TestPosCatalogController({required List<ItemEntity> items})
    : _items = List<ItemEntity>.unmodifiable(items),
      super(
        apiClient: _MockFrappeApiClient(),
        repository: _MockPosCatalogRepository(),
        getItemGroupsUseCase: _MockGetItemGroupsUseCase(),
      ) {
    state = _seedState();
  }

  final List<ItemEntity> _items;

  ItemsState _seedState() {
    return ItemsState(
      status: ItemsStatus.success,
      items: _items,
      query: const ItemQuery(disabled: false),
      hasMore: false,
      itemGroups: _items
          .map((ItemEntity item) => item.itemGroup.trim())
          .where((String value) => value.isNotEmpty)
          .toSet()
          .toList(growable: false),
      viewMode: ItemListViewMode.list,
    );
  }

  @override
  Future<void> loadInitial() async {
    state = _seedState();
  }

  @override
  Future<void> loadNextPage() async {}

  @override
  Future<ItemEntity?> getItemDetail(String id) async {
    for (final ItemEntity item in _items) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }

  @override
  Future<String?> findExactItemIdForBarcodeOrCode(String value) async {
    final String normalized = value.trim().toLowerCase();
    for (final ItemEntity item in _items) {
      if (item.id.toLowerCase() == normalized ||
          (item.itemCode ?? '').trim().toLowerCase() == normalized ||
          (item.barcode ?? '').trim().toLowerCase() == normalized) {
        return item.id;
      }
    }
    return null;
  }
}

class _TestPosProfilesController extends PosProfilesController {
  _TestPosProfilesController({required this.profile})
    : super(_MockFrappeApiClient());

  final PosProfileEntity profile;

  @override
  Future<PosProfileEntity?> getDefaultPosProfileForUser(String username) async {
    return profile.hasDefaultUser(username) ? profile : null;
  }
}

class _TestSalesInvoicesController extends SalesInvoicesController {
  _TestSalesInvoicesController({
    required this.customerOptions,
    required this.warehouseOptions,
    required this.priceListOptions,
    required this.modeOfPaymentOptions,
    required this.itemMeta,
    required this.batchOptions,
    required this.priceList,
    required this.rate,
  }) : super(_MockFrappeApiClient(), logger: Talker());

  final List<SalesInvoiceCustomerOption> customerOptions;
  final List<String> warehouseOptions;
  final List<String> priceListOptions;
  final List<String> modeOfPaymentOptions;
  final ItemTransactionMeta itemMeta;
  final List<ItemBatchOption> batchOptions;
  final String priceList;
  final double rate;

  @override
  Future<List<SalesInvoiceCustomerOption>> fetchInitialCustomerOptions({
    int limit = 20,
  }) async {
    return customerOptions;
  }

  @override
  Future<List<SalesInvoiceCustomerOption>> searchCustomerOptions({
    String query = '',
    int limit = 20,
  }) async {
    return customerOptions;
  }

  @override
  Future<List<String>> fetchWarehouseOptions() async => warehouseOptions;

  @override
  Future<List<String>> fetchPriceListOptions() async => priceListOptions;

  @override
  Future<List<String>> fetchModeOfPaymentOptions() async {
    return modeOfPaymentOptions;
  }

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
  }) async {
    return <String, Map<String, double>>{
      for (final String code in itemCodes)
        code.trim(): <String, double>{'card': rate, 'nos': rate},
    };
  }
}

class _TestCustomersController extends CustomersController {
  _TestCustomersController({required this.customersById})
    : super(CustomerRemoteDataSource(apiClient: _MockFrappeApiClient()));

  final Map<String, CustomerEntity> customersById;

  @override
  Future<CustomerEntity> getCustomerDetail(String id) async {
    final String normalized = id.trim();
    return customersById[normalized] ??
        CustomerEntity(
          id: normalized,
          customerName: normalized,
          customerType: 'Company',
          customerGroup: '',
          territory: '',
          defaultPriceList: '',
          email: '',
          phoneNumber: '',
        );
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const String smokeUsername = testPosUserKey;
  late LocalDatabase database;
  late _MemorySecureStorageService storageService;
  late _TestPosCatalogController posCatalogController;
  late _TestPosProfilesController posProfilesController;
  late _TestSalesInvoicesController salesInvoicesController;
  late _TestCustomersController customersController;

  SessionEntity buildLoginSession() {
    return buildSession(
      username: smokeUsername,
      roles: const <String>['BCN Eazy POS Cashier'],
      permissions: <String, PermissionFlags>{
        AppModule.salesInvoices.key: fullCrudPermission,
        AppModule.customers.key: readOnlyPermission,
      },
    );
  }

  PosProfileEntity buildPosProfile() {
    return const PosProfileEntity(
      id: 'POS-STORE-1',
      company: 'BCN Trading',
      warehouse: 'Stores - BT',
      priceList: 'Standard Selling',
      currency: 'MMK',
      customer: 'Walk In',
      defaultUsers: <String>[smokeUsername],
      modeOfPayment: 'Cash',
      writeOffAccount: '',
      writeOffCostCenter: '',
      writeOffLimit: 0,
      disabled: false,
    );
  }

  setUp(() async {
    database = createTestLocalDatabase();
    storageService = _MemorySecureStorageService(
      preferredBaseUrl: 'https://erp.example.com',
    );

    final PosLocalDataSource dataSource = PosLocalDataSource(database: database);
    await dataSource.saveCheckoutInfo(
      userKey: smokeUsername,
      draft: buildCheckoutDraft(
        customer: 'Walk In',
        warehouse: 'Stores - BT',
        date: '2026-03-28',
      ),
    );
    await dataSource.savePaymentDraft(
      userKey: smokeUsername,
      draft: buildCheckoutDraft(
        customer: 'Walk In',
        warehouse: 'Stores - BT',
        date: '2026-03-28',
        paymentMode: 'Cash',
      ),
    );

    final ItemEntity item = buildTestItem(
      id: 'ITEM-001',
      itemCode: 'ITEM-001',
      itemName: 'Paracap 10x10x50',
      itemGroup: 'Medicine',
      stockUom: 'Card',
      hasBatchNo: true,
      standardRate: 3500,
    );
    await dataSource.upsertOpenCartEntry(
      userKey: smokeUsername,
      entry: buildPosCartEntry(
        id: 'seed-line-1',
        item: item,
        uom: 'Card',
        conversionFactor: 1,
        qty: 1,
        price: 3500,
      ),
    );

    posCatalogController = _TestPosCatalogController(items: <ItemEntity>[item]);
    posProfilesController = _TestPosProfilesController(profile: buildPosProfile());
    salesInvoicesController = _TestSalesInvoicesController(
      customerOptions: const <SalesInvoiceCustomerOption>[
        SalesInvoiceCustomerOption(value: 'Walk In', label: 'Walk In'),
      ],
      warehouseOptions: const <String>['Stores - BT'],
      priceListOptions: const <String>['Standard Selling', 'Retail Selling'],
      modeOfPaymentOptions: const <String>['Cash', 'KBZ Pay'],
      itemMeta: const ItemTransactionMeta(
        itemCode: 'ITEM-001',
        uomRows: <ItemUomRow>[
          ItemUomRow(uom: 'Card', conversionFactor: 1),
        ],
        hasBatchNo: true,
        hasSerialNo: false,
        hasExpiryDate: true,
      ),
      batchOptions: <ItemBatchOption>[
        ItemBatchOption(
          batchNo: 'A8FBDF5',
          expiryDate: DateTime(2028, 3, 23),
        ),
      ],
      priceList: 'Standard Selling',
      rate: 3500,
    );
    customersController = _TestCustomersController(
      customersById: <String, CustomerEntity>{
        'Walk In': const CustomerEntity(
          id: 'Walk In',
          customerName: 'Walk In',
          customerType: 'Company',
          customerGroup: 'Retail',
          territory: 'Yangon',
          defaultPriceList: 'Retail Selling',
          email: 'walkin@example.com',
          phoneNumber: '09123456789',
        ),
      },
    );
  });

  tearDown(() async {
    await database.close();
  });

  testWidgets('login flows into POS cart and opens checkout payment sheet', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          secureStorageServiceProvider.overrideWithValue(storageService),
          localDatabaseProvider.overrideWithValue(database),
          authControllerProvider.overrideWith(
            (Ref ref) => _SmokeAuthController(
              ref: ref,
              loginSession: buildLoginSession(),
              storageService: storageService,
            ),
          ),
          frappeRealtimeServiceProvider.overrideWith(
            (Ref ref) => _FakeFrappeRealtimeService(),
          ),
          posCatalogControllerProvider.overrideWith(
            (Ref ref) => posCatalogController,
          ),
          posProfilesControllerProvider.overrideWith(
            (Ref ref) => posProfilesController,
          ),
          customersControllerProvider.overrideWith(
            (Ref ref) => customersController,
          ),
          salesInvoicesControllerProvider.overrideWith(
            (Ref ref) => salesInvoicesController,
          ),
        ],
        child: const FrappeMobileApp(),
      ),
    );

    await _pumpUntilVisible(tester, find.text('Login to BCN'));

    await tester.enterText(
      _findTextFormFieldByHint('Username, email or phone'),
      smokeUsername,
    );
    await tester.enterText(
      _findTextFormFieldByHint('Enter your password'),
      'password123',
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.pump();

    await _pumpUntilVisible(tester, find.text('POS'));
    expect(find.text('Paracap 10x10x50'), findsOneWidget);

    GoRouter.of(tester.element(find.text('POS').first)).push('/pos/cart');
    await tester.pumpAndSettle();

    await _pumpUntilVisible(tester, find.text('Cart'));
    expect(find.text('Subtotal: MMK 3,500.00'), findsOneWidget);

    _invokeButton(tester, _findButtonByLabel('Check Out'));
    await tester.pumpAndSettle();

    await _pumpUntilVisible(tester, find.text('Process To Payment'));
    expect(find.text('Confirm Payment'), findsOneWidget);
    expect(find.text('Cash'), findsWidgets);
  });
}

Finder _findTextFormFieldByHint(String hintText) {
  if (hintText == 'Username, email or phone') {
    return find.byType(TextFormField).at(0);
  }
  return find.byType(TextFormField).at(1);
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
  fail(
    'Timed out waiting for ${finder.describeMatch(Plurality.many)}.',
  );
}
