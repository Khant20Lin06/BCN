import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:frappe_mobile_item_app/core/constants/api_constants.dart';
import 'package:frappe_mobile_item_app/core/network/frappe_api_client.dart';
import 'package:frappe_mobile_item_app/features/stock_balances/presentation/controllers/stock_balances_controller.dart';
import 'package:frappe_mobile_item_app/features/stock_balances/presentation/state/stock_balances_state.dart';

class _MockFrappeApiClient extends Mock implements FrappeApiClient {}

void main() {
  late _MockFrappeApiClient apiClient;

  setUp(() {
    apiClient = _MockFrappeApiClient();

    when(
      () => apiClient.get(
        any(),
        queryParameters: any(named: 'queryParameters'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    ).thenAnswer((Invocation invocation) async {
      final String path = invocation.positionalArguments.first as String;
      final Map<String, dynamic> query =
          (invocation.namedArguments[#queryParameters] as Map<String, dynamic>?) ??
              <String, dynamic>{};

      if (path == '/api/method/frappe.desk.search.search_link') {
        return <String, dynamic>{
          'message': <Map<String, dynamic>>[
            <String, dynamic>{
              'value': 'IT - 677',
              'item_code': 'IT - 677',
            },
          ],
        };
      }

      if (path == ApiConstants.itemPath) {
        return <String, dynamic>{
          'data': <Map<String, dynamic>>[
            <String, dynamic>{
              'name': 'ITEM-001',
              'item_code': 'IT - 677',
              'item_name': 'Wireless mouse',
              'barcode': '4897022620240',
            },
          ],
        };
      }

      if (path == ApiConstants.stockBalancePath) {
        if ((query['filters'] as String? ?? '').contains('"item_code"')) {
          final String filters = query['filters'] as String? ?? '';
          if (filters.contains('ITEM-001')) {
            return <String, dynamic>{
              'data': <Map<String, dynamic>>[
                <String, dynamic>{
                  'name': 'BIN-0002',
                  'item_code': 'ITEM-001',
                  'warehouse': 'Stores - BT',
                  'actual_qty': 8,
                  'stock_uom': 'Nos',
                  'valuation_rate': 3500,
                  'modified': '2026-04-03 10:00:00',
                },
              ],
            };
          }
          return <String, dynamic>{
            'data': <Map<String, dynamic>>[
              <String, dynamic>{
                'name': 'BIN-0001',
                'item_code': 'IT - 677',
                'warehouse': 'Stores - BT',
                'actual_qty': 12,
                'stock_uom': 'Nos',
                'valuation_rate': 3500,
                'modified': '2026-04-03 10:00:00',
              },
            ],
          };
        }
      }

      return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
    });
  });

  test('findFirstStockBalanceForBarcodeOrItem resolves barcode via website-style search link', () async {
    final StockBalancesController controller = StockBalancesController(apiClient);

    final result = await controller.findFirstStockBalanceForBarcodeOrItem(
      '4897022620240',
    );

    expect(result, isNotNull);
    expect(result!.itemCode, anyOf('IT - 677', 'ITEM-001'));
    expect(result.itemName, 'Wireless mouse');
    verifyNever(
      () => apiClient.get(
        '/api/resource/Item Barcode',
        queryParameters: any(named: 'queryParameters'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    );
    final List<Map<String, dynamic>> itemCalls = verify(
      () => apiClient.get(
        ApiConstants.itemPath,
        queryParameters: captureAny(named: 'queryParameters'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    ).captured.cast<Map<String, dynamic>>();
    expect(
      itemCalls.any(
        (Map<String, dynamic> query) =>
            (query['fields'] as String? ?? '').contains('"barcode"'),
      ),
      isFalse,
    );
  });

  test('barcode lookup still works when stock rows are keyed by the item name/id', () async {
    final StockBalancesController controller = StockBalancesController(apiClient);

    final result = await controller.findFirstStockBalanceForItem(
      itemCodes: const <String>{'ITEM-001'},
    );

    expect(result, isNotNull);
    expect(result!.itemCode, 'ITEM-001');
    expect(result.itemName, 'Wireless mouse');
  });

  test('typed barcode search keeps exact stock match visible like the item screen flow', () async {
    final StockBalancesController controller = StockBalancesController(apiClient);

    controller.onSearchChanged('4897022620240');
    await Future<void>.delayed(const Duration(milliseconds: 500));

    expect(controller.state.status, StockBalancesStatus.success);
    expect(
      controller.state.exactMatchedItemCodes,
      containsAll(<String>['IT - 677', 'ITEM-001']),
    );
    expect(controller.state.stockBalances, hasLength(1));
    expect(controller.state.filteredStockBalances, hasLength(1));
    expect(
      controller.state.filteredStockBalances.first.itemCode,
      anyOf('IT - 677', 'ITEM-001'),
    );
  });
}
