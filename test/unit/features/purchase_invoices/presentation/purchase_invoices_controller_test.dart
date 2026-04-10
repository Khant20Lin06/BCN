import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:frappe_mobile_item_app/core/constants/api_constants.dart';
import 'package:frappe_mobile_item_app/core/error/failure.dart';
import 'package:frappe_mobile_item_app/core/network/frappe_api_client.dart';
import 'package:frappe_mobile_item_app/features/purchase_invoices/presentation/controllers/purchase_invoices_controller.dart';

class _MockFrappeApiClient extends Mock implements FrappeApiClient {}

void main() {
  late _MockFrappeApiClient apiClient;
  late PurchaseInvoicesController controller;

  setUpAll(() {
    registerFallbackValue(<String, dynamic>{});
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

  setUp(() {
    PurchaseInvoicesController.clearRuntimeCache();
    apiClient = _MockFrappeApiClient();
    controller = PurchaseInvoicesController(apiClient);

    when(
      () => apiClient.get(
        ApiConstants.purchaseInvoicePath,
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenAnswer((_) async => <String, dynamic>{'data': <dynamic>[]});
  });

  group('PurchaseInvoicesController.loadPurchaseInvoices', () {
    test(
      'omits status from server filters and falls back to local status search',
      () async {
        int callCount = 0;

        when(
          () => apiClient.get(
            ApiConstants.purchaseInvoicePath,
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
            expect(orFilters, contains('"supplier"'));
            expect(orFilters, contains('"company"'));
            expect(orFilters, isNot(contains('"status"')));
            return <String, dynamic>{'data': <dynamic>[]};
          }

          expect(params.containsKey('or_filters'), isFalse);
          return <String, dynamic>{
            'data': <Map<String, dynamic>>[
              <String, dynamic>{
                'name': 'ACC-PINV-2026-0100',
                'supplier': 'BT Supplier',
                'company': 'BCN Trading',
                'docstatus': 1,
                'status': 'Paid',
                'grand_total': 12000,
                'is_paid': 1,
              },
            ],
          };
        });

        controller.onSearchChanged('Paid');
        await Future<void>.delayed(const Duration(milliseconds: 450));

        expect(callCount, 2);
        expect(controller.state.purchaseInvoices, hasLength(1));
        expect(
          controller.state.purchaseInvoices.single.id,
          'ACC-PINV-2026-0100',
        );
        expect(
          controller.state.purchaseInvoices.single.statusLabel,
          'Paid',
        );
      },
    );

    test('maps outstanding amount and enables payment action for overdue invoices', () async {
      when(
        () => apiClient.get(
          ApiConstants.purchaseInvoicePath,
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => <String, dynamic>{
            'data': <Map<String, dynamic>>[
              <String, dynamic>{
                'name': 'ACC-PINV-2026-0111',
                'supplier': 'BT Supplier',
                'company': 'BCN Trading',
                'docstatus': 1,
                'status': 'Overdue',
                'grand_total': 15000,
                'paid_amount': 5000,
                'outstanding_amount': 10000,
                'is_paid': 0,
              },
            ],
          });

      await controller.loadPurchaseInvoices();

      expect(controller.state.purchaseInvoices, hasLength(1));
      final invoice = controller.state.purchaseInvoices.single;
      expect(invoice.resolvedOutstandingAmount, 10000);
      expect(invoice.canPayNow, isTrue);
    });
  });

  group('PurchaseInvoicesController.findItemOptionByBarcode', () {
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
            fail(
              'Purchase barcode lookup should not touch Item Barcode resource.',
            );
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
              reason:
                  'Exact purchase barcode lookup must not request blocked barcode fields.',
            );
            expect(filters, contains('"is_purchase_item"'));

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
                    'valuation_rate': 2800,
                  },
                ],
              };
            }
          }

          throw StateError('Unexpected GET path: $path');
        });

        final PurchaseInvoiceItemOption? option = await controller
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

  group('PurchaseInvoicesController purchase rate fallback', () {
    test('fetchSuggestedRate prefers valuation rate over standard rate', () async {
      when(
        () => apiClient.get(
          ApiConstants.itemPricePath,
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenThrow(Exception('No buying item price'));

      when(
        () => apiClient.get(
          ApiConstants.itemPath,
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => <String, dynamic>{
            'data': <Map<String, dynamic>>[
              <String, dynamic>{
                'name': 'ITEM-001',
                'item_code': 'ITEM-001',
                'valuation_rate': 3200,
                'standard_rate': 4500,
              },
            ],
          });

      final double? rate = await controller.fetchSuggestedRate('ITEM-001');

      expect(rate, 3200);
    });

    test('fetchItemRateMap prefers valuation rate over standard rate', () async {
      when(
        () => apiClient.get(
          ApiConstants.itemPricePath,
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenThrow(Exception('No buying item price'));

      when(
        () => apiClient.get(
          ApiConstants.itemPath,
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => <String, dynamic>{
            'data': <Map<String, dynamic>>[
              <String, dynamic>{
                'name': 'ITEM-001',
                'item_code': 'ITEM-001',
                'valuation_rate': 3200,
                'standard_rate': 4500,
              },
            ],
          });

      final Map<String, Map<String, double>> rates = await controller
          .fetchItemRateMap(itemCodes: <String>['ITEM-001']);

      expect(rates['ITEM-001'], isNotNull);
      expect(rates['ITEM-001']![''], 3200);
    });
  });

  group('PurchaseInvoicesController.ensureBatchesExistForLines', () {
    test('creates missing batches with item id and expiry date before checkout', () async {
      final List<Map<String, dynamic>> postedBatches = <Map<String, dynamic>>[];

      when(
        () => apiClient.get(
          ApiConstants.batchPath,
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((Invocation invocation) async {
        final Map<String, dynamic> params = Map<String, dynamic>.from(
          invocation.namedArguments[#queryParameters] as Map<String, dynamic>,
        );
        expect(params['fields'] as String, contains('"batch_id"'));
        expect(params['filters'] as String, contains('BATCH-NEW-01'));
        return <String, dynamic>{'data': <dynamic>[]};
      });

      when(
        () => apiClient.post(
          ApiConstants.batchPath,
          data: any(named: 'data'),
        ),
      ).thenAnswer((Invocation invocation) async {
        postedBatches.add(
          Map<String, dynamic>.from(
            invocation.namedArguments[#data] as Map<String, dynamic>,
          ),
        );
        return <String, dynamic>{
          'data': <String, dynamic>{'name': 'BATCH-NEW-01'},
        };
      });

      final result = await controller.ensureBatchesExistForLines(
        const <PurchaseInvoiceLineInput>[
          PurchaseInvoiceLineInput(
            itemId: 'STO-ITEM-2026-04031',
            itemCode: 'IT - 677',
            qty: 1,
            uom: 'Nos',
            conversionFactor: 1,
            batchNo: 'BATCH-NEW-01',
            expiryDate: '2026-05-01',
          ),
        ],
      );

      expect(result, isNull);
      expect(postedBatches, hasLength(1));
      expect(postedBatches.single['batch_id'], 'BATCH-NEW-01');
      expect(postedBatches.single['item'], 'STO-ITEM-2026-04031');
      expect(postedBatches.single['expiry_date'], '2026-05-01');
    });

    test('retries batch creation with item code when the item id cannot have batch', () async {
      final List<Map<String, dynamic>> postedBatches = <Map<String, dynamic>>[];

      when(
        () => apiClient.get(
          ApiConstants.batchPath,
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => <String, dynamic>{'data': <dynamic>[]});

      when(
        () => apiClient.post(
          ApiConstants.batchPath,
          data: any(named: 'data'),
        ),
      ).thenAnswer((Invocation invocation) async {
        final Map<String, dynamic> payload = Map<String, dynamic>.from(
          invocation.namedArguments[#data] as Map<String, dynamic>,
        );
        postedBatches.add(payload);
        if (payload['item'] == 'STO-ITEM-2026-04031') {
          throw const ValidationFailure(
            message: 'The selected item cannot have Batch',
          );
        }
        return <String, dynamic>{
          'data': <String, dynamic>{'name': 'BATCH-NEW-01'},
        };
      });

      final result = await controller.ensureBatchesExistForLines(
        const <PurchaseInvoiceLineInput>[
          PurchaseInvoiceLineInput(
            itemId: 'STO-ITEM-2026-04031',
            itemCode: 'IT - 677',
            qty: 1,
            uom: 'Nos',
            conversionFactor: 1,
            batchNo: 'BATCH-NEW-01',
          ),
        ],
      );

      expect(result, isNull);
      expect(postedBatches, hasLength(2));
      expect(postedBatches.first['item'], 'STO-ITEM-2026-04031');
      expect(postedBatches.last['item'], 'IT - 677');
    });

    test('skips batch creation when the batch already exists', () async {
      when(
        () => apiClient.get(
          ApiConstants.batchPath,
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer(
        (_) async => <String, dynamic>{
          'data': <Map<String, dynamic>>[
            <String, dynamic>{
              'name': 'BATCH-EXISTING-01',
              'batch_id': 'BATCH-EXISTING-01',
            },
          ],
        },
      );

      final result = await controller.ensureBatchesExistForLines(
        const <PurchaseInvoiceLineInput>[
          PurchaseInvoiceLineInput(
            itemId: 'STO-ITEM-2026-04031',
            itemCode: 'IT - 677',
            qty: 1,
            uom: 'Nos',
            conversionFactor: 1,
            batchNo: 'BATCH-EXISTING-01',
          ),
        ],
      );

      expect(result, isNull);
      verifyNever(
        () => apiClient.post(
          ApiConstants.batchPath,
          data: any(named: 'data'),
        ),
      );
    });
  });

  group('PurchaseInvoicesController.fetchValidBatchOptions', () {
    test('includes recent server batches so they can appear as old batch options later', () async {
      when(
        () => apiClient.get(
          '/api/method/frappe.desk.search.search_link',
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => <String, dynamic>{'message': <dynamic>[]});

      when(
        () => apiClient.get(
          ApiConstants.batchPath,
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((Invocation invocation) async {
        final Map<String, dynamic> params = Map<String, dynamic>.from(
          invocation.namedArguments[#queryParameters] as Map<String, dynamic>,
        );
        final String fields = params['fields'] as String? ?? '';
        if (fields.contains('"item"')) {
          return <String, dynamic>{
            'data': <Map<String, dynamic>>[
              <String, dynamic>{
                'name': 'BATCH-OLD-01',
                'batch_id': 'BATCH-OLD-01',
                'expiry_date': '2026-06-01',
                'item': 'STO-ITEM-2026-04031',
              },
            ],
          };
        }
        return <String, dynamic>{'data': <dynamic>[]};
      });

      final options = await controller.fetchValidBatchOptions(
        itemCode: 'IT - 677',
        itemId: 'STO-ITEM-2026-04031',
        warehouse: 'Stores - BT',
        postingDate: '2026-04-03',
        qty: 1,
      );

      expect(options, hasLength(1));
      expect(options.single.batchNo, 'BATCH-OLD-01');
      expect(options.single.expiryDate, DateTime(2026, 6, 1));
    });
  });

  group('PurchaseInvoicesController.payPurchaseInvoice', () {
    test('posts custom payment payload and returns payment entry metadata', () async {
      Map<String, dynamic>? capturedPayload;

      when(
        () => apiClient.post(
          ApiConstants.bcnPurchaseInvoicePayPath,
          data: any(named: 'data'),
        ),
      ).thenAnswer((Invocation invocation) async {
        capturedPayload = Map<String, dynamic>.from(
          invocation.namedArguments[#data] as Map<String, dynamic>,
        );
        return <String, dynamic>{
          'message': <String, dynamic>{
            'payment_entry': 'ACC-PAY-2026-0001',
            'message': 'Payment created successfully.',
          },
        };
      });

      final result = await controller.payPurchaseInvoice(
        purchaseInvoiceId: 'ACC-PINV-2026-0001',
        postingDate: '2026-04-10',
        paymentMode: 'Cash',
        cashBankAccount: 'Cash - BT',
        paidAmount: 125000,
      );

      expect(result.isSuccess, isTrue);
      expect(result.paymentEntryId, 'ACC-PAY-2026-0001');
      expect(result.message, 'Payment created successfully.');
      expect(
        capturedPayload,
        <String, dynamic>{
          'purchase_invoice': 'ACC-PINV-2026-0001',
          'posting_date': '2026-04-10',
          'mode_of_payment': 'Cash',
          'cash_bank_account': 'Cash - BT',
          'paid_amount': 125000,
        },
      );

      verify(
        () => apiClient.get(
          ApiConstants.purchaseInvoicePath,
          queryParameters: any(named: 'queryParameters'),
        ),
      ).called(greaterThanOrEqualTo(1));
    });

    test(
      'falls back to Payment Entry resource when custom payment method is missing',
      () async {
        when(
          () => apiClient.post(
            ApiConstants.bcnPurchaseInvoicePayPath,
            data: any(named: 'data'),
          ),
        ).thenThrow(
          buildServerError(
            path: ApiConstants.bcnPurchaseInvoicePayPath,
            statusCode: 417,
            data: <String, dynamic>{
              'exc_type': 'ValidationError',
              'exception':
                  'Failed to get method for command bcn_purchase_invoice_pay with "bcn_purchase_invoice_pay"',
            },
          ),
        );

        when(
          () => apiClient.get(
            '${ApiConstants.purchaseInvoicePath}/ACC-PINV-2026-0002',
          ),
        ).thenAnswer((_) async => <String, dynamic>{
              'data': <String, dynamic>{
                'name': 'ACC-PINV-2026-0002',
                'supplier': 'Asia Supplier',
                'supplier_name': 'Asia Supplier',
                'company': 'BCN Trading',
                'credit_to': 'Creditors - BT',
                'due_date': '2026-04-10',
                'grand_total': 320000,
                'outstanding_amount': 320000,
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
            'data': <String, dynamic>{'name': 'ACC-PAY-2026-0002'},
          };
        });

        when(
          () => apiClient.postRaw(
            '${ApiConstants.paymentEntryPath}/ACC-PAY-2026-0002',
            data: any(named: 'data'),
          ),
        ).thenAnswer(
          (_) async => buildRawResponse(
            path: '${ApiConstants.paymentEntryPath}/ACC-PAY-2026-0002',
          ),
        );

        when(
          () => apiClient.get(
            '${ApiConstants.paymentEntryPath}/ACC-PAY-2026-0002',
          ),
        ).thenAnswer((_) async => <String, dynamic>{
              'data': <String, dynamic>{
                'name': 'ACC-PAY-2026-0002',
                'docstatus': 1,
              },
            });

        final result = await controller.payPurchaseInvoice(
          purchaseInvoiceId: 'ACC-PINV-2026-0002',
          postingDate: '2026-04-10',
          paymentMode: 'Cash',
          cashBankAccount: 'Cash - BT',
          paidAmount: 320000,
        );

        expect(result.isSuccess, isTrue);
        expect(result.paymentEntryId, 'ACC-PAY-2026-0002');
        expect(
          capturedPaymentEntryPayload?['payment_type'],
          'Pay',
        );
        expect(
          capturedPaymentEntryPayload?['party'],
          'Asia Supplier',
        );
        expect(
          capturedPaymentEntryPayload?['paid_from'],
          'Cash - BT',
        );
        expect(
          capturedPaymentEntryPayload?['paid_to'],
          'Creditors - BT',
        );
        expect(
          capturedPaymentEntryPayload?['references'],
          <Map<String, dynamic>>[
            <String, dynamic>{
              'reference_doctype': 'Purchase Invoice',
              'reference_name': 'ACC-PINV-2026-0002',
              'due_date': '2026-04-10',
              'total_amount': 320000.0,
              'outstanding_amount': 320000.0,
              'allocated_amount': 320000.0,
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
            '${ApiConstants.paymentEntryPath}/ACC-PAY-2026-0002',
            data: <String, dynamic>{'run_method': 'submit'},
          ),
        ).called(1);
      },
    );
  });
}
