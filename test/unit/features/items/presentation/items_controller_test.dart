import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:frappe_mobile_item_app/core/constants/api_constants.dart';
import 'package:frappe_mobile_item_app/core/error/failure.dart';
import 'package:frappe_mobile_item_app/core/network/frappe_api_client.dart';
import 'package:frappe_mobile_item_app/core/utils/either.dart';
import 'package:frappe_mobile_item_app/core/utils/paginated.dart';
import 'package:frappe_mobile_item_app/features/items/domain/entities/item_entity.dart';
import 'package:frappe_mobile_item_app/features/items/domain/usecases/can_hard_delete_item_usecase.dart';
import 'package:frappe_mobile_item_app/features/items/domain/usecases/get_item_detail_usecase.dart';
import 'package:frappe_mobile_item_app/features/items/domain/usecases/get_item_groups_usecase.dart';
import 'package:frappe_mobile_item_app/features/items/domain/usecases/get_items_usecase.dart';
import 'package:frappe_mobile_item_app/features/items/domain/usecases/hard_delete_item_usecase.dart';
import 'package:frappe_mobile_item_app/features/items/domain/usecases/soft_delete_item_usecase.dart';
import 'package:frappe_mobile_item_app/features/items/domain/usecases/update_item_usecase.dart';
import 'package:frappe_mobile_item_app/features/items/domain/value_objects/item_query.dart';
import 'package:frappe_mobile_item_app/features/items/presentation/controllers/items_controller.dart';
import 'package:frappe_mobile_item_app/features/items/presentation/state/items_state.dart';

class _MockFrappeApiClient extends Mock implements FrappeApiClient {}

class _MockGetItemsUseCase extends Mock implements GetItemsUseCase {}

class _MockGetItemDetailUseCase extends Mock implements GetItemDetailUseCase {}

class _MockGetItemGroupsUseCase extends Mock implements GetItemGroupsUseCase {}

class _MockUpdateItemUseCase extends Mock implements UpdateItemUseCase {}

class _MockSoftDeleteItemUseCase extends Mock
    implements SoftDeleteItemUseCase {}

class _MockHardDeleteItemUseCase extends Mock
    implements HardDeleteItemUseCase {}

class _MockCanHardDeleteItemUseCase extends Mock
    implements CanHardDeleteItemUseCase {}

class _FakeItemQuery extends Fake implements ItemQuery {}

