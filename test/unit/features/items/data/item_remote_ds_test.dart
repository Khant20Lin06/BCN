import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:frappe_mobile_item_app/core/constants/api_constants.dart';
import 'package:frappe_mobile_item_app/core/network/frappe_api_client.dart';
import 'package:frappe_mobile_item_app/features/items/data/datasources/item_remote_ds.dart';
import 'package:frappe_mobile_item_app/features/items/data/mappers/item_mapper.dart';
import 'package:frappe_mobile_item_app/features/items/domain/value_objects/item_query.dart';

class _MockFrappeApiClient extends Mock implements FrappeApiClient {}

void main() {
  late _MockFrappeApiClient apiClient;
  late ItemRemoteDataSource dataSource;

  setUp(() {
    apiClient = _MockFrappeApiClient();
    dataSource = ItemRemoteDataSource(
      apiClient: apiClient,
      mapper: const ItemMapper(),
    );
  });

  group('ItemRemoteDataSource', () {
    test(
      'fetchItemsWithContext keeps only warehouse stock items and applies selected price list rates',
      () async {
        when(
          () => apiClient.get(
            any(),
            queryParameters: any(named: 'queryParameters'),
          ),
        ).thenAnswer((Invocation invocation) async {
          final String path = invocation.positionalArguments.first as String;
          if (path == ApiConstants.itemPath) {
            return <String, dynamic>{
              'data': <Map<String, dynamic>>[
                <String, dynamic>{
                  'name': 'ITEM-001',
                  'item_code': 'ITEM-001',
                  'item_name': 'Warehouse Item',
                  'item_group': 'Products',
                  'stock_uom': 'Nos',
                  'opening_stock': 50,
                  'is_stock_item': 1,
                  'standard_rate': 500,
                },
                <String, dynamic>{
                  'name': 'ITEM-002',
                  'item_code': 'ITEM-002',
                  'item_name': 'Out Of Stock Item',
                  'item_group': 'Products',
                  'stock_uom': 'Nos',
                  'opening_stock': 99,
                  'is_stock_item': 1,
                  'standard_rate': 900,
                },
                <String, dynamic>{
                  'name': 'SERV-001',
                  'item_code': 'SERV-001',
                  'item_name': 'Delivery Service',
                  'item_group': 'Services',
                  'stock_uom': 'Nos',
                  'opening_stock': 0,
                  'is_stock_item': 0,
                  'standard_rate': 700,
                },
              ],
            };
          }
          if (path == ApiConstants.stockBalancePath) {
            return <String, dynamic>{
              'data': <Map<String, dynamic>>[
                <String, dynamic>{'item_code': 'ITEM-001', 'actual_qty': 5},
              ],
            };
          }
          if (path == ApiConstants.itemPricePath) {
            return <String, dynamic>{
              'data': <Map<String, dynamic>>[
                <String, dynamic>{
                  'item_code': 'ITEM-001',
                  'price_list_rate': 800,
                  'currency': 'MMK',
                  'selling': 1,
                  'modified': '2026-03-31 10:00:00',
                },
                <String, dynamic>{
                  'item_code': 'SERV-001',
                  'price_list_rate': 1200,
                  'currency': 'MMK',
                  'selling': 1,
                  'modified': '2026-03-31 10:00:00',
                },
              ],
            };
          }
          throw StateError('Unexpected GET path: $path');
        });

        final items = await dataSource.fetchItemsWithContext(
          const ItemQuery(offset: 0, limit: 20),
          priceList: 'Retail Selling',
          warehouse: 'Stores - BT',
        );

        expect(
          items.map((item) => item.id),
          containsAll(<String>['ITEM-001', 'SERV-001']),
        );
        expect(items.map((item) => item.id), isNot(contains('ITEM-002')));

        final warehouseItem = items.firstWhere((item) => item.id == 'ITEM-001');
        expect(warehouseItem.actualQty, 5);
        expect(warehouseItem.standardRate, 800);

        final serviceItem = items.firstWhere((item) => item.id == 'SERV-001');
        expect(serviceItem.standardRate, 1200);

        final Map<String, dynamic> stockQuery =
            verify(
                  () => apiClient.get(
                    ApiConstants.stockBalancePath,
                    queryParameters: captureAny(named: 'queryParameters'),
                  ),
                ).captured.single
                as Map<String, dynamic>;
        expect(stockQuery['filters'] as String, contains('Stores - BT'));

        final Map<String, dynamic> priceQuery =
            verify(
                  () => apiClient.get(
                    ApiConstants.itemPricePath,
                    queryParameters: captureAny(named: 'queryParameters'),
                  ),
                ).captured.single
                as Map<String, dynamic>;
        expect(priceQuery['filters'] as String, contains('Retail Selling'));
      },
    );

    test(
      'fetchItemsPageWithContext preserves raw page progress when warehouse filtering shrinks visible items',
      () async {
        when(
          () => apiClient.get(
            any(),
            queryParameters: any(named: 'queryParameters'),
          ),
        ).thenAnswer((Invocation invocation) async {
          final String path = invocation.positionalArguments.first as String;
          if (path == ApiConstants.itemPath) {
            return <String, dynamic>{
              'data': List<Map<String, dynamic>>.generate(20, (int index) {
                final int itemNumber = index + 1;
                final String code =
                    'ITEM-${itemNumber.toString().padLeft(3, '0')}';
                return <String, dynamic>{
                  'name': code,
                  'item_code': code,
                  'item_name': 'Warehouse Item $itemNumber',
                  'item_group': 'Products',
                  'stock_uom': 'Nos',
                  'opening_stock': 10,
                  'is_stock_item': 1,
                  'standard_rate': 100 + itemNumber,
                };
              }),
            };
          }
          if (path == ApiConstants.stockBalancePath) {
            return <String, dynamic>{
              'data': <Map<String, dynamic>>[
                <String, dynamic>{'item_code': 'ITEM-001', 'actual_qty': 3},
              ],
            };
          }
          if (path == ApiConstants.itemPricePath) {
            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }
          throw StateError('Unexpected GET path: $path');
        });

        final ItemRemotePageResult page = await dataSource
            .fetchItemsPageWithContext(
              const ItemQuery(offset: 0, limit: 20),
              warehouse: 'Stores - BT',
            );

        expect(page.items, hasLength(1));
        expect(page.items.single.id, 'ITEM-001');
        expect(page.hasMore, isTrue);
        expect(page.nextOffset, 20);
      },
    );

    test(
      'fetchItemsPageWithContext retries blocked item list fields for POS initial paging',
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
            final String fields = queryParameters['fields'] as String? ?? '';
            if (fields.contains('"barcodes"')) {
              throw DioException(
                requestOptions: RequestOptions(path: path),
                response: Response<dynamic>(
                  requestOptions: RequestOptions(path: path),
                  statusCode: 417,
                  data: <String, dynamic>{
                    'exc': 'Field not permitted in query: barcodes',
                  },
                ),
                type: DioExceptionType.badResponse,
              );
            }

            return <String, dynamic>{
              'data': <Map<String, dynamic>>[
                <String, dynamic>{
                  'name': 'ITEM-001',
                  'item_code': 'ITEM-001',
                  'item_name': 'Visible Item',
                  'item_group': 'Products',
                  'stock_uom': 'Nos',
                  'opening_stock': 3,
                  'is_stock_item': 1,
                  'standard_rate': 1200,
                },
              ],
            };
          }

          if (path == ApiConstants.stockBalancePath ||
              path == ApiConstants.itemPricePath) {
            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }

          throw StateError('Unexpected GET path: $path');
        });

        final ItemRemotePageResult page = await dataSource
            .fetchItemsPageWithContext(const ItemQuery(offset: 0, limit: 20));

        expect(page.items, hasLength(1));
        expect(page.items.single.id, 'ITEM-001');
        expect(
          verify(
            () => apiClient.get(
              ApiConstants.itemPath,
              queryParameters: captureAny(named: 'queryParameters'),
            ),
          ).captured,
          hasLength(2),
        );
      },
    );

    test(
      'fetchItemDetailWithContext reports zero stock when selected warehouse has no bin row',
      () async {
        when(
          () => apiClient.get(
            any(),
            queryParameters: any(named: 'queryParameters'),
          ),
        ).thenAnswer((Invocation invocation) async {
          final String path = invocation.positionalArguments.first as String;
          if (path == '${ApiConstants.itemPath}/ITEM-002') {
            return <String, dynamic>{
              'data': <String, dynamic>{
                'name': 'ITEM-002',
                'item_code': 'ITEM-002',
                'item_name': 'Out Of Stock Item',
                'item_group': 'Products',
                'stock_uom': 'Nos',
                'opening_stock': 99,
                'is_stock_item': 1,
                'standard_rate': 900,
              },
            };
          }
          if (path == ApiConstants.stockBalancePath ||
              path == ApiConstants.itemPricePath) {
            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }
          throw StateError('Unexpected GET path: $path');
        });

        final item = await dataSource.fetchItemDetailWithContext(
          'ITEM-002',
          warehouse: 'Stores - BT',
        );

        expect(item.actualQty, 0);
      },
    );

    test(
      'fetchItemsWithContext finds exact barcode matches through website-style search_link results',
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

            if (filters.contains('ITEM-BC-001')) {
              return <String, dynamic>{
                'data': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'name': 'ITEM-BC-001',
                    'item_code': 'ITEM-BC-001',
                    'item_name': 'Barcode Item',
                    'item_group': 'Products',
                    'stock_uom': 'Nos',
                    'barcode': '4897022620240',
                    'opening_stock': 10,
                    'is_stock_item': 1,
                    'standard_rate': 2500,
                  },
                ],
              };
            }

            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }

          if (path == '/api/method/frappe.desk.search.search_link') {
            return <String, dynamic>{
              'results': <Map<String, dynamic>>[
                <String, dynamic>{
                  'value': 'ITEM-BC-001',
                  'item_code': 'ITEM-BC-001',
                  'description': 'Barcode Item',
                },
              ],
            };
          }

          if (path == ApiConstants.stockBalancePath ||
              path == ApiConstants.itemPricePath) {
            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }

          throw StateError('Unexpected GET path: $path');
        });

        final List items = await dataSource.fetchItemsWithContext(
          const ItemQuery(search: '4897022620240', offset: 0, limit: 20),
        );

        expect(items, hasLength(1));
        expect(items.first.id, 'ITEM-BC-001');
        expect(items.first.barcode, '4897022620240');
      },
    );

    test(
      'fetchItemsWithContext returns empty results when website-style barcode lookup finds no match',
      () async {
        when(
          () => apiClient.get(
            any(),
            queryParameters: any(named: 'queryParameters'),
          ),
        ).thenAnswer((Invocation invocation) async {
          final String path = invocation.positionalArguments.first as String;
          if (path == ApiConstants.itemPath ||
              path == ApiConstants.stockBalancePath ||
              path == ApiConstants.itemPricePath) {
            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }
          if (path == '/api/resource/Item Barcode') {
            throw DioException(
              requestOptions: RequestOptions(path: path),
              type: DioExceptionType.connectionError,
              error: Exception('lookup failed'),
            );
          }
          throw StateError('Unexpected GET path: $path');
        });

        final items = await dataSource.fetchItemsWithContext(
          const ItemQuery(search: '4897022620240', offset: 0, limit: 20),
        );

        expect(items, isEmpty);
      },
    );

    test(
      'fetchItemsWithContext returns empty strict barcode results when website-style lookup misses',
      () async {
        when(
          () => apiClient.get(
            any(),
            queryParameters: any(named: 'queryParameters'),
          ),
        ).thenAnswer((Invocation invocation) async {
          final String path = invocation.positionalArguments.first as String;

          if (path == ApiConstants.itemPath) {
            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }

          if (path == '/api/method/frappe.desk.search.search_link' ||
              path == ApiConstants.stockBalancePath ||
              path == ApiConstants.itemPricePath) {
            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }

          throw StateError('Unexpected GET path: $path');
        });

        final items = await dataSource.fetchItemsWithContext(
          const ItemQuery(search: '4897022620240', offset: 0, limit: 20),
        );

        expect(items, isEmpty);
      },
    );

    test(
      'fetchItemsWithContext falls back to search_link results for barcode matches',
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
            final String filters =
                (queryParameters['filters'] as String? ?? '');

            if (orFilters.contains('"barcode"') &&
                orFilters.contains('4897022620240') &&
                orFilters.contains('"="')) {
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
                    'item_group': 'Products',
                    'stock_uom': 'Abampere',
                    'barcode': '4897022620240',
                    'opening_stock': 1,
                    'is_stock_item': 1,
                    'standard_rate': 3500,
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

          if (path == ApiConstants.stockBalancePath ||
              path == ApiConstants.itemPricePath) {
            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }

          throw StateError('Unexpected GET path: $path');
        });

        final items = await dataSource.fetchItemsWithContext(
          const ItemQuery(search: '4897022620240', offset: 0, limit: 20),
        );

        expect(items, hasLength(1));
        expect(items.first.id, 'ITEM-WM-001');
        expect(items.first.itemCode, 'IT-677');
      },
    );

    test(
      'fetchItemsWithContext parses html-marked search_link rows for barcode matches',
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
            final String filters =
                (queryParameters['filters'] as String? ?? '');

            if (orFilters.contains('"barcode"') &&
                orFilters.contains('4897022620240') &&
                orFilters.contains('"="')) {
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
                    'item_group': 'Products',
                    'stock_uom': 'Abampere',
                    'barcode': '4897022620240',
                    'opening_stock': 1,
                    'is_stock_item': 1,
                    'standard_rate': 3500,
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

          if (path == ApiConstants.stockBalancePath ||
              path == ApiConstants.itemPricePath) {
            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }

          throw StateError('Unexpected GET path: $path');
        });

        final items = await dataSource.fetchItemsWithContext(
          const ItemQuery(search: '4897022620240', offset: 0, limit: 20),
        );

        expect(items, hasLength(1));
        expect(items.first.id, 'ITEM-WM-001');
        expect(items.first.itemCode, 'IT-677');
      },
    );

    test(
      'fetchItemsWithContext uses secondary search_link columns for barcode matches',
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

            if (orFilters.contains('"barcode"') &&
                orFilters.contains('4897022620240') &&
                orFilters.contains('"="')) {
              return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
            }

            if (filters.contains('IT-677')) {
              return <String, dynamic>{
                'data': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'name': 'ITEM-WM-001',
                    'item_code': 'IT-677',
                    'item_name': 'Wireless mouse',
                    'item_group': 'Products',
                    'stock_uom': 'Abampere',
                    'barcode': '4897022620240',
                    'opening_stock': 1,
                    'is_stock_item': 1,
                    'standard_rate': 3500,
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

          if (path == ApiConstants.stockBalancePath ||
              path == ApiConstants.itemPricePath) {
            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }

          throw StateError('Unexpected GET path: $path');
        });

        final items = await dataSource.fetchItemsWithContext(
          const ItemQuery(search: '4897022620240', offset: 0, limit: 20),
        );

        expect(items, hasLength(1));
        expect(items.first.id, 'ITEM-WM-001');
      },
    );

    test(
      'fetchItemsWithContext matches item codes even when search omits spacing and separators',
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
            if (filters.contains('IT - 677')) {
              return <String, dynamic>{
                'data': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'name': 'ITEM-WM-001',
                    'item_code': 'IT - 677',
                    'item_name': 'Wireless mouse',
                    'item_group': 'Products',
                    'stock_uom': 'Abampere',
                    'barcode': '4897022620240',
                    'opening_stock': 1,
                    'is_stock_item': 1,
                    'standard_rate': 3500,
                  },
                ],
              };
            }

            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }

          if (path == '/api/method/frappe.desk.search.search_link') {
            return <String, dynamic>{
              'results': <Map<String, dynamic>>[
                <String, dynamic>{
                  'value': 'IT - 677',
                  'item_code': 'IT - 677',
                  'description': 'Wireless mouse',
                },
              ],
            };
          }

          if (path == ApiConstants.stockBalancePath ||
              path == ApiConstants.stockBalancePath ||
              path == ApiConstants.itemPricePath) {
            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }

          throw StateError('Unexpected GET path: $path');
        });

        final items = await dataSource.fetchItemsWithContext(
          const ItemQuery(search: 'IT-677', offset: 0, limit: 20),
        );

        expect(items, hasLength(1));
        expect(items.first.itemCode, 'IT - 677');
      },
    );

    test(
      'fetchItemsWithContext matches barcodes even when search omits spacing and separators',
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
            if (filters.contains('IT-677')) {
              return <String, dynamic>{
                'data': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'name': 'ITEM-BC-SEP-001',
                    'item_code': 'IT-677',
                    'item_name': 'Wireless mouse',
                    'item_group': 'Products',
                    'stock_uom': 'Abampere',
                    'barcode': '4897-0226-20240',
                    'opening_stock': 1,
                    'is_stock_item': 1,
                    'standard_rate': 3500,
                  },
                ],
              };
            }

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

          if (path == ApiConstants.stockBalancePath ||
              path == ApiConstants.stockBalancePath ||
              path == ApiConstants.itemPricePath) {
            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }

          throw StateError('Unexpected GET path: $path');
        });

        final items = await dataSource.fetchItemsWithContext(
          const ItemQuery(search: '4897022620240', offset: 0, limit: 20),
        );

        expect(items, hasLength(1));
        expect(items.first.id, 'ITEM-BC-SEP-001');
        expect(items.first.barcode, '4897-0226-20240');
      },
    );

    test(
      'fetchItemsWithContext accepts website-style search_link rows even when barcode only exists outside direct item fields',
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
            if (filters.contains('IT-STRING-001')) {
              return <String, dynamic>{
                'data': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'name': 'ITEM-STRING-BC-001',
                    'item_code': 'IT-STRING-001',
                    'item_name': 'Wireless mouse',
                    'item_group': 'Products',
                    'stock_uom': 'Nos',
                    'barcodes': '[{"barcode":"8850029039473"}]',
                    'opening_stock': 1,
                    'is_stock_item': 1,
                    'standard_rate': 3500,
                  },
                ],
              };
            }

            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }

          if (path == '/api/method/frappe.desk.search.search_link') {
            return <String, dynamic>{
              'results': <Map<String, dynamic>>[
                <String, dynamic>{
                  'value': 'IT-STRING-001',
                  'item_code': 'IT-STRING-001',
                  'description': 'Wireless mouse',
                },
              ],
            };
          }

          if (path == ApiConstants.stockBalancePath ||
              path == ApiConstants.stockBalancePath ||
              path == ApiConstants.itemPricePath) {
            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }

          throw StateError('Unexpected GET path: $path');
        });

        final items = await dataSource.fetchItemsWithContext(
          const ItemQuery(search: '8850029039473', offset: 0, limit: 20),
        );

        expect(items, hasLength(1));
        expect(items.first.id, 'ITEM-STRING-BC-001');
        expect(items.first.barcode, '8850029039473');
      },
    );

    test(
      'fetchItemsWithContext accepts website-style search_link message rows for barcode matches',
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

            if (filters.contains('ITEM-FRAPPE-LIST-001')) {
              return <String, dynamic>{
                'data': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'name': 'ITEM-FRAPPE-LIST-001',
                    'item_code': 'IT-FRAPPE-001',
                    'item_name': 'Wireless mouse',
                    'item_group': 'Products',
                    'stock_uom': 'Nos',
                    'barcode': '8850029039473',
                    'opening_stock': 1,
                    'is_stock_item': 1,
                    'standard_rate': 3500,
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
                  'name': 'ITEM-FRAPPE-LIST-001',
                  'item_code': 'ITEM-FRAPPE-001',
                  'description': 'Wireless mouse',
                },
              ],
            };
          }

          if (path == ApiConstants.stockBalancePath ||
              path == ApiConstants.itemPricePath) {
            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }

          throw StateError('Unexpected GET path: $path');
        });

        final items = await dataSource.fetchItemsWithContext(
          const ItemQuery(search: '8850029039473', offset: 0, limit: 20),
        );

        expect(items, hasLength(1));
        expect(items.first.id, 'ITEM-FRAPPE-LIST-001');
      },
    );

    test(
      'fetchItemsWithContext drops unrelated fuzzy results for strict barcode searches',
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

            if (orFilters.contains('"barcode"') &&
                orFilters.contains('4897022620240') &&
                orFilters.contains('"="')) {
              return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
            }

            if (queryParameters.containsKey('or_filters')) {
              return <String, dynamic>{
                'data': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'name': 'ITEM-BODY-001',
                    'item_code': 'STO-ITEM-2026-04031',
                    'item_name': 'body lotion',
                    'item_group': 'Products',
                    'stock_uom': 'Unit',
                    'barcode': '8850029039473',
                    'opening_stock': 18,
                    'is_stock_item': 1,
                    'standard_rate': 33000,
                  },
                ],
              };
            }

            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }

          if (path == '/api/resource/Item Barcode' ||
              path == '/api/method/frappe.desk.search.search_link' ||
              path == ApiConstants.stockBalancePath ||
              path == ApiConstants.itemPricePath) {
            return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
          }

          throw StateError('Unexpected GET path: $path');
        });

        final items = await dataSource.fetchItemsWithContext(
          const ItemQuery(search: '4897022620240', offset: 0, limit: 20),
        );

        expect(items, isEmpty);
      },
    );
  });
}
