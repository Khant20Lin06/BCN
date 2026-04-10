import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:talker_flutter/talker_flutter.dart';

import 'package:frappe_mobile_item_app/core/constants/api_constants.dart';
import 'package:frappe_mobile_item_app/core/error/failure.dart';
import 'package:frappe_mobile_item_app/core/network/frappe_api_client.dart';
import 'package:frappe_mobile_item_app/features/sales_invoices/presentation/controllers/sales_invoices_controller.dart';

class _MockFrappeApiClient extends Mock implements FrappeApiClient {}

void main() {
  late _MockFrappeApiClient apiClient;
  late SalesInvoicesController controller;

  setUpAll(() {
    registerFallbackValue(<String, dynamic>{});
  });

  setUp(() {
    SalesInvoicesController.clearRuntimeCache();
    apiClient = _MockFrappeApiClient();
    controller = SalesInvoicesController(apiClient, logger: Talker());

    when(
      () => apiClient.get(
        ApiConstants.salesInvoicePath,
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenAnswer((_) async => <String, dynamic>{'data': <dynamic>[]});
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

  group('SalesInvoicesController.fetchModeOfPaymentOptions', () {
    test('falls back to unfiltered list and caches the result', () async {
      int modeOfPaymentCalls = 0;

      when(
        () => apiClient.get(
          ApiConstants.modeOfPaymentPath,
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((Invocation invocation) async {
        modeOfPaymentCalls += 1;
        final Map<String, dynamic> params =
            invocation.namedArguments[#queryParameters] as Map<String, dynamic>;
        if (params.containsKey('filters')) {
          throw buildServerError(path: ApiConstants.modeOfPaymentPath);
        }
        return <String, dynamic>{
          'data': <Map<String, dynamic>>[
            <String, dynamic>{'name': 'Cash'},
            <String, dynamic>{'name': 'KBZ Pay'},
          ],
        };
      });

      final first = await controller.fetchModeOfPaymentOptions();
      final second = await controller.fetchModeOfPaymentOptions();

      expect(first, <String>['Cash', 'KBZ Pay']);
      expect(second, <String>['Cash', 'KBZ Pay']);
      expect(modeOfPaymentCalls, 2);
    });
  });

  group('SalesInvoicesController.loadSalesInvoices', () {
    test(
      'omits status from server filters and falls back to local status search',
      () async {
        int callCount = 0;

        when(
          () => apiClient.get(
            ApiConstants.salesInvoicePath,
            queryParameters: any(named: 'queryParameters'),
          ),
        ).thenAnswer((Invocation invocation) async {
          callCount += 1;
          final Map<String, dynamic> params = Map<String, dynamic>.from(
            invocation.namedArguments[#queryParameters] as Map<String, dynamic>,
          );

          if (callCount == 1) {
            final String orFilters = params['or_filters'] as String;
            expect(orFilters, contains('"name"'));
            expect(orFilters, contains('"customer"'));
            expect(orFilters, isNot(contains('"status"')));
            return <String, dynamic>{'data': <dynamic>[]};
          }

          expect(params.containsKey('or_filters'), isFalse);
          return <String, dynamic>{
            'data': <Map<String, dynamic>>[
              <String, dynamic>{
                'name': 'ACC-SINV-2026-0200',
                'customer': 'Walk In',
                'docstatus': 1,
                'status': 'Paid',
                'grand_total': 3500,
              },
            ],
          };
        });

        controller.onSearchChanged('Paid');
        await Future<void>.delayed(const Duration(milliseconds: 450));

        expect(callCount, 2);
        expect(controller.state.salesInvoices, hasLength(1));
        expect(controller.state.salesInvoices.single.id, 'ACC-SINV-2026-0200');
        expect(controller.state.salesInvoices.single.status, 'Paid');
      },
    );

    test(
      'retries sales invoice list query without blocked fields when site rejects them',
      () async {
        int callCount = 0;

        when(
          () => apiClient.get(
            ApiConstants.salesInvoicePath,
            queryParameters: any(named: 'queryParameters'),
          ),
        ).thenAnswer((Invocation invocation) async {
          callCount += 1;
          final Map<String, dynamic> params = Map<String, dynamic>.from(
            invocation.namedArguments[#queryParameters] as Map<String, dynamic>,
          );
          final String fields = params['fields'] as String;

          if (callCount == 1) {
            expect(fields, contains('"mode_of_payment"'));
            throw buildServerError(
              path: ApiConstants.salesInvoicePath,
              statusCode: 417,
              data: const <String, dynamic>{
                'exception': 'Field not permitted in query: mode_of_payment',
              },
            );
          }

          expect(fields, isNot(contains('"mode_of_payment"')));
          return <String, dynamic>{
            'data': <Map<String, dynamic>>[
              <String, dynamic>{
                'name': 'ACC-SINV-2026-0210',
                'customer': 'Walk In',
                'docstatus': 1,
                'status': 'Submitted',
                'grand_total': 3500,
              },
            ],
          };
        });

        await controller.loadSalesInvoices();

        expect(callCount, 2);
        expect(controller.state.salesInvoices, hasLength(1));
        expect(controller.state.salesInvoices.single.id, 'ACC-SINV-2026-0210');
      },
    );
  });

  group('SalesInvoicesController.findItemOptionByBarcode', () {
    test(
      'uses website-style search_link resolution without Item Barcode or blocked barcode fields',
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

          if (path == '/api/resource/Item Barcode') {
            fail('Sales barcode lookup should not touch Item Barcode resource.');
          }

          if (path == '/api/method/frappe.desk.search.search_link') {
            expect(
              queryParameters['query'],
              'erpnext.controllers.queries.item_query',
            );
            return <String, dynamic>{
              'message': <Map<String, dynamic>>[
                <String, dynamic>{
                  'value': 'IT-677',
                  'item_code': 'IT-677',
                  'description': 'Wireless mouse',
                },
              ],
            };
          }

          if (path == ApiConstants.itemPath) {
            final String fields = queryParameters['fields'] as String? ?? '';
            final String filters = queryParameters['filters'] as String? ?? '';
            expect(
              fields.contains('"barcode"'),
              isFalse,
              reason: 'Exact sales barcode lookup must not request blocked barcode fields.',
            );
            expect(filters, contains('"is_sales_item"'));

            if (filters.contains('IT-677')) {
              return <String, dynamic>{
                'data': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'name': 'ITEM-WM-001',
                    'item_code': 'IT-677',
                  },
                ],
              };
            }

            if (filters.contains('ITEM-WM-001')) {
              return <String, dynamic>{
                'data': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'name': 'ITEM-WM-001',
                    'item_code': 'IT-677',
                    'item_name': 'Wireless mouse',
                    'item_group': 'Products',
                    'stock_uom': 'Nos',
                    'image': '/files/wireless-mouse.png',
                    'standard_rate': 3500,
                  },
                ],
              };
            }
          }

          throw StateError('Unexpected GET path: $path');
        });

        final SalesInvoiceItemOption? option = await controller
            .findItemOptionByBarcode('4897022620240');

        expect(option, isNotNull);
        expect(option!.value, 'IT-677');
        expect(option.label, 'IT-677 - Wireless mouse');
        expect(option.stockUom, 'Nos');
        verifyNever(
          () => apiClient.get(
            '/api/resource/Item Barcode',
            queryParameters: any(named: 'queryParameters'),
          ),
        );
      },
    );
  });

  group('SalesInvoicesController.createSalesInvoiceWithResult', () {
    test('posts POS payload with payments, warehouse, and line metadata', () async {
      Map<String, dynamic>? capturedPayload;

      when(
        () => apiClient.post(
          ApiConstants.salesInvoicePath,
          data: any(named: 'data'),
        ),
      ).thenAnswer((Invocation invocation) async {
        capturedPayload =
            invocation.namedArguments[#data] as Map<String, dynamic>;
        return <String, dynamic>{
          'data': <String, dynamic>{'name': 'ACC-SINV-2026-0042'},
        };
      });

      final result = await controller.createSalesInvoiceWithResult(
        isReturn: false,
        customer: 'Walk In',
        postingDate: '2026-03-28',
        currency: 'MMK',
        priceList: 'Standard Selling',
        sourceWarehouse: 'Stores - BT',
        updateStock: true,
        isPos: true,
        paymentMode: 'Cash',
        paymentAmount: 3500,
        customerEmail: 'walkin@example.com',
        customerPhoneNumber: '09123456789',
        lines: const <SalesInvoiceLineInput>[
          SalesInvoiceLineInput(
            itemCode: 'ITEM-001',
            qty: 2,
            uom: 'Card',
            conversionFactor: 12,
            rate: 1750,
            warehouse: 'Stores - BT',
            batchNo: 'A8FBDF5',
            serialNo: 'SN-001',
            expiryDate: '2028-03-23',
          ),
        ],
      );

      expect(result.isSuccess, isTrue);
      expect(result.invoiceId, 'ACC-SINV-2026-0042');
      expect(capturedPayload, isNotNull);
      expect(capturedPayload!['customer'], 'Walk In');
      expect(capturedPayload!['posting_date'], '2026-03-28');
      expect(capturedPayload!['due_date'], '2026-03-28');
      expect(capturedPayload!['set_warehouse'], 'Stores - BT');
      expect(capturedPayload!['contact_email'], 'walkin@example.com');
      expect(capturedPayload!['contact_mobile'], '09123456789');
      expect(capturedPayload!['is_pos'], 1);
      expect(capturedPayload!['update_stock'], 1);
      expect(
        capturedPayload!['payments'],
        <Map<String, dynamic>>[
          <String, dynamic>{'mode_of_payment': 'Cash', 'amount': 3500.0},
        ],
      );
      expect(
        capturedPayload!['items'],
        <Map<String, dynamic>>[
          <String, dynamic>{
            'item_code': 'ITEM-001',
            'qty': 2.0,
            'uom': 'Card',
            'conversion_factor': 12.0,
            'rate': 1750.0,
            'warehouse': 'Stores - BT',
            'batch_no': 'A8FBDF5',
            'serial_no': 'SN-001',
            'expiry_date': '2028-03-23',
          },
        ],
      );
      verify(
        () => apiClient.get(
          ApiConstants.salesInvoicePath,
          queryParameters: any(named: 'queryParameters'),
        ),
      ).called(1);
    });

    test('falls back to provided sales invoice id when response has no document name', () async {
      when(
        () => apiClient.post(
          ApiConstants.salesInvoicePath,
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async => <String, dynamic>{
          'data': <String, dynamic>{},
        },
      );

      final result = await controller.createSalesInvoiceWithResult(
        salesInvoiceId: 'ACC-SINV-2026-0050',
        isReturn: false,
        customer: 'Walk In',
        postingDate: '2026-03-28',
        currency: 'MMK',
        priceList: 'Standard Selling',
        sourceWarehouse: 'Stores - BT',
        updateStock: true,
        isPos: false,
        lines: const <SalesInvoiceLineInput>[
          SalesInvoiceLineInput(
            itemCode: 'ITEM-001',
            qty: 1,
            uom: 'Nos',
            conversionFactor: 1,
          ),
        ],
      );

      expect(result.isSuccess, isTrue);
      expect(result.invoiceId, 'ACC-SINV-2026-0050');
    });

    test('maps generic server failure to validation fallback message', () async {
      when(
        () => apiClient.post(
          ApiConstants.salesInvoicePath,
          data: any(named: 'data'),
        ),
      ).thenThrow(buildServerError(path: ApiConstants.salesInvoicePath));

      final result = await controller.createSalesInvoiceWithResult(
        isReturn: false,
        customer: 'Walk In',
        postingDate: '2026-03-28',
        currency: 'MMK',
        priceList: 'Standard Selling',
        sourceWarehouse: 'Stores - BT',
        updateStock: true,
        isPos: true,
        paymentMode: 'Cash',
        paymentAmount: 3500,
        lines: const <SalesInvoiceLineInput>[
          SalesInvoiceLineInput(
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
        contains('ERPNext rejected Sales Invoice'),
      );
    });
  });

  group('SalesInvoicesController.paySalesInvoice', () {
    test('creates and submits Payment Entry for sales invoice payment', () async {
      when(
        () => apiClient.get(
          '${ApiConstants.salesInvoicePath}/ACC-SINV-2026-0002',
        ),
      ).thenAnswer((_) async => <String, dynamic>{
            'data': <String, dynamic>{
              'name': 'ACC-SINV-2026-0002',
              'customer': 'Walk In',
              'customer_name': 'Walk In Customer',
              'company': 'BCN Trading',
              'debit_to': 'Debtors - BT',
              'due_date': '2026-04-10',
              'grand_total': 450000,
              'outstanding_amount': 450000,
            },
          });

      Map<String, dynamic>? capturedPaymentEntryPayload;
      when(
        () => apiClient.post(
          ApiConstants.paymentEntryPath,
          data: any(named: 'data'),
        ),
      ).thenAnswer((Invocation invocation) async {
        capturedPaymentEntryPayload = Map<String, dynamic>.from(
          invocation.namedArguments[#data] as Map<String, dynamic>,
        );
        return <String, dynamic>{
          'data': <String, dynamic>{'name': 'ACC-PAY-2026-0091'},
        };
      });

      when(
        () => apiClient.postRaw(
          '${ApiConstants.paymentEntryPath}/ACC-PAY-2026-0091',
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async => buildRawResponse(
          path: '${ApiConstants.paymentEntryPath}/ACC-PAY-2026-0091',
        ),
      );

      when(
        () => apiClient.get(
          '${ApiConstants.paymentEntryPath}/ACC-PAY-2026-0091',
        ),
      ).thenAnswer((_) async => <String, dynamic>{
            'data': <String, dynamic>{
              'name': 'ACC-PAY-2026-0091',
              'docstatus': 1,
            },
          });

      final SalesInvoicePaymentResult result = await controller.paySalesInvoice(
        salesInvoiceId: 'ACC-SINV-2026-0002',
        postingDate: '2026-04-10',
        paymentMode: 'Cash',
        cashBankAccount: 'Cash - BT',
        paidAmount: 450000,
      );

      expect(result.isSuccess, isTrue);
      expect(result.paymentEntryId, 'ACC-PAY-2026-0091');
      expect(result.message, 'Payment ACC-PAY-2026-0091 recorded successfully.');
      expect(capturedPaymentEntryPayload?['payment_type'], 'Receive');
      expect(capturedPaymentEntryPayload?['party_type'], 'Customer');
      expect(capturedPaymentEntryPayload?['party'], 'Walk In');
      expect(capturedPaymentEntryPayload?['paid_from'], 'Debtors - BT');
      expect(capturedPaymentEntryPayload?['paid_to'], 'Cash - BT');
      expect(
        capturedPaymentEntryPayload?['references'],
        <Map<String, dynamic>>[
          <String, dynamic>{
            'reference_doctype': 'Sales Invoice',
            'reference_name': 'ACC-SINV-2026-0002',
            'due_date': '2026-04-10',
            'total_amount': 450000.0,
            'outstanding_amount': 450000.0,
            'allocated_amount': 450000.0,
          },
        ],
      );

      verify(
        () => apiClient.post(
          ApiConstants.paymentEntryPath,
          data: any(named: 'data'),
        ),
      ).called(1);
      verify(
        () => apiClient.postRaw(
          '${ApiConstants.paymentEntryPath}/ACC-PAY-2026-0091',
          data: <String, dynamic>{'run_method': 'submit'},
        ),
      ).called(1);
    });
  });

  group('SalesInvoicesController.submitSalesInvoice', () {
    test('submits via resource action and refreshes list on success', () async {
      when(
        () => apiClient.postRaw(
          '${ApiConstants.salesInvoicePath}/ACC-SINV-2026-0099',
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async => buildRawResponse(
          path: '${ApiConstants.salesInvoicePath}/ACC-SINV-2026-0099',
        ),
      );

      final failure = await controller.submitSalesInvoice(
        'ACC-SINV-2026-0099',
      );

      expect(failure, isNull);
      verify(
        () => apiClient.postRaw(
          '${ApiConstants.salesInvoicePath}/ACC-SINV-2026-0099',
          data: <String, dynamic>{'run_method': 'submit'},
        ),
      ).called(1);
      verify(
        () => apiClient.get(
          ApiConstants.salesInvoicePath,
          queryParameters: any(named: 'queryParameters'),
        ),
      ).called(1);
    });

    test('maps generic server failure to submit fallback message', () async {
      when(
        () => apiClient.postRaw(
          '${ApiConstants.salesInvoicePath}/ACC-SINV-2026-0100',
          data: any(named: 'data'),
        ),
      ).thenThrow(
        buildServerError(
          path: '${ApiConstants.salesInvoicePath}/ACC-SINV-2026-0100',
        ),
      );

      final failure = await controller.submitSalesInvoice(
        'ACC-SINV-2026-0100',
      );

      expect(failure, isA<ValidationFailure>());
      expect(
        failure!.message,
        contains('ERPNext could not submit this Sales Invoice'),
      );
    });
  });

  group('SalesInvoicesController.validateStockAvailability', () {
    test('returns invalid result with aggregated qty and item label', () async {
      when(
        () => apiClient.get(
          ApiConstants.itemPath,
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer(
        (_) async => <String, dynamic>{
          'data': <Map<String, dynamic>>[
            <String, dynamic>{
              'name': 'ITEM-001',
              'item_code': 'ITEM-001',
              'item_name': 'Wireless mouse',
              'is_stock_item': 1,
            },
          ],
        },
      );
      when(
        () => apiClient.get(
          ApiConstants.stockBalancePath,
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer(
        (_) async => <String, dynamic>{
          'data': <Map<String, dynamic>>[
            <String, dynamic>{'item_code': 'ITEM-001', 'actual_qty': 3},
          ],
        },
      );

      final result = await controller.validateStockAvailability(
        warehouse: 'Stores - BT',
        lines: const <SalesInvoiceLineInput>[
          SalesInvoiceLineInput(
            itemCode: 'ITEM-001',
            qty: 2,
            uom: 'Nos',
            conversionFactor: 1,
          ),
          SalesInvoiceLineInput(
            itemCode: 'ITEM-001',
            qty: 3,
            uom: 'Nos',
            conversionFactor: 1,
          ),
        ],
      );

      expect(result.isValid, isFalse);
      expect(result.message, contains('Wireless mouse'));
      expect(result.message, contains('Required: 5'));
      expect(result.message, contains('Available: 3'));
    });

    test('skips warehouse stock lookup for non-stock items', () async {
      when(
        () => apiClient.get(
          ApiConstants.itemPath,
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer(
        (_) async => <String, dynamic>{
          'data': <Map<String, dynamic>>[
            <String, dynamic>{
              'name': 'SERVICE-001',
              'item_code': 'SERVICE-001',
              'item_name': 'Installation Service',
              'is_stock_item': 0,
            },
          ],
        },
      );

      final result = await controller.validateStockAvailability(
        warehouse: 'Stores - BT',
        lines: const <SalesInvoiceLineInput>[
          SalesInvoiceLineInput(
            itemCode: 'SERVICE-001',
            qty: 1,
            uom: 'Nos',
            conversionFactor: 1,
          ),
        ],
      );

      expect(result.isValid, isTrue);
      verifyNever(
        () => apiClient.get(
          ApiConstants.stockBalancePath,
          queryParameters: any(named: 'queryParameters'),
        ),
      );
    });
  });
}
