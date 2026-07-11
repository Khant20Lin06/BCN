import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:talker_flutter/talker_flutter.dart';

import 'package:erpnext_mobile/app/app.dart';
import 'package:erpnext_mobile/l10n/app_localizations.dart';
import 'package:erpnext_mobile/core/error/failure.dart';
import 'package:erpnext_mobile/core/network/frappe_api_client.dart';
import 'package:erpnext_mobile/core/permissions/app_permission_resolver.dart';
import 'package:erpnext_mobile/core/permissions/permission_flags.dart';
import 'package:erpnext_mobile/core/printing/sales_invoice_pdf_service.dart';
import 'package:erpnext_mobile/core/printing/thermal_receipt_service.dart';
import 'package:erpnext_mobile/core/printing/usb_receipt_service.dart';
import 'package:erpnext_mobile/core/printing/wifi_receipt_service.dart';
import 'package:erpnext_mobile/core/realtime/frappe_realtime_service.dart';
import 'package:erpnext_mobile/core/storage/local_database.dart';
import 'package:erpnext_mobile/core/storage/secure_storage_service.dart';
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
import 'package:erpnext_mobile/features/customers/data/datasources/customer_remote_ds.dart';
import 'package:erpnext_mobile/features/customers/domain/entities/customer_entity.dart';
import 'package:erpnext_mobile/features/customers/presentation/controllers/customers_controller.dart';
import 'package:erpnext_mobile/features/items/domain/entities/item_batch_option.dart';
import 'package:erpnext_mobile/features/items/domain/entities/item_entity.dart';
import 'package:erpnext_mobile/features/items/domain/entities/item_transaction_meta.dart';
import 'package:erpnext_mobile/features/items/domain/entities/item_uom_row.dart';
import 'package:erpnext_mobile/features/items/domain/usecases/get_item_groups_usecase.dart';
import 'package:erpnext_mobile/features/items/domain/value_objects/item_query.dart';
import 'package:erpnext_mobile/features/items/presentation/state/items_state.dart';
import 'package:erpnext_mobile/features/pos/data/datasources/pos_local_ds.dart';
import 'package:erpnext_mobile/features/pos/data/repositories/pos_catalog_repository_impl.dart';
import 'package:erpnext_mobile/features/pos/domain/entities/pos_cart_models.dart';
import 'package:erpnext_mobile/features/pos/presentation/controllers/pos_cart_controller.dart';
import 'package:erpnext_mobile/features/pos/presentation/controllers/pos_catalog_controller.dart';
import 'package:erpnext_mobile/features/pos/presentation/controllers/pos_checkout_draft_controller.dart';
import 'package:erpnext_mobile/features/pos/presentation/controllers/pos_checkout_flow_controller.dart';
import 'package:erpnext_mobile/features/pos/presentation/pages/pos_page.dart';
import 'package:erpnext_mobile/features/pos_profiles/domain/entities/pos_profile_entity.dart';
import 'package:erpnext_mobile/features/pos_profiles/presentation/controllers/pos_profiles_controller.dart';
import 'package:erpnext_mobile/features/sales_invoices/domain/entities/sales_invoice_entity.dart';
import 'package:erpnext_mobile/features/sales_invoices/presentation/controllers/print_action_coordinator.dart';
import 'package:erpnext_mobile/features/sales_invoices/presentation/controllers/sales_invoices_controller.dart';

import '../../test_helpers/pos_test_fixtures.dart';
import '../../test_helpers/session_test_fixtures.dart';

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

class _ReadyAuthController extends AuthController {
  _ReadyAuthController({
    required super.ref,
    required SessionEntity session,
    required _MemorySecureStorageService storageService,
  }) : _session = session,
       super(
         loginUseCase: LoginUseCase(
           _FakeAuthRepository(
             loginSession: session,
             storageService: storageService,
           ),
         ),
         getSessionUseCase: GetSessionUseCase(
           _FakeAuthRepository(
             loginSession: session,
             storageService: storageService,
           ),
         ),
         logoutUseCase: LogoutUseCase(
           _FakeAuthRepository(
             loginSession: session,
             storageService: storageService,
           ),
         ),
         requestPasswordResetUseCase: RequestPasswordResetUseCase(
           _FakeAuthRepository(
             loginSession: session,
             storageService: storageService,
           ),
         ),
       ) {
    state = AuthState(status: AuthStatus.authenticated, session: session);
  }

  final SessionEntity _session;

