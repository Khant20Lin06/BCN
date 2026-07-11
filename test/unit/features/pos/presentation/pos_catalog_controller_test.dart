import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:erpnext_mobile/core/constants/api_constants.dart';
import 'package:erpnext_mobile/core/error/failure.dart';
import 'package:erpnext_mobile/core/network/frappe_api_client.dart';
import 'package:erpnext_mobile/core/utils/either.dart';
import 'package:erpnext_mobile/core/utils/paginated.dart';
import 'package:erpnext_mobile/features/items/domain/entities/item_entity.dart';
import 'package:erpnext_mobile/features/items/domain/usecases/get_item_groups_usecase.dart';
import 'package:erpnext_mobile/features/items/domain/value_objects/item_query.dart';
import 'package:erpnext_mobile/features/items/presentation/state/items_state.dart';
import 'package:erpnext_mobile/features/pos/data/repositories/pos_catalog_repository_impl.dart';
import 'package:erpnext_mobile/features/pos/presentation/controllers/pos_catalog_controller.dart';
import 'package:erpnext_mobile/features/pos_profiles/presentation/controllers/pos_profiles_controller.dart';

import '../../../../test_helpers/pos_test_fixtures.dart';

class _MockFrappeApiClient extends Mock implements FrappeApiClient {}

class _MockPosCatalogRepository extends Mock
    implements PosCatalogRepositoryImpl {}

class _MockGetItemGroupsUseCase extends Mock implements GetItemGroupsUseCase {}

