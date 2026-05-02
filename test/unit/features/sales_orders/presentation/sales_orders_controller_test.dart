import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:frappe_mobile_item_app/core/constants/api_constants.dart';
import 'package:frappe_mobile_item_app/core/error/failure.dart';
import 'package:frappe_mobile_item_app/core/network/frappe_api_client.dart';
import 'package:frappe_mobile_item_app/features/sales_orders/presentation/controllers/sales_orders_controller.dart';

class _MockFrappeApiClient extends Mock implements FrappeApiClient {}

void main() {
  late _MockFrappeApiClient apiClient;
  late SalesOrdersController controller;

  setUpAll(() {
    registerFallbackValue(<String, dynamic>{});
  });

  setUp(() {
    apiClient = _MockFrappeApiClient();
    controller = SalesOrdersController(apiClient);
  });

  Response<dynamic> buildRawResponse({String path = '/'}) {
    return Response<dynamic>(
      requestOptions: RequestOptions(path: path),
      data: const <String, dynamic>{},
      statusCode: 200,
    );
  }

  DioException buildServerError({
    String path = '/',
    int statusCode = 500,
    dynamic data,
  }) {
    return DioException(
      requestOptions: RequestOptions(path: path),
      response: Response<dynamic>(
        requestOptions: RequestOptions(path: path),
        statusCode: statusCode,
        data: data,
      ),
      type: DioExceptionType.badResponse,
    );
  }

  group('SalesOrdersController.createSalesOrderWithResult', () {
    test('posts expected payload and returns order id', () async {
      Map<String, dynamic>? capturedPayload;
      when(
        () => apiClient.post(
          ApiConstants.salesOrderPath,
          data: any(named: 'data'),
        ),
      ).thenAnswer((Invocation invocation) async {
        capturedPayload = Map<String, dynamic>.from(
          invocation.namedArguments[#data] as Map<String, dynamic>,
        );
        return <String, dynamic>{
          'data': <String, dynamic>{'name': 'SAL-ORD-2026-0001'},
        };
      });

      final SaleOrderCreateResult result = await controller
          .createSalesOrderWithResult(
            customer: 'Walk In',
            transactionDate: '2026-04-29',
            deliveryDate: '2026-04-29',
            company: 'BCN Trading',
            currency: 'MMK',
            priceList: 'Retail Selling',
            sourceWarehouse: 'Stores - BT',
            referenceCode: 'REF-001',
            note: 'Please deliver before noon.',
            lines: const <SaleOrderLineInput>[
              SaleOrderLineInput(
                itemCode: 'ITEM-001',
                qty: 2,
                uom: 'Card',
                conversionFactor: 12,
                rate: 1750,
                warehouse: 'Stores - BT',
                batchNo: 'BATCH-1',
                serialNo: 'SN-001',
                expiryDate: '2028-03-23',
              ),
            ],
          );

      expect(result.isSuccess, isTrue);
      expect(result.orderId, 'SAL-ORD-2026-0001');
      expect(capturedPayload, isNotNull);
      expect(capturedPayload!['customer'], 'Walk In');
      expect(capturedPayload!['transaction_date'], '2026-04-29');
      expect(capturedPayload!['delivery_date'], '2026-04-29');
      expect(capturedPayload!['company'], 'BCN Trading');
      expect(capturedPayload!['currency'], 'MMK');
      expect(capturedPayload!['selling_price_list'], 'Retail Selling');
      expect(capturedPayload!['order_type'], 'Sales');
      expect(capturedPayload!['set_warehouse'], 'Stores - BT');
      expect(capturedPayload!['po_no'], 'REF-001');
      expect(capturedPayload!['note'], 'Please deliver before noon.');
      expect(capturedPayload!['items'], <Map<String, dynamic>>[
        <String, dynamic>{
          'item_code': 'ITEM-001',
          'qty': 2.0,
          'uom': 'Card',
          'conversion_factor': 12.0,
          'rate': 1750.0,
          'warehouse': 'Stores - BT',
          'delivery_date': '2026-04-29',
          'batch_no': 'BATCH-1',
          'serial_no': 'SN-001',
          'expiry_date': '2028-03-23',
        },
      ]);
    });

    test(
      'maps generic server failure to validation fallback message',
      () async {
        when(
          () => apiClient.post(
            ApiConstants.salesOrderPath,
            data: any(named: 'data'),
          ),
        ).thenThrow(buildServerError(path: ApiConstants.salesOrderPath));

        final SaleOrderCreateResult result = await controller
            .createSalesOrderWithResult(
              customer: 'Walk In',
              transactionDate: '2026-04-29',
              company: 'BCN Trading',
              currency: 'MMK',
              priceList: 'Retail Selling',
              sourceWarehouse: 'Stores - BT',
              lines: const <SaleOrderLineInput>[
                SaleOrderLineInput(
                  itemCode: 'ITEM-001',
                  qty: 1,
                  uom: 'Nos',
                  conversionFactor: 1,
                ),
              ],
            );

        expect(result.isSuccess, isFalse);
        expect(result.failure, isA<ValidationFailure>());
        expect(
          result.failure!.message,
          contains('ERPNext rejected Sales Order'),
        );
      },
    );
  });

  group('SalesOrdersController.submitSalesOrder', () {
    test('runs submit action on the Sales Order resource path', () async {
      when(
        () => apiClient.postRaw(
          '${ApiConstants.salesOrderPath}/SAL-ORD-2026-0001',
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async => buildRawResponse(
          path: '${ApiConstants.salesOrderPath}/SAL-ORD-2026-0001',
        ),
      );

      final Failure? failure = await controller.submitSalesOrder(
        'SAL-ORD-2026-0001',
      );

      expect(failure, isNull);
      verify(
        () => apiClient.postRaw(
          '${ApiConstants.salesOrderPath}/SAL-ORD-2026-0001',
          data: <String, dynamic>{'run_method': 'submit'},
        ),
      ).called(1);
    });
  });
}
