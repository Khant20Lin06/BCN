import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:frappe_mobile_item_app/core/constants/api_constants.dart';
import 'package:frappe_mobile_item_app/core/error/app_exception.dart';
import 'package:frappe_mobile_item_app/core/network/frappe_api_client.dart';
import 'package:frappe_mobile_item_app/features/pos_profiles/presentation/controllers/pos_profiles_controller.dart';

class _MockFrappeApiClient extends Mock implements FrappeApiClient {}

void main() {
  late _MockFrappeApiClient apiClient;
  late PosProfilesController controller;

  setUp(() {
    apiClient = _MockFrappeApiClient();
    controller = PosProfilesController(apiClient);
  });

  test('getPosProfileDetail retries without default_stock_uom on unsupported servers', () async {
    when(
      () => apiClient.get(
        '${ApiConstants.posProfilePath}/POS-1',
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
      final String fields = query['fields'] as String? ?? '';
      if (fields.contains('default_stock_uom')) {
        throw ValidationException(
          message: 'Field not permitted: default_stock_uom',
          statusCode: 417,
        );
      }
      return <String, dynamic>{
        'data': <String, dynamic>{
          'name': 'POS-1',
          'company': 'BCN Trading',
          'warehouse': 'Stores - BT',
          'selling_price_list': 'Retail Selling',
          'currency': 'MMK',
          'customer': 'Walk In',
          'payments': <Map<String, dynamic>>[
            <String, dynamic>{'mode_of_payment': 'Cash', 'default': 1},
          ],
        },
      };
    });

    final profile = await controller.getPosProfileDetail('POS-1');

    expect(profile.id, 'POS-1');
    expect(profile.defaultStockUom, isEmpty);
    expect(controller.supportsDefaultStockUomField, isFalse);

    final List<Map<String, dynamic>> queries = verify(
      () => apiClient.get(
        '${ApiConstants.posProfilePath}/POS-1',
        queryParameters: captureAny(named: 'queryParameters'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    ).captured.cast<Map<String, dynamic>>();
    expect(queries, hasLength(2));
    expect((queries.first['fields'] as String).contains('default_stock_uom'), isTrue);
    expect((queries.last['fields'] as String).contains('default_stock_uom'), isFalse);
  });

  test('getDefaultPosProfileForUser falls back to base fields when default_stock_uom is unsupported', () async {
    when(
      () => apiClient.get(
        ApiConstants.posProfilePath,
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
      final String fields = query['fields'] as String? ?? '';
      if (fields.contains('default_stock_uom')) {
        throw ValidationException(
          message: 'Unknown column default_stock_uom',
          statusCode: 417,
        );
      }
      return <String, dynamic>{
        'data': <Map<String, dynamic>>[
          <String, dynamic>{
            'name': 'POS-1',
            'company': 'BCN Trading',
            'warehouse': 'Stores - BT',
            'selling_price_list': 'Retail Selling',
            'currency': 'MMK',
            'customer': 'Walk In',
            'applicable_for_users': <Map<String, dynamic>>[
              <String, dynamic>{
                'user': 'khantlin@bcncl.com',
                'default': 1,
              },
            ],
          },
        ],
      };
    });

    when(
      () => apiClient.get(
        '${ApiConstants.posProfilePath}/POS-1',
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
      expect((query['fields'] as String? ?? '').contains('default_stock_uom'), isFalse);
      return <String, dynamic>{
        'data': <String, dynamic>{
          'name': 'POS-1',
          'company': 'BCN Trading',
          'warehouse': 'Stores - BT',
          'selling_price_list': 'Retail Selling',
          'currency': 'MMK',
          'customer': 'Walk In',
          'applicable_for_users': <Map<String, dynamic>>[
            <String, dynamic>{
              'user': 'khantlin@bcncl.com',
              'default': 1,
            },
          ],
          'payments': <Map<String, dynamic>>[
            <String, dynamic>{'mode_of_payment': 'Cash', 'default': 1},
          ],
        },
      };
    });

    final profile = await controller.getDefaultPosProfileForUser(
      'khantlin@bcncl.com',
    );

    expect(profile, isNotNull);
    expect(profile!.id, 'POS-1');
    expect(controller.supportsDefaultStockUomField, isFalse);

    final List<Map<String, dynamic>> listQueries = verify(
      () => apiClient.get(
        ApiConstants.posProfilePath,
        queryParameters: captureAny(named: 'queryParameters'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    ).captured.cast<Map<String, dynamic>>();
    expect(listQueries, hasLength(2));
    expect(
      (listQueries.first['fields'] as String).contains('default_stock_uom'),
      isTrue,
    );
    expect(
      (listQueries.last['fields'] as String).contains('default_stock_uom'),
      isFalse,
    );
  });

  test('createPosProfile retries without default_stock_uom when the field is unsupported', () async {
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
    ).thenAnswer((_) async => <String, dynamic>{'data': const <Map<String, dynamic>>[]});

    when(
      () => apiClient.post(
        ApiConstants.posProfilePath,
        data: any(named: 'data'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    ).thenAnswer((Invocation invocation) async {
      final Map<String, dynamic> data =
          invocation.namedArguments[#data] as Map<String, dynamic>;
      if (data.containsKey('default_stock_uom')) {
        throw ValidationException(
          message: 'Field not permitted: default_stock_uom',
          statusCode: 417,
        );
      }
      return <String, dynamic>{'data': <String, dynamic>{'name': 'POS-1'}};
    });

    final failure = await controller.createPosProfile(
      id: 'POS-1',
      company: 'BCN Trading',
      warehouse: 'Stores - BT',
      defaultStockUom: 'Nos',
      priceList: 'Retail Selling',
      currency: 'MMK',
      customer: 'Walk In',
      modeOfPayment: 'Cash',
      writeOffAccount: '1110 - Cash - BT',
      writeOffCostCenter: 'Main - BT',
      disabled: false,
    );

    expect(failure, isNull);
    expect(controller.supportsDefaultStockUomField, isFalse);

    final List<Map<String, dynamic>> payloads = verify(
      () => apiClient.post(
        ApiConstants.posProfilePath,
        data: captureAny(named: 'data'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    ).captured.cast<Map<String, dynamic>>();
    expect(payloads, hasLength(2));
    expect(payloads.first['default_stock_uom'], 'Nos');
    expect(payloads.last.containsKey('default_stock_uom'), isFalse);
  });
}
