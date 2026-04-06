import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:frappe_mobile_item_app/core/constants/api_constants.dart';
import 'package:frappe_mobile_item_app/core/network/frappe_api_client.dart';
import 'package:frappe_mobile_item_app/features/batches/presentation/controllers/batches_controller.dart';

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
        final String filters = query['filters'] as String? ?? '';
        final String orFilters = query['or_filters'] as String? ?? '';

        if (orFilters.contains('ITEM-BATCH-001')) {
          return <String, dynamic>{
            'data': <Map<String, dynamic>>[
              <String, dynamic>{
                'name': 'ITEM-BATCH-001',
                'item_code': 'BT-001',
                'item_name': 'Batch Item',
              },
            ],
          };
        }

        if (orFilters.contains('ITEM-NONBATCH-001')) {
          return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
        }

        if (filters.contains('"has_batch_no"')) {
          return <String, dynamic>{
            'data': <Map<String, dynamic>>[
              <String, dynamic>{
                'name': 'ITEM-BATCH-001',
                'item_code': 'BT-001',
                'item_name': 'Batch Item',
              },
            ],
          };
        }
      }

      if (path == '/api/method/frappe.desk.search.search_link') {
        final String txt = (query['txt'] as String? ?? '').trim();
        if (txt == 'batch') {
          return <String, dynamic>{
            'message': <Map<String, dynamic>>[
              <String, dynamic>{
                'value': 'ITEM-BATCH-001',
                'label': 'BT-001 - Batch Item',
              },
            ],
          };
        }
        return <String, dynamic>{
          'message': <Map<String, dynamic>>[
            <String, dynamic>{
              'value': 'ITEM-NONBATCH-001',
              'label': 'NB-001 - Non Batch Item',
            },
          ],
        };
      }

      return <String, dynamic>{'data': const <Map<String, dynamic>>[]};
    });

    when(
      () => apiClient.put(
        any(),
        data: any(named: 'data'),
        sessionOverride: any(named: 'sessionOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    ).thenAnswer((_) async => <String, dynamic>{'data': <String, dynamic>{}});
  });

  test('fetchInitialItemOptions requests only batch-tracked items', () async {
    final BatchesController controller = BatchesController(apiClient);

    final List<BatchItemOption> options = await controller.fetchInitialItemOptions();

    expect(options, hasLength(1));
    expect(options.first.value, 'ITEM-BATCH-001');
    expect(options.first.label, 'BT-001 - Batch Item');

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
        (Map<String, dynamic> query) =>
            (query['filters'] as String? ?? '').contains('"has_batch_no"'),
      ),
      isTrue,
    );
  });

  test('fetchItemOptions does not return non-batch search-link candidates', () async {
    final BatchesController controller = BatchesController(apiClient);

    final List<BatchItemOption> batchOptions = await controller.fetchItemOptions(
      query: 'batch',
    );
    final List<BatchItemOption> nonBatchOptions = await controller.fetchItemOptions(
      query: 'nonbatch',
    );

    expect(batchOptions, hasLength(1));
    expect(batchOptions.first.value, 'ITEM-BATCH-001');
    expect(nonBatchOptions, isEmpty);

    final List<Map<String, dynamic>> searchLinkCalls = verify(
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
      searchLinkCalls.every(
        (Map<String, dynamic> query) =>
            (query['filters'] as String? ?? '').contains('"has_batch_no":1'),
      ),
      isTrue,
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
            (query['filters'] as String? ?? '').contains('"has_batch_no"'),
      ),
      isTrue,
    );
  });

  test('updateBatch sends nullable date fields so edit can clear optional dates', () async {
    final BatchesController controller = BatchesController(apiClient);

    final failure = await controller.updateBatch(
      id: 'BATCH-0001',
      manufacturingDate: '',
      expiryDate: '2026-04-06',
    );

    expect(failure, isNull);

    final captured = verify(
      () => apiClient.put(
        '${ApiConstants.batchPath}/BATCH-0001',
        data: captureAny(named: 'data'),
        sessionOverride: any(named: 'sessionOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    ).captured.single as Map<String, dynamic>;

    expect(captured['manufacturing_date'], isNull);
    expect(captured['expiry_date'], '2026-04-06');
  });
}