void main() {
  late _MockFrappeApiClient apiClient;
  late _MockGetItemsUseCase getItemsUseCase;
  late _MockGetItemDetailUseCase getItemDetailUseCase;
  late _MockGetItemGroupsUseCase getItemGroupsUseCase;
  late _MockUpdateItemUseCase updateItemUseCase;
  late _MockSoftDeleteItemUseCase softDeleteItemUseCase;
  late _MockHardDeleteItemUseCase hardDeleteItemUseCase;
  late _MockCanHardDeleteItemUseCase canHardDeleteItemUseCase;
  late ItemsController controller;

  setUpAll(() {
    registerFallbackValue(_FakeItemQuery());
  });

  setUp(() {
    apiClient = _MockFrappeApiClient();
    getItemsUseCase = _MockGetItemsUseCase();
    getItemDetailUseCase = _MockGetItemDetailUseCase();
    getItemGroupsUseCase = _MockGetItemGroupsUseCase();
    updateItemUseCase = _MockUpdateItemUseCase();
    softDeleteItemUseCase = _MockSoftDeleteItemUseCase();
    hardDeleteItemUseCase = _MockHardDeleteItemUseCase();
    canHardDeleteItemUseCase = _MockCanHardDeleteItemUseCase();

    when(
      () => getItemsUseCase.execute(any()),
    ).thenAnswer(
      (_) async => const Right<Failure, Paginated<ItemEntity>>(
        Paginated<ItemEntity>(
          items: <ItemEntity>[],
          hasMore: false,
          nextOffset: 0,
        ),
      ),
    );
    when(
      () => getItemGroupsUseCase.execute(),
    ).thenAnswer(
      (_) async => const Right<Failure, List<String>>(<String>[]),
    );
    when(
      () => getItemDetailUseCase.execute(any()),
    ).thenAnswer(
      (_) async => Left<Failure, ItemEntity>(
        const NetworkFailure(message: 'not mocked'),
      ),
    );

    controller = ItemsController(
      apiClient: apiClient,
      getItemsUseCase: getItemsUseCase,
      getItemDetailUseCase: getItemDetailUseCase,
      getItemGroupsUseCase: getItemGroupsUseCase,
      updateItemUseCase: updateItemUseCase,
      softDeleteItemUseCase: softDeleteItemUseCase,
      hardDeleteItemUseCase: hardDeleteItemUseCase,
      canHardDeleteItemUseCase: canHardDeleteItemUseCase,
    );
  });

  tearDown(() {
    controller.dispose();
  });

  group('ItemsController barcode lookup', () {
    test(
      'findExactItemIdForBarcodeOrCode falls back to website-style search_link map results',
      () async {
        when(
          () => apiClient.get(
            any(),
            queryParameters: any(named: 'queryParameters'),
          ),
        ).thenAnswer((Invocation invocation) async {
          final String path = invocation.positionalArguments.first as String;
          final Map<String, dynamic> queryParameters =
              (invocation.namedArguments[#queryParameters]
                      as Map<String, dynamic>?) ??
                  <String, dynamic>{};

          if (path == ApiConstants.itemPath) {
            final String orFilters =
                (queryParameters['or_filters'] as String? ?? '');
            final String filters = (queryParameters['filters'] as String? ?? '');

            if (orFilters.contains('"barcode"')) {
              throw DioException(
                requestOptions: RequestOptions(path: path),
                response: Response<dynamic>(
                  requestOptions: RequestOptions(path: path),
                  statusCode: 417,
                  data: <String, dynamic>{
                    'exc': 'Field not permitted in query: barcode',
                  },
                ),
                type: DioExceptionType.badResponse,
              );
            }

            if (filters.contains('IT-677')) {
              return <String, dynamic>{
                'data': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'name': 'ITEM-WM-001',
                    'item_code': 'IT-677',
                    'item_name': 'Wireless mouse',
                    'barcode': '4897022620240',
                  },
                ],
              };
            }

            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }

          if (path == '/api/resource/Item Barcode') {
            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }

          if (path == '/api/method/frappe.desk.search.search_link') {
            return <String, dynamic>{
              'results': <Map<String, dynamic>>[
                <String, dynamic>{
                  'value': 'IT-677',
                  'item_code': 'IT-677',
                  'description': 'Wireless mouse',
                },
              ],
            };
          }

          throw StateError('Unexpected GET path: $path');
        });

        final String? itemId = await controller.findExactItemIdForBarcodeOrCode(
          '4897022620240',
        );

        expect(itemId, 'ITEM-WM-001');
      },
    );

    test(
      'findExactItemIdForBarcodeOrCode accepts list-style search_link rows like website link fields',
      () async {
        when(
          () => apiClient.get(
            any(),
            queryParameters: any(named: 'queryParameters'),
          ),
        ).thenAnswer((Invocation invocation) async {
          final String path = invocation.positionalArguments.first as String;
          final Map<String, dynamic> queryParameters =
              (invocation.namedArguments[#queryParameters]
                      as Map<String, dynamic>?) ??
                  <String, dynamic>{};

          if (path == ApiConstants.itemPath) {
            final String orFilters =
                (queryParameters['or_filters'] as String? ?? '');
            final String filters = (queryParameters['filters'] as String? ?? '');

            if (orFilters.contains('"barcode"') ||
                orFilters.contains('"item_code"')) {
              return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
            }

            if (filters.contains('ITEM-WM-001')) {
              return <String, dynamic>{
                'data': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'name': 'ITEM-WM-001',
                    'item_code': 'IT-677',
                    'item_name': 'Wireless mouse',
                    'barcode': '4897022620240',
                  },
                ],
              };
            }

            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }

          if (path == '/api/resource/Item Barcode') {
            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }

          if (path == '/api/method/frappe.desk.search.search_link') {
            return <String, dynamic>{
              'results': <List<String>>[
                <String>['ITEM-WM-001', 'IT-677', 'Wireless mouse'],
              ],
            };
          }

          throw StateError('Unexpected GET path: $path');
        });

        final String? itemId = await controller.findExactItemIdForBarcodeOrCode(
          '4897022620240',
        );

        expect(itemId, 'ITEM-WM-001');
      },
    );

    test(
      'findExactItemIdForBarcodeOrCode cleans html-marked search_link values like website responses',
      () async {
        when(
          () => apiClient.get(
            any(),
            queryParameters: any(named: 'queryParameters'),
          ),
        ).thenAnswer((Invocation invocation) async {
          final String path = invocation.positionalArguments.first as String;
          final Map<String, dynamic> queryParameters =
              (invocation.namedArguments[#queryParameters]
                      as Map<String, dynamic>?) ??
                  <String, dynamic>{};

          if (path == ApiConstants.itemPath) {
            final String orFilters =
                (queryParameters['or_filters'] as String? ?? '');
            final String filters = (queryParameters['filters'] as String? ?? '');

            if (orFilters.contains('"barcode"') ||
                orFilters.contains('"item_code"')) {
              return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
            }

            if (filters.contains('IT-677')) {
              return <String, dynamic>{
                'data': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'name': 'ITEM-WM-001',
                    'item_code': 'IT-677',
                    'item_name': 'Wireless mouse',
                    'barcode': '4897022620240',
                  },
                ],
              };
            }

            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }

          if (path == '/api/resource/Item Barcode') {
            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }

          if (path == '/api/method/frappe.desk.search.search_link') {
            return <String, dynamic>{
              'results': <List<String>>[
                <String>[
                  '<span class="ellipsis">IT-677</span>',
                  'Wireless mouse',
                ],
              ],
            };
          }

          throw StateError('Unexpected GET path: $path');
        });

        final String? itemId = await controller.findExactItemIdForBarcodeOrCode(
          '4897022620240',
        );

        expect(itemId, 'ITEM-WM-001');
      },
    );

    test(
      'findExactItemIdForBarcodeOrCode uses secondary search_link columns for exact barcode resolution',
      () async {
        when(
          () => apiClient.get(
            any(),
            queryParameters: any(named: 'queryParameters'),
          ),
        ).thenAnswer((Invocation invocation) async {
          final String path = invocation.positionalArguments.first as String;
          final Map<String, dynamic> queryParameters =
              (invocation.namedArguments[#queryParameters]
                      as Map<String, dynamic>?) ??
                  <String, dynamic>{};

          if (path == ApiConstants.itemPath) {
            final String filters =
                (queryParameters['filters'] as String? ?? '');
            final String orFilters =
                (queryParameters['or_filters'] as String? ?? '');

            if (orFilters.isNotEmpty) {
              return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
            }

            if (filters.contains('IT-677')) {
              return <String, dynamic>{
                'data': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'name': 'ITEM-WM-001',
                    'item_code': 'IT-677',
                    'item_name': 'Wireless mouse',
                    'barcode': '4897022620240',
                  },
                ],
              };
            }

            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }

          if (path == '/api/resource/Item Barcode') {
            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }

          if (path == '/api/method/frappe.desk.search.search_link') {
            return <String, dynamic>{
              'results': <List<String>>[
                <String>['Wireless mouse', 'IT-677', '4897022620240'],
              ],
            };
          }

          throw StateError('Unexpected GET path: $path');
        });

        final String? itemId = await controller.findExactItemIdForBarcodeOrCode(
          '4897022620240',
        );

        expect(itemId, 'ITEM-WM-001');
      },
    );

    test(
      'loadInitial shows exact barcode match from detail lookup before generic list results',
      () async {
        when(
          () => apiClient.get(
            any(),
            queryParameters: any(named: 'queryParameters'),
          ),
        ).thenAnswer((Invocation invocation) async {
          final String path = invocation.positionalArguments.first as String;
          final Map<String, dynamic> queryParameters =
              (invocation.namedArguments[#queryParameters]
                      as Map<String, dynamic>?) ??
                  <String, dynamic>{};

          if (path == ApiConstants.itemPath) {
            final String orFilters =
                (queryParameters['or_filters'] as String? ?? '');
            final String filters = (queryParameters['filters'] as String? ?? '');

            if (orFilters.contains('"barcode"')) {
              throw DioException(
                requestOptions: RequestOptions(path: path),
                response: Response<dynamic>(
                  requestOptions: RequestOptions(path: path),
                  statusCode: 417,
                  data: <String, dynamic>{
                    'exc': 'Field not permitted in query: barcode',
                  },
                ),
                type: DioExceptionType.badResponse,
              );
            }

            if (filters.contains('IT-677')) {
              return <String, dynamic>{
                'data': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'name': 'ITEM-WM-001',
                    'item_code': 'IT-677',
                    'item_name': 'Wireless mouse',
                    'barcode': '4897022620240',
                  },
                ],
              };
            }

            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }

          if (path == '/api/resource/Item Barcode') {
            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }

          if (path == '/api/method/frappe.desk.search.search_link') {
            return <String, dynamic>{
              'results': <Map<String, dynamic>>[
                <String, dynamic>{
                  'value': 'IT-677',
                  'item_code': 'IT-677',
                  'description': 'Wireless mouse',
                },
              ],
            };
          }

          throw StateError('Unexpected GET path: $path');
        });

        const ItemEntity exactItem = ItemEntity(
          id: 'ITEM-WM-001',
          itemCode: 'IT-677',
          itemName: 'Wireless mouse',
          itemGroup: 'Products',
          stockUom: 'Nos',
          barcode: '4897022620240',
          description: 'Mouse',
          stockQty: 2,
          disabled: false,
          hasVariants: false,
          maintainStock: true,
          valuationRate: 0,
          standardRate: 3500,
          modified: null,
        );
        when(
          () => getItemDetailUseCase.execute('ITEM-WM-001'),
        ).thenAnswer(
          (_) async => const Right<Failure, ItemEntity>(exactItem),
        );

        controller.state = controller.state.copyWith(
          query: controller.state.query.copyWith(
            search: '4897022620240',
            offset: 0,
          ),
        );

        await controller.loadInitial();

        expect(controller.state.status, ItemsStatus.success);
        expect(controller.state.items, hasLength(1));
        expect(controller.state.items.first.id, 'ITEM-WM-001');
        verifyNever(() => getItemsUseCase.execute(any()));
      },
    );

    test(
      'findExactItemIdForBarcodeOrCode does not accept a single unrelated generic search result',
      () async {
        when(
          () => apiClient.get(
            any(),
            queryParameters: any(named: 'queryParameters'),
          ),
        ).thenAnswer((Invocation invocation) async {
          final String path = invocation.positionalArguments.first as String;
          final Map<String, dynamic> queryParameters =
              (invocation.namedArguments[#queryParameters]
                      as Map<String, dynamic>?) ??
                  <String, dynamic>{};

          if (path == ApiConstants.itemPath) {
            final String orFilters =
                (queryParameters['or_filters'] as String? ?? '');
            if (orFilters.contains('"barcode"')) {
              return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
            }
            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }

          if (path == '/api/resource/Item Barcode' ||
              path == '/api/method/frappe.desk.search.search_link') {
            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }

          throw StateError('Unexpected GET path: $path');
        });

        when(
          () => getItemsUseCase.execute(any()),
        ).thenAnswer(
          (_) async => Right<Failure, Paginated<ItemEntity>>(
            Paginated<ItemEntity>(
              items: const <ItemEntity>[
                ItemEntity(
                  id: 'ITEM-BODY-001',
                  itemCode: 'STO-ITEM-2026-04031',
                  itemName: 'body lotion',
                  itemGroup: 'Products',
                  stockUom: 'Unit',
                  barcode: '8850029039473',
                  description: 'Body lotion',
                  stockQty: 18,
                  disabled: false,
                  hasVariants: false,
                  maintainStock: true,
                  valuationRate: 0,
                  standardRate: 33000,
                  modified: null,
                ),
              ],
              hasMore: false,
              nextOffset: 1,
            ),
          ),
        );

        final String? itemId = await controller.findExactItemIdForBarcodeOrCode(
          '4897022620240',
        );

        expect(itemId, isNull);
      },
    );

    test(
      'findExactItemIdForBarcodeOrCode accepts website-style search_link message rows for exact barcode lookup',
      () async {
        when(
          () => apiClient.get(
            any(),
            queryParameters: any(named: 'queryParameters'),
          ),
        ).thenAnswer((Invocation invocation) async {
          final String path = invocation.positionalArguments.first as String;
          final Map<String, dynamic> queryParameters =
              (invocation.namedArguments[#queryParameters]
                      as Map<String, dynamic>?) ??
                  <String, dynamic>{};

          if (path == ApiConstants.itemPath) {
            final String filters =
                (queryParameters['filters'] as String? ?? '');

            if (filters.contains('ITEM-STRING-BC-001')) {
              return <String, dynamic>{
                'data': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'name': 'ITEM-STRING-BC-001',
                    'item_code': 'IT-STRING-001',
                    'item_name': 'Wireless mouse',
                    'barcode': '8850029039473',
                  },
                ],
              };
            }

            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }

          if (path == '/api/method/frappe.desk.search.search_link') {
            return <String, dynamic>{
              'message': <Map<String, dynamic>>[
                <String, dynamic>{
                  'name': 'ITEM-STRING-BC-001',
                  'item_code': 'IT-STRING-001',
                  'description': 'Wireless mouse',
                },
              ],
            };
          }

          throw StateError('Unexpected GET path: $path');
        });

        final String? itemId = await controller.findExactItemIdForBarcodeOrCode(
          '8850029039473',
        );

        expect(itemId, 'ITEM-STRING-BC-001');
      },
    );

    test(
      'findExactItemIdForBarcodeOrCode returns null when website search misses',
      () async {
        when(
          () => apiClient.get(
            any(),
            queryParameters: any(named: 'queryParameters'),
          ),
        ).thenAnswer((Invocation invocation) async {
          final String path = invocation.positionalArguments.first as String;
          final Map<String, dynamic> queryParameters =
              (invocation.namedArguments[#queryParameters]
                      as Map<String, dynamic>?) ??
                  <String, dynamic>{};

          if (path == ApiConstants.itemPath) {
            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }

          if (path == '/api/method/frappe.desk.search.search_link') {
            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }

          throw StateError('Unexpected GET path: $path');
        });

        final String? itemId = await controller.findExactItemIdForBarcodeOrCode(
          '8850029039473',
        );

        expect(itemId, isNull);
      },
    );
  });
}
