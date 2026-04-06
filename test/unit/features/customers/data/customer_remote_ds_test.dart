import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:frappe_mobile_item_app/core/constants/api_constants.dart';
import 'package:frappe_mobile_item_app/core/network/frappe_api_client.dart';
import 'package:frappe_mobile_item_app/features/customers/data/datasources/customer_remote_ds.dart';

class _MockFrappeApiClient extends Mock implements FrappeApiClient {}

void main() {
  late _MockFrappeApiClient apiClient;
  late CustomerRemoteDataSource dataSource;

  setUpAll(() {
    registerFallbackValue(<String, dynamic>{});
  });

  setUp(() {
    CustomerRemoteDataSource.clearRuntimeCache();
    apiClient = _MockFrappeApiClient();
    dataSource = CustomerRemoteDataSource(apiClient: apiClient);
  });

  test('fetchCustomerDetail maps default price list from API response', () async {
    when(
      () => apiClient.get(
        '${ApiConstants.customerPath}/CUST-2026-00001',
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenAnswer(
      (_) async => <String, dynamic>{
        'data': <String, dynamic>{
          'name': 'CUST-2026-00001',
          'customer_name': 'Aung Customer',
          'customer_type': 'Company',
          'customer_group': 'Commercial',
          'territory': 'Yangon',
          'default_price_list': 'Standard Selling',
          'email_id': 'aung@example.com',
          'mobile_no': '09123456789',
        },
      },
    );

    final customer = await dataSource.fetchCustomerDetail('CUST-2026-00001');

    expect(customer.id, 'CUST-2026-00001');
    expect(customer.defaultPriceList, 'Standard Selling');
    expect(customer.email, 'aung@example.com');
    expect(customer.phoneNumber, '09123456789');
  });

  test('createCustomer includes default_price_list, email_id, and mobile_no when provided', () async {
    when(
      () => apiClient.post(
        ApiConstants.customerPath,
        data: any(named: 'data'),
      ),
    ).thenAnswer((_) async => <String, dynamic>{'data': <String, dynamic>{}});

    await dataSource.createCustomer(
      customerId: 'CUST-2026-00002',
      customerName: 'Moe Customer',
      customerType: 'Company',
      customerGroup: 'Commercial',
      territory: 'Mandalay',
      defaultPriceList: 'Retail Selling',
      email: 'moe@example.com',
      phoneNumber: '09999888777',
    );

    verify(
      () => apiClient.post(
        ApiConstants.customerPath,
        data: <String, dynamic>{
          'name': 'CUST-2026-00002',
          'customer_name': 'Moe Customer',
          'customer_type': 'Company',
          'customer_group': 'Commercial',
          'territory': 'Mandalay',
          'default_price_list': 'Retail Selling',
          'email_id': 'moe@example.com',
          'mobile_no': '09999888777',
        },
      ),
    ).called(1);
  });

  test('updateCustomer sends empty default_price_list, email_id, and mobile_no to clear old values', () async {
    when(
      () => apiClient.put(
        '${ApiConstants.customerPath}/CUST-2026-00003',
        data: any(named: 'data'),
      ),
    ).thenAnswer((_) async => <String, dynamic>{'data': <String, dynamic>{}});

    await dataSource.updateCustomer(
      id: 'CUST-2026-00003',
      customerName: 'Thiri Customer',
      customerType: 'Individual',
      customerGroup: '',
      territory: '',
      defaultPriceList: '',
      email: '',
      phoneNumber: '',
    );

    verify(
      () => apiClient.put(
        '${ApiConstants.customerPath}/CUST-2026-00003',
        data: <String, dynamic>{
          'customer_name': 'Thiri Customer',
          'customer_type': 'Individual',
          'customer_group': '',
          'territory': '',
          'default_price_list': '',
          'email_id': '',
          'mobile_no': '',
        },
      ),
    ).called(1);
  });
}