  @override
  Future<void> initialize() async {
    state = AuthState(status: AuthStatus.authenticated, session: _session);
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

class _ControllableFrappeRealtimeService extends FrappeRealtimeService {
  _ControllableFrappeRealtimeService() : super(logger: Talker());

  final StreamController<FrappeRealtimeEvent> _controller =
      StreamController<FrappeRealtimeEvent>.broadcast();

  @override
  Stream<FrappeRealtimeEvent> eventsForDoctype(String doctype) {
    final String normalized = doctype.trim();
    return _controller.stream.where(
      (FrappeRealtimeEvent event) => event.doctype == normalized,
    );
  }

  @override
  Future<void> syncSession(SessionEntity? session) async {}

  @override
  Future<void> retainDoctype(String doctype) async {}

  @override
  Future<void> releaseDoctype(String doctype) async {}

  void emitDoctypeUpdate(String doctype) {
    final String normalized = doctype.trim();
    _controller.add(
      FrappeRealtimeEvent(
        event: 'doc_update',
        doctype: normalized,
        message: <String, dynamic>{'doctype': normalized},
        raw: <String, dynamic>{'doctype': normalized},
      ),
    );
  }

  @override
  void dispose() {
    unawaited(_controller.close());
    super.dispose();
  }
}

class _TestPosCatalogController extends PosCatalogController {
  _TestPosCatalogController({required List<ItemEntity> items})
    : _items = List<ItemEntity>.unmodifiable(items),
      super(
        apiClient: _MockFrappeApiClient(),
        repository: _MockPosCatalogRepository(),
        getItemGroupsUseCase: _MockGetItemGroupsUseCase(),
        posProfilesController: PosProfilesController(_MockFrappeApiClient()),
        username: '',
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
}

class _CountingPosCatalogController extends _TestPosCatalogController {
  _CountingPosCatalogController({required super.items});

  int loadInitialCalls = 0;

  @override
  Future<void> loadInitial() async {
    loadInitialCalls += 1;
    await super.loadInitial();
  }
}

class _RefreshingPosCatalogController extends PosCatalogController {
  _RefreshingPosCatalogController({
    required List<ItemEntity> initialItems,
    required List<ItemEntity> refreshedItems,
  }) : _initialItems = List<ItemEntity>.unmodifiable(initialItems),
       _refreshedItems = List<ItemEntity>.unmodifiable(refreshedItems),
       super(
         apiClient: _MockFrappeApiClient(),
         repository: _MockPosCatalogRepository(),
         getItemGroupsUseCase: _MockGetItemGroupsUseCase(),
         posProfilesController: PosProfilesController(_MockFrappeApiClient()),
         username: '',
       ) {
    state = _seedItemsState(_initialItems);
  }

  final List<ItemEntity> _initialItems;
  final List<ItemEntity> _refreshedItems;
  int refreshCalls = 0;
  int _loadInitialCalls = 0;

  @override
  Future<void> loadInitial() async {
    _loadInitialCalls += 1;
    if (_loadInitialCalls == 1 && refreshCalls == 0) {
      state = _seedItemsState(_initialItems);
      return;
    }
    refreshCalls += 1;
    state = _seedItemsState(_refreshedItems);
  }

  @override
  Future<void> refreshFromStart() async {
    await loadInitial();
  }

  @override
  Future<void> loadNextPage() async {}
}

class _CachedFirstPosCatalogController extends PosCatalogController {
  _CachedFirstPosCatalogController({
    required List<ItemEntity> cachedItems,
    required List<ItemEntity> remoteItems,
    this.remoteDelay = const Duration(milliseconds: 900),
  }) : _cachedItems = List<ItemEntity>.unmodifiable(cachedItems),
       _remoteItems = List<ItemEntity>.unmodifiable(remoteItems),
       super(
         apiClient: _MockFrappeApiClient(),
         repository: _MockPosCatalogRepository(),
         getItemGroupsUseCase: _MockGetItemGroupsUseCase(),
         posProfilesController: PosProfilesController(_MockFrappeApiClient()),
         username: '',
       ) {
    state = _seedItemsState(_cachedItems);
  }

  final List<ItemEntity> _cachedItems;
  final List<ItemEntity> _remoteItems;
  final Duration remoteDelay;

  @override
  Future<void> loadInitial() async {
    state = _seedItemsState(_cachedItems);
    await Future<void>.delayed(remoteDelay);
    state = _seedItemsState(_remoteItems);
  }

  @override
  Future<void> loadNextPage() async {}
}

class _LoadingStatePosCatalogController extends PosCatalogController {
  _LoadingStatePosCatalogController({
    required List<ItemEntity> cachedItems,
    required List<ItemEntity> remoteItems,
    this.remoteDelay = const Duration(milliseconds: 900),
  }) : _cachedItems = List<ItemEntity>.unmodifiable(cachedItems),
       _remoteItems = List<ItemEntity>.unmodifiable(remoteItems),
       super(
         apiClient: _MockFrappeApiClient(),
         repository: _MockPosCatalogRepository(),
         getItemGroupsUseCase: _MockGetItemGroupsUseCase(),
         posProfilesController: PosProfilesController(_MockFrappeApiClient()),
         username: '',
       ) {
    state = _seedItemsState(_cachedItems);
  }

  final List<ItemEntity> _cachedItems;
  final List<ItemEntity> _remoteItems;
  final Duration remoteDelay;

  @override
  Future<void> loadInitial() async {
    state = state.copyWith(
      status: ItemsStatus.loading,
      items: _cachedItems,
      query: const ItemQuery(disabled: false),
      hasMore: false,
      itemGroups: _cachedItems
          .map((ItemEntity item) => item.itemGroup.trim())
          .where((String value) => value.isNotEmpty)
          .toSet()
          .toList(growable: false),
      errorMessage: null,
    );
    await Future<void>.delayed(remoteDelay);
    state = _seedItemsState(_remoteItems);
  }

  @override
  Future<void> loadNextPage() async {}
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
    required this.rate,
    required this.invoiceDetail,
  }) : super(_MockFrappeApiClient(), logger: Talker());

  final List<SalesInvoiceCustomerOption> customerOptions;
  final List<String> warehouseOptions;
  final List<String> priceListOptions;
  final List<String> modeOfPaymentOptions;
  final ItemTransactionMeta itemMeta;
  final List<ItemBatchOption> batchOptions;
  final double rate;
  final SalesInvoiceEntity invoiceDetail;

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
    String? postingDate,
  }) async {
    return <String, Map<String, double>>{
      for (final String code in itemCodes)
        code.trim(): <String, double>{'card': rate, 'nos': rate},
    };
  }

  @override
  Future<List<SalesInvoiceStockIssue>> inspectStockAvailability({
    required String warehouse,
    required List<SalesInvoiceLineInput> lines,
  }) async {
    return const <SalesInvoiceStockIssue>[];
  }

  @override
  Future<SalesInvoiceEntity> getSalesInvoiceDetail(String id) async {
    return invoiceDetail;
  }
}

