import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:frappe_mobile_item_app/core/constants/api_constants.dart';
import 'package:frappe_mobile_item_app/core/error/failure.dart';
import 'package:frappe_mobile_item_app/core/network/frappe_api_client.dart';
import 'package:frappe_mobile_item_app/core/utils/either.dart';
import 'package:frappe_mobile_item_app/core/utils/paginated.dart';
import 'package:frappe_mobile_item_app/features/items/domain/entities/item_entity.dart';
import 'package:frappe_mobile_item_app/features/items/domain/usecases/get_item_detail_usecase.dart';
import 'package:frappe_mobile_item_app/features/items/domain/usecases/get_item_groups_usecase.dart';
import 'package:frappe_mobile_item_app/features/items/domain/usecases/get_items_usecase.dart';
import 'package:frappe_mobile_item_app/features/items/domain/value_objects/item_query.dart';
import 'package:frappe_mobile_item_app/features/pop/domain/entities/pop_models.dart';
import 'package:frappe_mobile_item_app/features/pop/presentation/controllers/pop_catalog_controller.dart';

class _MockFrappeApiClient extends Mock implements FrappeApiClient {}
class _MockGetItemsUseCase extends Mock implements GetItemsUseCase {}
class _MockGetItemDetailUseCase extends Mock implements GetItemDetailUseCase {}
class _MockGetItemGroupsUseCase extends Mock implements GetItemGroupsUseCase {}

