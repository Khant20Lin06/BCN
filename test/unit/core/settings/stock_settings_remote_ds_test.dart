import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:frappe_mobile_item_app/core/error/app_exception.dart';
import 'package:frappe_mobile_item_app/core/network/frappe_api_client.dart';
import 'package:frappe_mobile_item_app/core/settings/stock_settings_remote_ds.dart';

class _MockFrappeApiClient extends Mock implements FrappeApiClient {}

void main() {
  late _MockFrappeApiClient apiClient;
  late StockSettingsRemoteDataSource dataSource;

  setUp(() {
    StockSettingsRemoteDataSource.clearRuntimeCache();
    apiClient = _MockFrappeApiClient();
    dataSource = StockSettingsRemoteDataSource(apiClient);
  });

  test('fetchDefaultStockUom returns get_single_value message when available', () async {
    when(
      () => apiClient.get(
        '/api/method/frappe.client.get_single_value',
        queryParameters: any(named: 'queryParameters'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    ).thenAnswer((_) async => <String, dynamic>{'message': 'Nos'});

    final value = await dataSource.fetchDefaultStockUom();

    expect(value, 'Nos');
  });

  test('fetchDefaultStockUom falls back to frappe.client.get for singleton doc reads', () async {
    when(
      () => apiClient.get(
        '/api/method/frappe.client.get_single_value',
        queryParameters: any(named: 'queryParameters'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    ).thenThrow(AppException(message: 'Permission denied', statusCode: 403));

    when(
      () => apiClient.get(
        '/api/method/frappe.client.get',
        queryParameters: any(named: 'queryParameters'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    ).thenAnswer(
      (_) async => <String, dynamic>{
        'message': <String, dynamic>{'default_stock_uom': 'Nos'},
      },
    );

    final value = await dataSource.fetchDefaultStockUom();

    expect(value, 'Nos');
  });

  test('fetchDefaultStockUom falls back to singleton resource path when needed', () async {
    when(
      () => apiClient.get(
        '/api/method/frappe.client.get_single_value',
        queryParameters: any(named: 'queryParameters'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    ).thenThrow(AppException(message: 'Blocked', statusCode: 403));

    when(
      () => apiClient.get(
        '/api/method/frappe.client.get',
        queryParameters: any(named: 'queryParameters'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    ).thenThrow(AppException(message: 'Blocked', statusCode: 403));

    when(
      () => apiClient.get(
        '/api/resource/Stock Settings/Stock Settings',
        queryParameters: any(named: 'queryParameters'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    ).thenAnswer(
      (_) async => <String, dynamic>{
        'data': <String, dynamic>{'default_stock_uom': 'Nos'},
      },
    );

    final value = await dataSource.fetchDefaultStockUom();

    expect(value, 'Nos');
  });

  test('fetchDefaultStockUom supports legacy stock_uom field names from singleton responses', () async {
    when(
      () => apiClient.get(
        '/api/method/frappe.client.get_single_value',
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
      if ((query['field'] as String?) == 'default_stock_uom') {
        return <String, dynamic>{'message': ''};
      }
      return <String, dynamic>{'message': 'Nos'};
    });

    final value = await dataSource.fetchDefaultStockUom();

    expect(value, 'Nos');
  });

  test('fetchDefaultStockUom reads legacy stock_uom key from resource payloads', () async {
    when(
      () => apiClient.get(
        '/api/method/frappe.client.get_single_value',
        queryParameters: any(named: 'queryParameters'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    ).thenAnswer((_) async => <String, dynamic>{'message': ''});

    when(
      () => apiClient.get(
        '/api/method/frappe.client.get',
        queryParameters: any(named: 'queryParameters'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    ).thenAnswer(
      (_) async => <String, dynamic>{
        'message': <String, dynamic>{'stock_uom': 'Nos'},
      },
    );

    final value = await dataSource.fetchDefaultStockUom();

    expect(value, 'Nos');
  });
}