class _LowStockSalesInvoicesController extends _TestSalesInvoicesController {
  _LowStockSalesInvoicesController({
    required super.customerOptions,
    required super.warehouseOptions,
    required super.priceListOptions,
    required super.modeOfPaymentOptions,
    required super.itemMeta,
    required super.batchOptions,
    required super.rate,
    required super.invoiceDetail,
    required this.stockIssues,
  });

  final List<SalesInvoiceStockIssue> stockIssues;

  @override
  Future<List<SalesInvoiceStockIssue>> inspectStockAvailability({
    required String warehouse,
    required List<SalesInvoiceLineInput> lines,
  }) async {
    return stockIssues;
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

class _DelayedTestCustomersController extends _TestCustomersController {
  _DelayedTestCustomersController({
    required super.customersById,
    required this.delay,
  });

  final Duration delay;

  @override
  Future<CustomerEntity> getCustomerDetail(String id) async {
    await Future<void>.delayed(delay);
    return super.getCustomerDetail(id);
  }
}

class _TestPosCheckoutFlowController extends PosCheckoutFlowController {
  _TestPosCheckoutFlowController({
    required super.salesInvoicesController,
    required super.posProfilesController,
    required super.posCartController,
    required super.checkoutDraftController,
    required super.username,
  });

  int confirmCalls = 0;
  String? lastPaymentMode;
  List<PosCartEntry> lastEntries = const <PosCartEntry>[];

  @override
  Future<PosCheckoutFlowResult> confirmPayment({
    required List<PosCartEntry> cartEntries,
    required PosCheckoutDraft checkoutDraft,
    required String paymentMode,
  }) async {
    confirmCalls += 1;
    lastPaymentMode = paymentMode;
    lastEntries = List<PosCartEntry>.unmodifiable(cartEntries);
    return const PosCheckoutFlowResult.success('ACC-SINV-2026-0900');
  }
}

class _TestPrintActionCoordinator extends PrintActionCoordinator {
  _TestPrintActionCoordinator({required SalesInvoicesController salesController})
    : super(
        printService: _ThrowingPrintService(),
        thermalReceiptService: _ThrowingThermalReceiptService(),
        usbReceiptService: _ThrowingUsbReceiptService(),
        wifiReceiptService: _ThrowingWifiReceiptService(),
        salesInvoicesController: salesController,
      );

  int showByIdCalls = 0;
  String? lastInvoiceId;

  @override
  Future<void> showPrintActionsForId(
    BuildContext context, {
    required String salesInvoiceId,
  }) async {
    showByIdCalls += 1;
    lastInvoiceId = salesInvoiceId;
  }
}

class _ThrowingPrintService extends Mock implements SalesInvoicePdfService {}

class _ThrowingThermalReceiptService extends Mock
    implements ThermalReceiptService {}

class _ThrowingUsbReceiptService extends Mock implements UsbReceiptService {}

class _ThrowingWifiReceiptService extends Mock implements WifiReceiptService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final String smokeUsername = testPosUserKey;
  late LocalDatabase database;
  late _MemorySecureStorageService storageService;
  late _TestPosCatalogController posCatalogController;
  late _TestPosProfilesController posProfilesController;
  late _TestSalesInvoicesController salesInvoicesController;
  late _TestCustomersController customersController;
  late _TestPrintActionCoordinator printCoordinator;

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
    return PosProfileEntity(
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

  SalesInvoiceEntity buildPrintedInvoice() {
    return SalesInvoiceEntity(
      id: 'ACC-SINV-2026-0900',
      docstatus: 1,
      customer: 'Walk In',
      postingDate: DateTime(2026, 3, 30),
      currency: 'MMK',
      priceList: 'Standard Selling',
      sourceWarehouse: 'Stores - BT',
      updateStock: true,
      isPos: true,
      paymentMode: 'Cash',
      paymentAmount: 3500,
      grandTotal: 3500,
      status: 'Paid',
      isReturn: false,
      items: const <SalesInvoiceLineEntity>[
        SalesInvoiceLineEntity(itemCode: 'ITEM-001', qty: 1, rate: 3500),
      ],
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
        date: '2026-03-30',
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
      rate: 3500,
      invoiceDetail: buildPrintedInvoice(),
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
    printCoordinator = _TestPrintActionCoordinator(
      salesController: salesInvoicesController,
    );
  });

  tearDown(() async {
    await database.close();
  });

  testWidgets('login flows through POS checkout success dialog and print handoff', (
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
          printActionCoordinatorProvider.overrideWith(
            (Ref ref) => printCoordinator,
          ),
          posCheckoutFlowControllerProvider.overrideWith((Ref ref) {
            return _TestPosCheckoutFlowController(
              salesInvoicesController: ref.read(
                salesInvoicesControllerProvider.notifier,
              ),
              posProfilesController: ref.read(
                posProfilesControllerProvider.notifier,
              ),
              posCartController: ref.read(posCartControllerProvider.notifier),
              checkoutDraftController: ref.read(
                posCheckoutDraftProvider.notifier,
              ),
              username:
                  ref.read(authControllerProvider).session?.username.trim() ?? '',
            );
          }),
        ],
        child: const FrappeMobileApp(),
      ),
    );

    await _pumpUntilVisible(tester, find.text('Login to BCN'));

    await tester.enterText(_findTextFormFieldByHint('Username, email or phone'), smokeUsername);
    await tester.enterText(_findTextFormFieldByHint('Enter your password'), 'password123');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.pump();

    await _pumpUntilVisible(tester, find.text('Sales'));

    GoRouter.of(tester.element(find.text('Sales').first)).push('/pos/cart');
    await tester.pumpAndSettle();
    await _pumpUntilVisible(tester, find.text('Cart'));

    _invokeButton(tester, _findButtonByLabel('Check Out'));
    await tester.pump(const Duration(milliseconds: 500));
    await _pumpUntilVisible(tester, find.text('Proceed to Payment'));

    _invokeButton(tester, _findButtonByLabel('Confirm Payment'));
    await tester.pump(const Duration(milliseconds: 500));

    await _pumpUntilVisible(tester, find.text('Do you want to print it now?'));
    _invokeButton(tester, _findButtonByLabel('Yes'));
    await tester.pump(const Duration(milliseconds: 500));

    expect(printCoordinator.showByIdCalls, 1);
    expect(printCoordinator.lastInvoiceId, 'ACC-SINV-2026-0900');
    await _pumpUntilVisible(tester, find.text('Sales'));
  });

  testWidgets('POS shows live refresh banner and applies refreshed catalog items', (
    WidgetTester tester,
  ) async {
    final _ControllableFrappeRealtimeService realtimeService =
        _ControllableFrappeRealtimeService();
    final _RefreshingPosCatalogController refreshingController =
        _RefreshingPosCatalogController(
          initialItems: <ItemEntity>[
            buildTestItem(
              id: 'ITEM-001',
              itemCode: 'ITEM-001',
              itemName: 'Paracap 10x10x50',
              itemGroup: 'Medicine',
              stockUom: 'Card',
              standardRate: 3500,
            ),
          ],
          refreshedItems: <ItemEntity>[
            buildTestItem(
              id: 'ITEM-001',
              itemCode: 'ITEM-001',
              itemName: 'Paracap Updated 10x10x50',
              itemGroup: 'Medicine',
              stockUom: 'Card',
              standardRate: 3500,
            ),
          ],
        );

    await _pumpAuthedPosApp(
      tester,
      database: database,
      storageService: storageService,
      session: buildLoginSession(),
      posCatalogController: refreshingController,
      posProfilesController: posProfilesController,
      salesInvoicesController: salesInvoicesController,
      customersController: customersController,
      realtimeService: realtimeService,
    );

    await _pumpUntilVisible(tester, find.text('Paracap 10x10x50'));

    realtimeService.emitDoctypeUpdate('Item');
    await tester.pump(const Duration(milliseconds: 850));

    await _pumpUntilVisible(
      tester,
      find.text('POS items updated. Tap to refresh.'),
    );

    _invokeButton(tester, _findButtonByLabel('Refresh'));
    await tester.pumpAndSettle();

    expect(find.text('Paracap Updated 10x10x50'), findsOneWidget);

    realtimeService.dispose();
  });

  testWidgets('POS keeps cached catalog visible before remote refresh replaces it', (
    WidgetTester tester,
  ) async {
    final _CachedFirstPosCatalogController cachedController =
        _CachedFirstPosCatalogController(
          cachedItems: <ItemEntity>[
            buildTestItem(
              id: 'ITEM-CACHED',
              itemCode: 'ITEM-CACHED',
              itemName: 'Cached Paracap',
              itemGroup: 'Medicine',
              stockUom: 'Card',
              standardRate: 3500,
            ),
          ],
          remoteItems: <ItemEntity>[
            buildTestItem(
              id: 'ITEM-REMOTE',
              itemCode: 'ITEM-REMOTE',
              itemName: 'Remote Paracap',
              itemGroup: 'Medicine',
              stockUom: 'Card',
              standardRate: 3650,
            ),
          ],
          remoteDelay: const Duration(seconds: 2),
        );

    await _pumpAuthedPosApp(
      tester,
      database: database,
      storageService: storageService,
      session: buildLoginSession(),
      posCatalogController: cachedController,
      posProfilesController: posProfilesController,
      salesInvoicesController: salesInvoicesController,
      customersController: customersController,
    );

    await _pumpUntilVisible(tester, find.text('Cached Paracap'));
    expect(find.text('Remote Paracap'), findsNothing);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('Remote Paracap'), findsOneWidget);
  });

  testWidgets('POS item list shows loading state while refreshing visible items', (
    WidgetTester tester,
  ) async {
    final _LoadingStatePosCatalogController loadingController =
        _LoadingStatePosCatalogController(
          cachedItems: <ItemEntity>[
            buildTestItem(
              id: 'ITEM-CACHED',
              itemCode: 'ITEM-CACHED',
              itemName: 'Cached Wireless Mouse',
              itemGroup: 'Products',
              stockUom: 'Nos',
              standardRate: 3500,
            ),
          ],
          remoteItems: <ItemEntity>[
            buildTestItem(
              id: 'ITEM-REMOTE',
              itemCode: 'ITEM-REMOTE',
              itemName: 'Updated Wireless Mouse',
              itemGroup: 'Products',
              stockUom: 'Nos',
              standardRate: 3600,
            ),
          ],
          remoteDelay: const Duration(milliseconds: 900),
        );

    await _pumpAuthedPosApp(
      tester,
      database: database,
      storageService: storageService,
      session: buildLoginSession(),
      posCatalogController: loadingController,
      posProfilesController: posProfilesController,
      salesInvoicesController: salesInvoicesController,
      customersController: customersController,
    );

    await _pumpUntilVisible(tester, find.text('Cached Wireless Mouse'));
    expect(find.text('Updating POS items...'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();

    expect(find.text('Updated Wireless Mouse'), findsOneWidget);
    expect(find.text('Updating POS items...'), findsNothing);
  });

  testWidgets('POS search matches item descriptions', (
    WidgetTester tester,
  ) async {
    final _TestPosCatalogController searchController = _TestPosCatalogController(
      items: <ItemEntity>[
        buildTestItem(
          id: 'ITEM-SEARCH-001',
          itemCode: 'ITEM-SEARCH-001',
          itemName: 'Paracap 10x10x50',
          itemGroup: 'Medicine',
          stockUom: 'Card',
          standardRate: 3500,
        ).copyWith(description: 'Paracard remedy pack'),
      ],
    );

    await _pumpAuthedPosApp(
      tester,
      database: database,
      storageService: storageService,
      session: buildLoginSession(),
      posCatalogController: searchController,
      posProfilesController: posProfilesController,
      salesInvoicesController: salesInvoicesController,
      customersController: customersController,
    );

    await _pumpUntilVisible(tester, find.text('Paracap 10x10x50'));

    await tester.enterText(find.byType(TextField).first, 'paracard');
    await tester.pumpAndSettle();

    expect(find.text('Paracap 10x10x50'), findsOneWidget);
    expect(find.textContaining('No POS items matched'), findsNothing);
  });

  testWidgets('POS search matches normalized barcodes in the item list', (
    WidgetTester tester,
  ) async {
    final _TestPosCatalogController barcodeSearchController =
        _TestPosCatalogController(
          items: <ItemEntity>[
            buildTestItem(
              id: 'ITEM-BARCODE-001',
              itemCode: 'IT - 677',
              itemName: 'Wireless mouse',
              itemGroup: 'Products',
              stockUom: 'Nos',
              standardRate: 3500,
            ).copyWith(barcode: '4897 0226 20240'),
          ],
        );

    await _pumpAuthedPosApp(
      tester,
      database: database,
      storageService: storageService,
      session: buildLoginSession(),
      posCatalogController: barcodeSearchController,
      posProfilesController: posProfilesController,
      salesInvoicesController: salesInvoicesController,
      customersController: customersController,
    );

    await _pumpUntilVisible(tester, find.text('Wireless mouse'));

    await tester.enterText(find.byType(TextField).first, '4897022620240');
    await tester.pumpAndSettle();

    expect(find.text('Wireless mouse'), findsOneWidget);
    expect(find.textContaining('No POS items matched'), findsNothing);
  });

  testWidgets('POS cart shows stock warnings with exact item names and blocks checkout', (
    WidgetTester tester,
  ) async {
    final _LowStockSalesInvoicesController lowStockController =
        _LowStockSalesInvoicesController(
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
          rate: 3500,
          invoiceDetail: buildPrintedInvoice(),
          stockIssues: const <SalesInvoiceStockIssue>[
            SalesInvoiceStockIssue(
              itemCode: 'ITEM-001',
              label: 'Paracap 10x10x50',
              requiredQty: 1,
              availableQty: 0,
            ),
          ],
        );

    await _pumpAuthedPosApp(
      tester,
      database: database,
      storageService: storageService,
      session: buildLoginSession(),
      posCatalogController: posCatalogController,
      posProfilesController: posProfilesController,
      salesInvoicesController: lowStockController,
      customersController: customersController,
    );

    GoRouter.of(tester.element(find.text('Sales').first)).push('/pos/cart');
    await tester.pumpAndSettle();

    await _pumpUntilVisible(tester, find.text('Cart'));
    await _pumpUntilVisible(
      tester,
      find.textContaining('Low stock. Required'),
    );

    _invokeButton(tester, _findButtonByLabel('Check Out'));
    await tester.pumpAndSettle();

    expect(find.text('Process To Payment'), findsNothing);
    await _pumpUntilVisible(
      tester,
      find.textContaining('Low stock: Paracap 10x10x50'),
    );
    expect(
      find.textContaining('Low stock: Paracap 10x10x50'),
      findsWidgets,
    );
  });

  testWidgets('POS revisit keeps warm catalog without another initial load', (
    WidgetTester tester,
  ) async {
    final _CountingPosCatalogController countingController =
        _CountingPosCatalogController(
          items: <ItemEntity>[
            buildTestItem(
              id: 'ITEM-001',
              itemCode: 'ITEM-001',
              itemName: 'Paracap 10x10x50',
              itemGroup: 'Medicine',
              stockUom: 'Card',
              standardRate: 3500,
            ),
          ],
        );

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          secureStorageServiceProvider.overrideWithValue(storageService),
          localDatabaseProvider.overrideWithValue(database),
          authControllerProvider.overrideWith(
            (Ref ref) => _ReadyAuthController(
              ref: ref,
              session: buildLoginSession(),
              storageService: storageService,
            ),
          ),
          frappeRealtimeServiceProvider.overrideWith(
            (Ref ref) => _FakeFrappeRealtimeService(),
          ),
          posCatalogControllerProvider.overrideWith((Ref ref) => countingController),
          posProfilesControllerProvider.overrideWith((Ref ref) => posProfilesController),
          customersControllerProvider.overrideWith((Ref ref) => customersController),
          salesInvoicesControllerProvider.overrideWith(
            (Ref ref) => salesInvoicesController,
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const _PosRevisitHarness(),
        ),
      ),
    );

    await _pumpUntilVisible(tester, find.text('Paracap 10x10x50'));
    expect(countingController.loadInitialCalls, 1);

    await tester.tap(find.text('Away'));
    await tester.pumpAndSettle();
    await _pumpUntilVisible(tester, find.text('Away screen'));

    await tester.tap(find.text('Back to POS'));
    await tester.pump();
    expect(find.text('Paracap 10x10x50'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(countingController.loadInitialCalls, 1);
  });

  testWidgets('POS tab re-tap reopens user information sheet', (
    WidgetTester tester,
  ) async {
    await _pumpAuthedPosApp(
      tester,
      database: database,
      storageService: storageService,
      session: buildLoginSession(),
      posCatalogController: posCatalogController,
      posProfilesController: posProfilesController,
      salesInvoicesController: salesInvoicesController,
      customersController: customersController,
    );

    final Finder posTabLabel = find.descendant(
      of: find.byType(BottomNavigationBar),
      matching: find.text('Sales'),
    );
    expect(posTabLabel, findsOneWidget);

    await tester.tap(posTabLabel);
    await tester.pumpAndSettle();

    await _pumpUntilVisible(tester, find.text('User Information'));
    expect(find.text('Save Information'), findsOneWidget);
  });

  testWidgets('POS opens user information sheet first when checkout info is incomplete', (
    WidgetTester tester,
  ) async {
    final PosLocalDataSource dataSource = PosLocalDataSource(database: database);
    await dataSource.saveCheckoutInfo(
      userKey: smokeUsername,
      draft: buildCheckoutDraft(
        customer: '',
        warehouse: '',
        date: '2026-03-30',
      ),
    );

    await _pumpAuthedPosApp(
      tester,
      database: database,
      storageService: storageService,
      session: buildLoginSession(),
      posCatalogController: posCatalogController,
      posProfilesController: posProfilesController,
      salesInvoicesController: salesInvoicesController,
      customersController: customersController,
    );

    await _pumpUntilVisible(tester, find.text('User Information'));
    await _pumpUntilVisible(tester, find.text('Walk In'));
    expect(find.text('Save Information'), findsOneWidget);
    await _pumpUntilVisible(tester, find.text('Stores - BT'));
    await _pumpUntilVisible(tester, find.text('Retail Selling'));
    expect(find.text('walkin@example.com'), findsOneWidget);
    expect(find.text('09123456789'), findsOneWidget);
    expect(find.text('Search price list'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Phone Number'), findsOneWidget);
  });

  testWidgets('POS user information auto-fills price list, email and phone from customer', (
    WidgetTester tester,
  ) async {
    final _DelayedTestCustomersController delayedCustomersController =
        _DelayedTestCustomersController(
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
          delay: const Duration(milliseconds: 350),
        );

    final PosLocalDataSource dataSource = PosLocalDataSource(database: database);
    await dataSource.saveCheckoutInfo(
      userKey: smokeUsername,
      draft: buildCheckoutDraft(
        customer: 'Walk In',
        warehouse: '',
        date: '2026-03-30',
      ),
    );

    await _pumpAuthedPosApp(
      tester,
      database: database,
      storageService: storageService,
      session: buildLoginSession(),
      posCatalogController: posCatalogController,
      posProfilesController: posProfilesController,
      salesInvoicesController: salesInvoicesController,
      customersController: delayedCustomersController,
    );

    await _pumpUntilVisible(tester, find.text('User Information'));

    await _pumpUntilVisible(tester, find.text('Updating customer details...'));
    await _pumpUntilVisible(tester, find.text('Retail Selling'));
    expect(find.text('walkin@example.com'), findsOneWidget);
    expect(find.text('09123456789'), findsOneWidget);
  });

  testWidgets('POS user information falls back to POS profile price list when customer has none', (
    WidgetTester tester,
  ) async {
    final _DelayedTestCustomersController delayedCustomersController =
        _DelayedTestCustomersController(
          customersById: <String, CustomerEntity>{
            'Walk In': const CustomerEntity(
              id: 'Walk In',
              customerName: 'Walk In',
              customerType: 'Company',
              customerGroup: 'Retail',
              territory: 'Yangon',
              defaultPriceList: '',
              email: 'walkin@example.com',
              phoneNumber: '09123456789',
            ),
          },
          delay: const Duration(milliseconds: 350),
        );

    final PosLocalDataSource dataSource = PosLocalDataSource(database: database);
    await dataSource.saveCheckoutInfo(
      userKey: smokeUsername,
      draft: buildCheckoutDraft(
        customer: 'Walk In',
        warehouse: '',
        priceList: '',
        date: '2026-03-30',
      ),
    );

    await _pumpAuthedPosApp(
      tester,
      database: database,
      storageService: storageService,
      session: buildLoginSession(),
      posCatalogController: posCatalogController,
      posProfilesController: posProfilesController,
      salesInvoicesController: salesInvoicesController,
      customersController: delayedCustomersController,
    );

    await _pumpUntilVisible(tester, find.text('User Information'));
    await _pumpUntilVisible(tester, find.text('Updating customer details...'));
    await _pumpUntilVisible(tester, find.text('Standard Selling'));
    expect(find.text('walkin@example.com'), findsOneWidget);
    expect(find.text('09123456789'), findsOneWidget);
  });

  testWidgets('POS payment sheet shows customer email and phone when present', (
    WidgetTester tester,
  ) async {
    final PosLocalDataSource dataSource = PosLocalDataSource(database: database);
    await dataSource.saveCheckoutInfo(
      userKey: smokeUsername,
      draft: buildCheckoutDraft(
        customer: 'Walk In',
        warehouse: 'Stores - BT',
        date: '2026-03-30',
        email: 'walkin@example.com',
        phoneNumber: '09123456789',
      ),
    );

    await _pumpAuthedPosApp(
      tester,
      database: database,
      storageService: storageService,
      session: buildLoginSession(),
      posCatalogController: posCatalogController,
      posProfilesController: posProfilesController,
      salesInvoicesController: salesInvoicesController,
      customersController: customersController,
    );

    GoRouter.of(tester.element(find.text('Sales').first)).push('/pos/cart');
    await tester.pump(const Duration(milliseconds: 500));
    await _pumpUntilVisible(tester, find.text('Cart'));

    _invokeButton(tester, _findButtonByLabel('Check Out'));
    await tester.pump(const Duration(milliseconds: 500));
    await _pumpUntilVisible(tester, find.text('Proceed to Payment'));

    expect(find.text('walkin@example.com'), findsOneWidget);
    expect(find.text('09123456789'), findsOneWidget);
  });

  testWidgets('POS payment sheet hides customer email and phone when absent', (
    WidgetTester tester,
  ) async {
    final PosLocalDataSource dataSource = PosLocalDataSource(database: database);
    await dataSource.saveCheckoutInfo(
      userKey: smokeUsername,
      draft: buildCheckoutDraft(
        customer: 'Walk In',
        warehouse: 'Stores - BT',
        date: '2026-03-30',
        email: '',
        phoneNumber: '',
      ),
    );

    await _pumpAuthedPosApp(
      tester,
      database: database,
      storageService: storageService,
      session: buildLoginSession(),
      posCatalogController: posCatalogController,
      posProfilesController: posProfilesController,
      salesInvoicesController: salesInvoicesController,
      customersController: customersController,
    );

    GoRouter.of(tester.element(find.text('Sales').first)).push('/pos/cart');
    await tester.pump(const Duration(milliseconds: 500));
    await _pumpUntilVisible(tester, find.text('Cart'));

    _invokeButton(tester, _findButtonByLabel('Check Out'));
    await tester.pump(const Duration(milliseconds: 500));
    await _pumpUntilVisible(tester, find.text('Proceed to Payment'));

    expect(find.text('walkin@example.com'), findsNothing);
    expect(find.text('09123456789'), findsNothing);
    expect(find.text('Email'), findsNothing);
    expect(find.text('Phone Number'), findsNothing);
  });
}

ItemsState _seedItemsState(List<ItemEntity> items) {
  return ItemsState(
    status: items.isEmpty ? ItemsStatus.empty : ItemsStatus.success,
    items: items,
    query: const ItemQuery(disabled: false),
    hasMore: false,
    itemGroups: items
        .map((ItemEntity item) => item.itemGroup.trim())
        .where((String value) => value.isNotEmpty)
        .toSet()
        .toList(growable: false),
    viewMode: ItemListViewMode.list,
  );
}

Future<void> _pumpAuthedPosApp(
  WidgetTester tester, {
  required LocalDatabase database,
  required _MemorySecureStorageService storageService,
  required SessionEntity session,
  required PosCatalogController posCatalogController,
  required PosProfilesController posProfilesController,
  required SalesInvoicesController salesInvoicesController,
  CustomersController? customersController,
  FrappeRealtimeService? realtimeService,
  Override? checkoutFlowOverride,
}) async {
  final List<Override> overrides = <Override>[
    secureStorageServiceProvider.overrideWithValue(storageService),
    localDatabaseProvider.overrideWithValue(database),
    authControllerProvider.overrideWith(
      (Ref ref) => _ReadyAuthController(
        ref: ref,
        session: session,
        storageService: storageService,
      ),
    ),
    frappeRealtimeServiceProvider.overrideWith(
      (Ref ref) => realtimeService ?? _FakeFrappeRealtimeService(),
    ),
    posCatalogControllerProvider.overrideWith((Ref ref) => posCatalogController),
    posProfilesControllerProvider.overrideWith((Ref ref) => posProfilesController),
    if (customersController != null)
      customersControllerProvider.overrideWith((Ref ref) => customersController),
    salesInvoicesControllerProvider.overrideWith(
      (Ref ref) => salesInvoicesController,
    ),
  ];
  if (checkoutFlowOverride != null) {
    overrides.add(checkoutFlowOverride);
  }

  await tester.pumpWidget(
    ProviderScope(overrides: overrides, child: const FrappeMobileApp()),
  );
  await tester.pump();
  await _pumpUntilVisible(tester, find.text('Sales'));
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
  fail('Timed out waiting for ${finder.describeMatch(Plurality.many)}.');
}

class _PosRevisitHarness extends StatefulWidget {
  const _PosRevisitHarness();

  @override
  State<_PosRevisitHarness> createState() => _PosRevisitHarnessState();
}

class _PosRevisitHarnessState extends State<_PosRevisitHarness> {
  bool _showPos = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const Drawer(),
      appBar: AppBar(
        actions: <Widget>[
          TextButton(
            onPressed: () => setState(() => _showPos = !_showPos),
            child: Text(_showPos ? 'Away' : 'Back to POS'),
          ),
        ],
      ),
      body: _showPos ? const PosPage() : const Center(child: Text('Away screen')),
    );
  }
}
