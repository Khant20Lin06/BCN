import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:frappe_mobile_item_app/core/constants/api_constants.dart';
import 'package:frappe_mobile_item_app/core/network/frappe_api_client.dart';
import 'package:frappe_mobile_item_app/features/item_prices/presentation/controllers/item_prices_controller.dart';

class _MockFrappeApiClient extends Mock implements FrappeApiClient {}

void main() {
  late _MockFrappeApiClient apiClient;

  setUpAll(() {
    registerFallbackValue(<String, dynamic>{});
  });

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

      if (path == ApiConstants.itemPath) {
        final String orFilters = query['or_filters'] as String? ?? '';
        if (orFilters.contains('ITEM-001') || orFilters.contains('00001')) {
          return <String, dynamic>{
            'data': <Map<String, dynamic>>[
              <String, dynamic>{
                'name': 'ITEM-001',
                'item_code': '00001',
                'item_name': 'Green Tea',
                'stock_uom': 'Nos',
              },
            ],
          };
        }

        return <String, dynamic>{
          'data': <Map<String, dynamic>>[
            <String, dynamic>{
              'name': 'ITEM-001',
              'item_code': '00001',
              'item_name': 'Green Tea',
              'stock_uom': 'Nos',
            },
          ],
        };
      }

      if (path == '/api/method/frappe.desk.search.search_link') {
        return <String, dynamic>{
          'message': <Map<String, dynamic>>[
            <String, dynamic>{
              'value': 'ITEM-001',
              'label': '00001 - Green Tea',
            },
          ],
        };
      }

      return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
    });
  });

  test('fetchInitialItemOptions returns first page of items instead of loading all items', () async {
    final ItemPricesController controller = ItemPricesController(apiClient);

    final List<ItemPriceItemOption> options = await controller
        .fetchInitialItemOptions();

    expect(options, hasLength(1));
    expect(options.first.value, '00001');
    expect(options.first.label, '00001 - Green Tea');

    final List<Map<String, dynamic>> captured = verify(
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
      captured.any(
        (Map<String, dynamic> params) =>
            params['limit_page_length'] == 20 &&
            (params['filters'] as String? ?? '').contains('"disabled"'),
      ),
      isTrue,
    );
  });

  test('fetchItemOptions searches through search_link and resolves item details', () async {
    final ItemPricesController controller = ItemPricesController(apiClient);

    final List<ItemPriceItemOption> options = await controller.fetchItemOptions(
      query: 'green',
    );

    expect(options, hasLength(1));
    expect(options.first.value, '00001');
    expect(options.first.stockUom, 'Nos');

    final List<Map<String, dynamic>> searchCalls = verify(
      () => apiClient.get(
        '/api/method/frappe.desk.search.search_link',
        queryParameters: captureAny(named: 'queryParameters'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    ).captured.cast<Map<String, dynamic>>();

    expect(
      searchCalls.any(
        (Map<String, dynamic> params) =>
            params['reference_doctype'] == 'Item Price' &&
            (params['filters'] as String? ?? '').contains('"disabled":0'),
      ),
      isTrue,
    );
  });
}