void main() {
  late _MockFrappeApiClient apiClient;
  late _MockGetItemsUseCase getItemsUseCase;
  late _MockGetItemDetailUseCase getItemDetailUseCase;
  late _MockGetItemGroupsUseCase getItemGroupsUseCase;

  setUpAll(() {
    registerFallbackValue(const ItemQuery());
  });

  setUp(() {
    apiClient = _MockFrappeApiClient();
    getItemsUseCase = _MockGetItemsUseCase();
    getItemDetailUseCase = _MockGetItemDetailUseCase();
    getItemGroupsUseCase = _MockGetItemGroupsUseCase();
    when(() => getItemGroupsUseCase.execute()).thenAnswer(
      (_) async => Right<Failure, List<String>>(
        const <String>['Products', 'Consumable', 'Foods and Snacks'],
      ),
    );
  });

  test('loadInitial uses item list API flow and maps image metadata', () async {
    when(() => getItemsUseCase.execute(any())).thenAnswer(
      (_) async => Right<Failure, Paginated<ItemEntity>>(
        Paginated<ItemEntity>(
          items: <ItemEntity>[
            _buildItem(
              id: 'ITEM-001',
              itemCode: 'IT-677',
              itemName: 'Wireless mouse',
              itemGroup: 'Products',
              image: '/files/wireless-mouse.png',
            ),
          ],
          hasMore: true,
          nextOffset: 1,
        ),
      ),
    );

    final PopCatalogController controller = PopCatalogController(
      apiClient: apiClient,
      getItemsUseCase: getItemsUseCase,
      getItemDetailUseCase: getItemDetailUseCase,
      getItemGroupsUseCase: getItemGroupsUseCase,
    );

    await controller.loadInitial();

    expect(controller.state.status, PopCatalogStatus.success);
    expect(controller.state.items, hasLength(1));
    expect(controller.state.items.first.id, 'ITEM-001');
    expect(controller.state.items.first.image, '/files/wireless-mouse.png');
    expect(controller.state.items.first.itemGroup, 'Products');
    expect(
      controller.state.itemGroups,
      containsAll(<String>['Products', 'Consumable']),
    );
    final ItemQuery query =
        verify(() => getItemsUseCase.execute(captureAny())).captured.single
            as ItemQuery;
    expect(query.disabled, isFalse);
    expect(query.offset, 0);
    expect(query.limit, 20);
    expect(query.search, isNull);
  });

  test('loadInitial prefers valuation rate over standard rate for suggested price', () async {
    when(() => getItemsUseCase.execute(any())).thenAnswer(
      (_) async => Right<Failure, Paginated<ItemEntity>>(
        Paginated<ItemEntity>(
          items: <ItemEntity>[
            _buildItem(
              id: 'ITEM-001',
              itemCode: 'IT-677',
              itemName: 'Wireless mouse',
              valuationRate: 3200,
              standardRate: 4500,
            ),
          ],
          hasMore: false,
          nextOffset: 1,
        ),
      ),
    );

    final PopCatalogController controller = PopCatalogController(
      apiClient: apiClient,
      getItemsUseCase: getItemsUseCase,
      getItemDetailUseCase: getItemDetailUseCase,
      getItemGroupsUseCase: getItemGroupsUseCase,
    );

    await controller.loadInitial();

    expect(controller.state.items, hasLength(1));
    expect(controller.state.items.first.suggestedRate, 3200);
  });

  test('loadNextPage appends next item page from item list API', () async {
    when(() => getItemsUseCase.execute(any())).thenAnswer(
      (_) async => Right<Failure, Paginated<ItemEntity>>(
        Paginated<ItemEntity>(
          items: <ItemEntity>[
            _buildItem(id: 'ITEM-001', itemCode: 'IT-001', itemName: 'One'),
          ],
          hasMore: true,
          nextOffset: 1,
        ),
      ),
    );

    final PopCatalogController controller = PopCatalogController(
      apiClient: apiClient,
      getItemsUseCase: getItemsUseCase,
      getItemDetailUseCase: getItemDetailUseCase,
      getItemGroupsUseCase: getItemGroupsUseCase,
    );
    await controller.loadInitial();

    when(() => getItemsUseCase.execute(any())).thenAnswer(
      (_) async => Right<Failure, Paginated<ItemEntity>>(
        Paginated<ItemEntity>(
          items: <ItemEntity>[
            _buildItem(id: 'ITEM-002', itemCode: 'IT-002', itemName: 'Two'),
          ],
          hasMore: false,
          nextOffset: 2,
        ),
      ),
    );

    await controller.loadNextPage();

    expect(controller.state.items.map((item) => item.id), <String>[
      'ITEM-001',
      'ITEM-002',
    ]);
    expect(controller.state.hasMore, isFalse);
    expect(controller.state.nextOffset, 2);
  });

  test('onItemGroupChanged reloads POP items with the selected group filter', () async {
    when(() => getItemsUseCase.execute(any())).thenAnswer(
      (_) async => Right<Failure, Paginated<ItemEntity>>(
        Paginated<ItemEntity>(
          items: <ItemEntity>[
            _buildItem(
              id: 'ITEM-010',
              itemCode: 'IT-010',
              itemName: 'Filtered item',
              itemGroup: 'Consumable',
            ),
          ],
          hasMore: false,
          nextOffset: 1,
        ),
      ),
    );

    final PopCatalogController controller = PopCatalogController(
      apiClient: apiClient,
      getItemsUseCase: getItemsUseCase,
      getItemDetailUseCase: getItemDetailUseCase,
      getItemGroupsUseCase: getItemGroupsUseCase,
    );

    controller.onItemGroupChanged('Consumable');
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(controller.state.itemGroup, 'Consumable');
    expect(controller.state.items, hasLength(1));
    final ItemQuery query =
        verify(() => getItemsUseCase.execute(captureAny())).captured.single
            as ItemQuery;
    expect(query.itemGroup, 'Consumable');
  });

  test(
    'findByBarcodeOrCode resolves exact POP barcode through website-style search_link map rows',
    () async {
      when(
        () => apiClient.get(
          '/api/method/frappe.desk.search.search_link',
          queryParameters: any(named: 'queryParameters'),
          sessionOverride: any(named: 'sessionOverride'),
          requireAuth: any(named: 'requireAuth'),
          baseUrlOverride: any(named: 'baseUrlOverride'),
          connectTimeout: any(named: 'connectTimeout'),
          receiveTimeout: any(named: 'receiveTimeout'),
        ),
      ).thenAnswer(
        (_) async => <String, dynamic>{
          'message': <Map<String, dynamic>>[
            <String, dynamic>{
              'value': 'IT - 677',
              'item_code': 'IT - 677',
            },
          ],
        },
      );
      when(
        () => apiClient.get(
          ApiConstants.itemPath,
          queryParameters: any(named: 'queryParameters'),
          sessionOverride: any(named: 'sessionOverride'),
          requireAuth: any(named: 'requireAuth'),
          baseUrlOverride: any(named: 'baseUrlOverride'),
          connectTimeout: any(named: 'connectTimeout'),
          receiveTimeout: any(named: 'receiveTimeout'),
        ),
      ).thenAnswer(
        (_) async => <String, dynamic>{
          'data': <Map<String, dynamic>>[
            <String, dynamic>{
              'name': 'ITEM-001',
              'item_code': 'IT - 677',
              'barcode': '4897022620240',
            },
          ],
        },
      );
      when(() => getItemDetailUseCase.execute('ITEM-001')).thenAnswer(
        (_) async => Right<Failure, ItemEntity>(
          _buildItem(
            id: 'ITEM-001',
            itemCode: 'IT - 677',
            itemName: 'Wireless mouse',
            barcode: '4897022620240',
          ),
        ),
      );

      final PopCatalogController controller = PopCatalogController(
        apiClient: apiClient,
        getItemsUseCase: getItemsUseCase,
        getItemDetailUseCase: getItemDetailUseCase,
        getItemGroupsUseCase: getItemGroupsUseCase,
      );

      final result = await controller.findByBarcodeOrCode('4897022620240');

      expect(result, isNotNull);
      expect(result!.id, 'ITEM-001');
      verifyNever(() => getItemsUseCase.execute(any()));
    },
  );

  test(
    'findByBarcodeOrCode accepts website-style list rows with html-marked secondary identifiers',
    () async {
      when(
        () => apiClient.get(
          '/api/method/frappe.desk.search.search_link',
          queryParameters: any(named: 'queryParameters'),
          sessionOverride: any(named: 'sessionOverride'),
          requireAuth: any(named: 'requireAuth'),
          baseUrlOverride: any(named: 'baseUrlOverride'),
          connectTimeout: any(named: 'connectTimeout'),
          receiveTimeout: any(named: 'receiveTimeout'),
        ),
      ).thenAnswer(
        (_) async => <String, dynamic>{
          'message': <List<dynamic>>[
            <dynamic>[
              '<span class="ellipsis">Wireless mouse</span>',
              'Products',
              '<span class="ellipsis">IT - 677</span>',
            ],
          ],
        },
      );
      when(
        () => apiClient.get(
          ApiConstants.itemPath,
          queryParameters: any(named: 'queryParameters'),
          sessionOverride: any(named: 'sessionOverride'),
          requireAuth: any(named: 'requireAuth'),
          baseUrlOverride: any(named: 'baseUrlOverride'),
          connectTimeout: any(named: 'connectTimeout'),
          receiveTimeout: any(named: 'receiveTimeout'),
        ),
      ).thenAnswer((Invocation invocation) async {
        final Map<String, dynamic> query =
            invocation.namedArguments[#queryParameters] as Map<String, dynamic>;
        final String filters = query['filters'] as String? ?? '';
        if (filters.contains('"item_code"')) {
          return <String, dynamic>{
            'data': <Map<String, dynamic>>[
              <String, dynamic>{
                'name': 'ITEM-001',
                'item_code': 'IT - 677',
                'barcode': '4897022620240',
              },
            ],
          };
        }
        return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
      });
      when(() => getItemDetailUseCase.execute('ITEM-001')).thenAnswer(
        (_) async => Right<Failure, ItemEntity>(
          _buildItem(
            id: 'ITEM-001',
            itemCode: 'IT - 677',
            itemName: 'Wireless mouse',
            barcode: '4897022620240',
          ),
        ),
      );

      final PopCatalogController controller = PopCatalogController(
        apiClient: apiClient,
        getItemsUseCase: getItemsUseCase,
        getItemDetailUseCase: getItemDetailUseCase,
        getItemGroupsUseCase: getItemGroupsUseCase,
      );

      final result = await controller.findByBarcodeOrCode('4897022620240');

      expect(result, isNotNull);
      expect(result!.itemCode, 'IT - 677');
    },
  );

  test(
    'findByBarcodeOrCode trusts a single resolved item row like the item screen flow',
    () async {
      when(
        () => apiClient.get(
          '/api/method/frappe.desk.search.search_link',
          queryParameters: any(named: 'queryParameters'),
          sessionOverride: any(named: 'sessionOverride'),
          requireAuth: any(named: 'requireAuth'),
          baseUrlOverride: any(named: 'baseUrlOverride'),
          connectTimeout: any(named: 'connectTimeout'),
          receiveTimeout: any(named: 'receiveTimeout'),
        ),
      ).thenAnswer(
        (_) async => <String, dynamic>{
          'message': <Map<String, dynamic>>[
            <String, dynamic>{
              'value': 'IT - 677',
              'item_code': 'IT - 677',
            },
          ],
        },
      );
      when(
        () => apiClient.get(
          ApiConstants.itemPath,
          queryParameters: any(named: 'queryParameters'),
          sessionOverride: any(named: 'sessionOverride'),
          requireAuth: any(named: 'requireAuth'),
          baseUrlOverride: any(named: 'baseUrlOverride'),
          connectTimeout: any(named: 'connectTimeout'),
          receiveTimeout: any(named: 'receiveTimeout'),
        ),
      ).thenAnswer(
        (_) async => <String, dynamic>{
          'data': <Map<String, dynamic>>[
            <String, dynamic>{
              'name': 'ITEM-001',
              'item_code': 'IT - 677',
            },
          ],
        },
      );
      when(() => getItemDetailUseCase.execute('ITEM-001')).thenAnswer(
        (_) async => Right<Failure, ItemEntity>(
          _buildItem(
            id: 'ITEM-001',
            itemCode: 'IT - 677',
            itemName: 'Wireless mouse',
            barcode: '4897022620240',
          ),
        ),
      );

      final PopCatalogController controller = PopCatalogController(
        apiClient: apiClient,
        getItemsUseCase: getItemsUseCase,
        getItemDetailUseCase: getItemDetailUseCase,
        getItemGroupsUseCase: getItemGroupsUseCase,
      );

      final result = await controller.findByBarcodeOrCode('4897022620240');

      expect(result, isNotNull);
      expect(result!.id, 'ITEM-001');
    },
  );

  test(
    'loadInitial shows exact barcode match before generic POP item queries',
    () async {
      when(
        () => apiClient.get(
          '/api/method/frappe.desk.search.search_link',
          queryParameters: any(named: 'queryParameters'),
          sessionOverride: any(named: 'sessionOverride'),
          requireAuth: any(named: 'requireAuth'),
          baseUrlOverride: any(named: 'baseUrlOverride'),
          connectTimeout: any(named: 'connectTimeout'),
          receiveTimeout: any(named: 'receiveTimeout'),
        ),
      ).thenAnswer(
        (_) async => <String, dynamic>{
          'message': <Map<String, dynamic>>[
            <String, dynamic>{
              'value': 'IT - 677',
              'item_code': 'IT - 677',
            },
          ],
        },
      );
      when(
        () => apiClient.get(
          ApiConstants.itemPath,
          queryParameters: any(named: 'queryParameters'),
          sessionOverride: any(named: 'sessionOverride'),
          requireAuth: any(named: 'requireAuth'),
          baseUrlOverride: any(named: 'baseUrlOverride'),
          connectTimeout: any(named: 'connectTimeout'),
          receiveTimeout: any(named: 'receiveTimeout'),
        ),
      ).thenAnswer(
        (_) async => <String, dynamic>{
          'data': <Map<String, dynamic>>[
            <String, dynamic>{
              'name': 'ITEM-001',
              'item_code': 'IT - 677',
              'barcode': '4897022620240',
            },
          ],
        },
      );
      when(() => getItemDetailUseCase.execute('ITEM-001')).thenAnswer(
        (_) async => Right<Failure, ItemEntity>(
          _buildItem(
            id: 'ITEM-001',
            itemCode: 'IT - 677',
            itemName: 'Wireless mouse',
            barcode: '4897022620240',
          ),
        ),
      );

      final PopCatalogController controller = PopCatalogController(
        apiClient: apiClient,
        getItemsUseCase: getItemsUseCase,
        getItemDetailUseCase: getItemDetailUseCase,
        getItemGroupsUseCase: getItemGroupsUseCase,
      );

      controller.onSearchChanged('4897022620240');
      await Future<void>.delayed(const Duration(milliseconds: 450));

      expect(controller.state.status, PopCatalogStatus.success);
      expect(controller.state.items, hasLength(1));
      expect(controller.state.items.first.id, 'ITEM-001');
      verifyNever(() => getItemsUseCase.execute(any()));
    },
  );

  test(
    'clearSearch restores the normal POP list after an exact barcode search',
    () async {
      when(() => getItemsUseCase.execute(any())).thenAnswer(
        (_) async => Right<Failure, Paginated<ItemEntity>>(
          Paginated<ItemEntity>(
            items: <ItemEntity>[
              _buildItem(
                id: 'ITEM-LIST',
                itemCode: 'LIST-001',
                itemName: 'Browse Item',
              ),
            ],
            hasMore: true,
            nextOffset: 1,
          ),
        ),
      );
      when(
        () => apiClient.get(
          '/api/method/frappe.desk.search.search_link',
          queryParameters: any(named: 'queryParameters'),
          sessionOverride: any(named: 'sessionOverride'),
          requireAuth: any(named: 'requireAuth'),
          baseUrlOverride: any(named: 'baseUrlOverride'),
          connectTimeout: any(named: 'connectTimeout'),
          receiveTimeout: any(named: 'receiveTimeout'),
        ),
      ).thenAnswer(
        (_) async => <String, dynamic>{
          'message': <Map<String, dynamic>>[
            <String, dynamic>{
              'value': 'IT - 677',
              'item_code': 'IT - 677',
            },
          ],
        },
      );
      when(
        () => apiClient.get(
          ApiConstants.itemPath,
          queryParameters: any(named: 'queryParameters'),
          sessionOverride: any(named: 'sessionOverride'),
          requireAuth: any(named: 'requireAuth'),
          baseUrlOverride: any(named: 'baseUrlOverride'),
          connectTimeout: any(named: 'connectTimeout'),
          receiveTimeout: any(named: 'receiveTimeout'),
        ),
      ).thenAnswer(
        (_) async => <String, dynamic>{
          'data': <Map<String, dynamic>>[
            <String, dynamic>{
              'name': 'ITEM-EXACT',
              'item_code': 'IT - 677',
              'barcode': '4897022620240',
            },
          ],
        },
      );
      when(() => getItemDetailUseCase.execute('ITEM-EXACT')).thenAnswer(
        (_) async => Right<Failure, ItemEntity>(
          _buildItem(
            id: 'ITEM-EXACT',
            itemCode: 'IT - 677',
            itemName: 'Exact Barcode Item',
            barcode: '4897022620240',
          ),
        ),
      );

      final PopCatalogController controller = PopCatalogController(
        apiClient: apiClient,
        getItemsUseCase: getItemsUseCase,
        getItemDetailUseCase: getItemDetailUseCase,
        getItemGroupsUseCase: getItemGroupsUseCase,
      );

      await controller.loadInitial();
      expect(controller.state.items.single.id, 'ITEM-LIST');

      controller.onSearchChanged('4897022620240');
      await Future<void>.delayed(const Duration(milliseconds: 450));
      expect(controller.state.items.single.id, 'ITEM-EXACT');

      controller.clearSearch();

      expect(controller.state.query, isEmpty);
      expect(controller.state.items.single.id, 'ITEM-LIST');

      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(controller.state.items.single.id, 'ITEM-LIST');

      final List<ItemQuery> queries = verify(
        () => getItemsUseCase.execute(captureAny()),
      ).captured.cast<ItemQuery>();
      expect(queries, hasLength(2));
      expect(queries.first.search, isNull);
      expect(queries.last.search, isNull);
    },
  );

  test('findByBarcodeOrCode returns null when website lookup misses', () async {
    when(
      () => apiClient.get(
        '/api/method/frappe.desk.search.search_link',
        queryParameters: any(named: 'queryParameters'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    ).thenAnswer((_) async => <String, dynamic>{'message': <dynamic>[]});

    final PopCatalogController controller = PopCatalogController(
      apiClient: apiClient,
      getItemsUseCase: getItemsUseCase,
      getItemDetailUseCase: getItemDetailUseCase,
      getItemGroupsUseCase: getItemGroupsUseCase,
    );

    final result = await controller.findByBarcodeOrCode('8850029039473');

    expect(result, isNull);
    verifyNever(() => getItemDetailUseCase.execute(any()));
  });

  test('prepareItemForAdd enriches batch and expiry flags from item detail', () async {
    when(() => getItemDetailUseCase.execute('ITEM-001')).thenAnswer(
      (_) async => Right<Failure, ItemEntity>(
        _buildItem(
          id: 'ITEM-001',
          itemCode: 'IT-677',
          itemName: 'Wireless mouse',
          barcode: '4897022620240',
          hasBatchNo: true,
          createNewBatch: true,
          hasExpiryDate: true,
        ),
      ),
    );

    final PopCatalogController controller = PopCatalogController(
      apiClient: apiClient,
      getItemsUseCase: getItemsUseCase,
      getItemDetailUseCase: getItemDetailUseCase,
      getItemGroupsUseCase: getItemGroupsUseCase,
    );

    final item = await controller.prepareItemForAdd(
      const PopCatalogItem(
        id: 'ITEM-001',
        label: 'Wireless mouse',
        itemCode: 'IT-677',
        stockUom: 'Unit',
      ),
    );

    expect(item.hasBatchNo, isTrue);
    expect(item.createNewBatch, isTrue);
    expect(item.hasExpiryDate, isTrue);
  });

  test('prepareItemForAdd prefers valuation rate over standard rate', () async {
    when(() => getItemDetailUseCase.execute('ITEM-001')).thenAnswer(
      (_) async => Right<Failure, ItemEntity>(
        _buildItem(
          id: 'ITEM-001',
          itemCode: 'IT-677',
          itemName: 'Wireless mouse',
          valuationRate: 3200,
          standardRate: 4500,
        ),
      ),
    );

    final PopCatalogController controller = PopCatalogController(
      apiClient: apiClient,
      getItemsUseCase: getItemsUseCase,
      getItemDetailUseCase: getItemDetailUseCase,
      getItemGroupsUseCase: getItemGroupsUseCase,
    );

    final item = await controller.prepareItemForAdd(
      const PopCatalogItem(
        id: 'ITEM-001',
        label: 'Wireless mouse',
        itemCode: 'IT-677',
        stockUom: 'Unit',
      ),
    );

    expect(item.suggestedRate, 3200);
  });
}

ItemEntity _buildItem({
  required String id,
  required String itemCode,
  required String itemName,
  String itemGroup = 'Products',
  String stockUom = 'Unit',
  String? barcode,
  String? image,
  bool hasBatchNo = false,
  bool createNewBatch = false,
  bool hasSerialNo = false,
  bool hasExpiryDate = false,
  double valuationRate = 0,
  double standardRate = 0,
}) {
  return ItemEntity(
    id: id,
    itemCode: itemCode,
    itemName: itemName,
    itemGroup: itemGroup,
    stockUom: stockUom,
    barcode: barcode,
    image: image,
    description: '',
    stockQty: 0,
    openingStock: 0,
    disabled: false,
    hasVariants: false,
    maintainStock: true,
    hasBatchNo: hasBatchNo,
    createNewBatch: createNewBatch,
    hasSerialNo: hasSerialNo,
    hasExpiryDate: hasExpiryDate,
    valuationRate: valuationRate,
    standardRate: standardRate,
    modified: DateTime(2026, 4, 3),
  );
}