void main() {
  late _MockFrappeApiClient apiClient;
  late _MockPosCatalogRepository repository;
  late _MockGetItemGroupsUseCase getItemGroupsUseCase;
  late PosCatalogController controller;

  setUpAll(() {
    registerFallbackValue(const ItemQuery());
  });

  setUp(() {
    apiClient = _MockFrappeApiClient();
    repository = _MockPosCatalogRepository();
    getItemGroupsUseCase = _MockGetItemGroupsUseCase();
    controller = PosCatalogController(
      apiClient: apiClient,
      repository: repository,
      getItemGroupsUseCase: getItemGroupsUseCase,
      posProfilesController: PosProfilesController(apiClient),
      username: '',
    );
  });

  group('PosCatalogController barcode lookup', () {
    test(
      'loadInitial resolves exact barcode search into a single visible POS item',
      () async {
        when(() => getItemGroupsUseCase.execute()).thenAnswer(
          (_) async => const Right<Failure, List<String>>(<String>[]),
        );
        when(
          () => apiClient.get(
            '/api/method/frappe.desk.search.search_link',
            queryParameters: any(named: 'queryParameters'),
          ),
        ).thenAnswer((_) async {
          return <String, dynamic>{
            'message': <Map<String, dynamic>>[
              <String, dynamic>{'value': 'IT - 677', 'item_code': 'IT - 677'},
            ],
          };
        });
        when(
          () => apiClient.get(
            ApiConstants.itemPath,
            queryParameters: any(named: 'queryParameters'),
          ),
        ).thenAnswer((_) async {
          return <String, dynamic>{
            'data': <Map<String, dynamic>>[
              <String, dynamic>{'name': 'ITEM-001', 'item_code': 'IT - 677'},
            ],
          };
        });
        when(
          () => repository.getItemDetail(
            'ITEM-001',
            priceList: any(named: 'priceList'),
            warehouse: any(named: 'warehouse'),
          ),
        ).thenAnswer((_) async {
          return Right<Failure, ItemEntity>(
            buildTestItem(
              id: 'ITEM-001',
              itemCode: 'IT - 677',
              itemName: 'Wireless mouse',
            ).copyWith(barcode: '4897 0226 20240'),
          );
        });

        controller.state = controller.state.copyWith(
          query: controller.state.query.copyWith(search: '4897022620240'),
        );

        await controller.loadInitial();

        expect(controller.state.status, ItemsStatus.success);
        expect(controller.state.items, hasLength(1));
        expect(controller.state.items.single.id, 'ITEM-001');
        verifyNever(
          () => repository.getItems(
            any(),
            priceList: any(named: 'priceList'),
            warehouse: any(named: 'warehouse'),
          ),
        );
      },
    );

    test(
      'finds POS barcode matches through website-style search_link results',
      () async {
        when(
          () => apiClient.get(
            '/api/method/frappe.desk.search.search_link',
            queryParameters: any(named: 'queryParameters'),
          ),
        ).thenAnswer((_) async {
          return <String, dynamic>{
            'message': <Map<String, dynamic>>[
              <String, dynamic>{'value': 'IT - 677', 'item_code': 'IT - 677'},
            ],
          };
        });
        when(
          () => apiClient.get(
            ApiConstants.itemPath,
            queryParameters: any(named: 'queryParameters'),
          ),
        ).thenAnswer((_) async {
          return <String, dynamic>{
            'data': <Map<String, dynamic>>[
              <String, dynamic>{'name': 'ITEM-001', 'item_code': 'IT - 677'},
            ],
          };
        });

        final PosCatalogLookupResult result = await controller
            .findBarcodeOrCodeLookup('4897022620240');

        expect(result.found, isTrue);
        expect(result.itemId, 'ITEM-001');
        expect(result.unavailableInSelectedWarehouse, isFalse);
      },
    );

    test(
      'flags scanned item as unavailable when website lookup finds an item with no stock in selected warehouse',
      () async {
        controller.configureCatalogContext(warehouse: 'Stores - BT');
        when(
          () => apiClient.get(
            '/api/method/frappe.desk.search.search_link',
            queryParameters: any(named: 'queryParameters'),
          ),
        ).thenAnswer((_) async {
          return <String, dynamic>{
            'message': <Map<String, dynamic>>[
              <String, dynamic>{'value': 'ITEM-001', 'item_code': 'ITEM-001'},
            ],
          };
        });
        when(
          () => apiClient.get(
            ApiConstants.itemPath,
            queryParameters: any(named: 'queryParameters'),
          ),
        ).thenAnswer((_) async {
          return <String, dynamic>{
            'data': <Map<String, dynamic>>[
              <String, dynamic>{'name': 'ITEM-001', 'item_code': 'ITEM-001'},
            ],
          };
        });
        when(
          () => repository.getItemDetail(
            'ITEM-001',
            priceList: any(named: 'priceList'),
            warehouse: any(named: 'warehouse'),
          ),
        ).thenAnswer((_) async {
          return Right<Failure, ItemEntity>(
            buildTestItem(
              id: 'ITEM-001',
              itemCode: 'ITEM-001',
              itemName: 'Wireless mouse',
            ).copyWith(stockQty: 0, openingStock: 0),
          );
        });

        final PosCatalogLookupResult result = await controller
            .findBarcodeOrCodeLookup('ITEM-001');

        expect(result.itemId, 'ITEM-001');
        expect(result.unavailableInSelectedWarehouse, isTrue);
        expect(result.matchedLabel, 'Wireless mouse');
        expect(result.selectedWarehouse, 'Stores - BT');
      },
    );

    test(
      'uses secondary website-style search_link columns for POS barcode resolution',
      () async {
        when(
          () => apiClient.get(
            '/api/method/frappe.desk.search.search_link',
            queryParameters: any(named: 'queryParameters'),
          ),
        ).thenAnswer((_) async {
          return <String, dynamic>{
            'message': <List<dynamic>>[
              <dynamic>['Wireless mouse', 'IT - 677', 'Products'],
            ],
          };
        });
        when(
          () => apiClient.get(
            ApiConstants.itemPath,
            queryParameters: any(named: 'queryParameters'),
          ),
        ).thenAnswer((_) async {
          return <String, dynamic>{
            'data': <Map<String, dynamic>>[
              <String, dynamic>{'name': 'ITEM-001', 'item_code': 'IT - 677'},
            ],
          };
        });

        final PosCatalogLookupResult result = await controller
            .findBarcodeOrCodeLookup('4897022620240');

        expect(result.found, isTrue);
        expect(result.itemId, 'ITEM-001');
        expect(result.unavailableInSelectedWarehouse, isFalse);
      },
    );

    test(
      'returns not found when website-style POS barcode lookup misses',
      () async {
        when(
          () => apiClient.get(
            '/api/method/frappe.desk.search.search_link',
            queryParameters: any(named: 'queryParameters'),
          ),
        ).thenAnswer((_) async {
          return <String, dynamic>{'message': const <dynamic>[]};
        });

        final PosCatalogLookupResult result = await controller
            .findBarcodeOrCodeLookup('4897022620240');

        expect(result.found, isFalse);
        expect(result.itemId, isNull);
        expect(result.unavailableInSelectedWarehouse, isFalse);
      },
    );
  });

  group('PosCatalogController pagination', () {
    test(
      'loadNextPage follows repository nextOffset instead of the visible item count',
      () async {
        when(() => getItemGroupsUseCase.execute()).thenAnswer(
          (_) async => const Right<Failure, List<String>>(<String>[]),
        );
        when(
          () => repository.getCachedFirstPage(
            any(),
            priceList: any(named: 'priceList'),
            warehouse: any(named: 'warehouse'),
          ),
        ).thenAnswer((_) async => const <ItemEntity>[]);
        when(
          () => repository.getItems(
            any(),
            priceList: any(named: 'priceList'),
            warehouse: any(named: 'warehouse'),
          ),
        ).thenAnswer((Invocation invocation) async {
          final ItemQuery query =
              invocation.positionalArguments.first as ItemQuery;
          if (query.offset == 0) {
            return Right<Failure, Paginated<ItemEntity>>(
              Paginated<ItemEntity>(
                items: <ItemEntity>[
                  buildTestItem(id: 'ITEM-001', itemName: 'Visible Item 1'),
                ],
                hasMore: true,
                nextOffset: 20,
              ),
            );
          }
          if (query.offset == 20) {
            return Right<Failure, Paginated<ItemEntity>>(
              Paginated<ItemEntity>(
                items: <ItemEntity>[
                  buildTestItem(id: 'ITEM-021', itemName: 'Visible Item 21'),
                ],
                hasMore: false,
                nextOffset: 21,
              ),
            );
          }
          return Right<Failure, Paginated<ItemEntity>>(
            Paginated<ItemEntity>(
              items: const <ItemEntity>[],
              hasMore: false,
              nextOffset: query.offset,
            ),
          );
        });

        await controller.loadInitial();

        expect(controller.state.items, hasLength(1));
        expect(controller.state.hasMore, isTrue);
        expect(controller.state.query.offset, 20);

        await controller.loadNextPage();

        expect(controller.state.items, hasLength(2));
        expect(controller.state.items.last.id, 'ITEM-021');
        expect(controller.state.hasMore, isFalse);
        expect(controller.state.query.offset, 21);
      },
    );
  });
}
