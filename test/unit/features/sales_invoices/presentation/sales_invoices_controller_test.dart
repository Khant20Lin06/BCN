import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:talker_flutter/talker_flutter.dart';

import 'package:erpnext_mobile/core/constants/api_constants.dart';
import 'package:erpnext_mobile/core/error/failure.dart';
import 'package:erpnext_mobile/core/network/frappe_api_client.dart';
import 'package:erpnext_mobile/features/items/domain/entities/item_entity.dart';
import 'package:erpnext_mobile/features/pos/domain/entities/pos_cart_models.dart';
import 'package:erpnext_mobile/features/sales_invoices/presentation/controllers/sales_invoices_controller.dart';

import '../../../../test_helpers/pos_test_fixtures.dart';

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

  group('SalesInvoicesController.fetchCampaignOptions', () {
    test('fetches campaign names and caches them', () async {
      when(
        () => apiClient.get(
          '/api/resource/Campaign',
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer(
        (_) async => <String, dynamic>{
          'data': <Map<String, dynamic>>[
            <String, dynamic>{'name': 'Way Retail'},
            <String, dynamic>{'name': 'Summer Sale'},
          ],
        },
      );

      final List<String> first = await controller.fetchCampaignOptions();
      final List<String> second = await controller.fetchCampaignOptions();

      expect(first, <String>['Summer Sale', 'Way Retail']);
      expect(second, first);
      verify(
        () => apiClient.get(
          '/api/resource/Campaign',
          queryParameters: any(named: 'queryParameters'),
        ),
      ).called(1);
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
            fail(
              'Sales barcode lookup should not touch Item Barcode resource.',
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
                  'Exact sales barcode lookup must not request blocked barcode fields.',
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
    test(
      'posts POS payload with payments, warehouse, and line metadata',
      () async {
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
          campaign: 'Way Retail',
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
        expect(capturedPayload!['campaign'], 'Way Retail');
        expect(capturedPayload!['set_warehouse'], 'Stores - BT');
        expect(capturedPayload!['contact_email'], 'walkin@example.com');
        expect(capturedPayload!['contact_mobile'], '09123456789');
        expect(capturedPayload!['is_pos'], 1);
        expect(capturedPayload!['update_stock'], 1);
        expect(capturedPayload!['payments'], <Map<String, dynamic>>[
          <String, dynamic>{'mode_of_payment': 'Cash', 'amount': 3500.0},
        ]);
        expect(capturedPayload!['items'], <Map<String, dynamic>>[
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
        ]);
        verify(
          () => apiClient.get(
            ApiConstants.salesInvoicePath,
            queryParameters: any(named: 'queryParameters'),
          ),
        ).called(1);
      },
    );

    test(
      'falls back to provided sales invoice id when response has no document name',
      () async {
        when(
          () => apiClient.post(
            ApiConstants.salesInvoicePath,
            data: any(named: 'data'),
          ),
        ).thenAnswer(
          (_) async => <String, dynamic>{'data': <String, dynamic>{}},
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
      },
    );

    test(
      'maps generic server failure to validation fallback message',
      () async {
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
      },
    );
  });

  group('SalesInvoicesController.paySalesInvoice', () {
    test(
      'creates and submits Payment Entry for sales invoice payment',
      () async {
        when(
          () => apiClient.get(
            '${ApiConstants.salesInvoicePath}/ACC-SINV-2026-0002',
          ),
        ).thenAnswer(
          (_) async => <String, dynamic>{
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
          },
        );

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
        ).thenAnswer(
          (_) async => <String, dynamic>{
            'data': <String, dynamic>{
              'name': 'ACC-PAY-2026-0091',
              'docstatus': 1,
            },
          },
        );

        final SalesInvoicePaymentResult result = await controller
            .paySalesInvoice(
              salesInvoiceId: 'ACC-SINV-2026-0002',
              postingDate: '2026-04-10',
              paymentMode: 'Cash',
              cashBankAccount: 'Cash - BT',
              paidAmount: 450000,
            );

        expect(result.isSuccess, isTrue);
        expect(result.paymentEntryId, 'ACC-PAY-2026-0091');
        expect(
          result.message,
          'Payment ACC-PAY-2026-0091 recorded successfully.',
        );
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
      },
    );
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

      final failure = await controller.submitSalesInvoice('ACC-SINV-2026-0099');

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

      final failure = await controller.submitSalesInvoice('ACC-SINV-2026-0100');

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

  group('SalesInvoicesController.repriceByCatalogPricingRule', () {
    const String pricingRulePath = '/api/resource/Pricing Rule';
    const String itemPricePath = ApiConstants.itemPricePath;

    void stubItemPrice(String itemCode, double rate) {
      when(
        () => apiClient.get(
          itemPricePath,
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer(
        (_) async => <String, dynamic>{
          'data': <Map<String, dynamic>>[
            <String, dynamic>{'item_code': itemCode, 'price_list_rate': rate},
          ],
        },
      );
    }

    void stubPricingRuleList(List<Map<String, dynamic>> rules) {
      when(
        () => apiClient.get(
          pricingRulePath,
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => <String, dynamic>{'data': rules});
    }

    void stubPricingRuleDetail(
      String ruleName,
      Map<String, dynamic> detailData,
    ) {
      when(
        () => apiClient.get(
          '/api/resource/Pricing Rule/${Uri.encodeComponent(ruleName)}',
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => <String, dynamic>{'data': detailData});
    }

    Map<String, dynamic> buildCampaignItemGroupRule({
      String campaign = 'Way Retail',
      String forPriceList = 'Way1 Price List',
      double minQty = 10,
      double minAmt = 0,
      int mixedConditions = 0,
    }) {
      return <String, dynamic>{
        'name': 'PRLE-0061',
        'apply_on': 'Item Group',
        'applicable_for': 'Campaign',
        'customer': '',
        'campaign': campaign,
        'selling': 1,
        'disable': 0,
        'mixed_conditions': mixedConditions,
        'discount_percentage': 2.0,
        'rate': 0,
        'priority': 1,
        'valid_from': '',
        'valid_upto': '',
        'company': '',
        'for_price_list': forPriceList,
        'min_qty': minQty,
        'max_qty': 0,
        'min_amt': minAmt,
        'max_amt': 0,
        'items': null,
        'item_groups': null,
        'brands': null,
      };
    }

    void stubCampaignItemGroupRule({
      String campaign = 'Way Retail',
      String forPriceList = 'Way1 Price List',
      String childUom = 'pcs',
      double minQty = 10,
      double minAmt = 0,
      int mixedConditions = 0,
    }) {
      stubPricingRuleList(<Map<String, dynamic>>[
        buildCampaignItemGroupRule(
          campaign: campaign,
          forPriceList: forPriceList,
          minQty: minQty,
          minAmt: minAmt,
          mixedConditions: mixedConditions,
        ),
      ]);
      stubPricingRuleDetail('PRLE-0061', <String, dynamic>{
        'name': 'PRLE-0061',
        'item_groups': <Map<String, dynamic>>[
          <String, dynamic>{
            'item_group': 'Sale Market (Dining Wear)',
            'uom': childUom,
          },
        ],
      });
    }

    test('applies item code discount when rule matches', () async {
      stubItemPrice('ITEM-001', 3500);
      stubPricingRuleList(<Map<String, dynamic>>[
        <String, dynamic>{
          'name': 'PRLE-0001',
          'apply_on': 'Item Code',
          'applicable_for': 'Customer',
          'customer': 'CUST-001',
          'selling': 1,
          'disable': 0,
          'discount_percentage': 10.0,
          'rate': 0,
          'priority': 1,
          'valid_from': '',
          'valid_upto': '',
          'company': '',
          'for_price_list': '',
          'min_qty': 0,
          'max_qty': 0,
          'min_amt': 0,
          'max_amt': 0,
          'items': null,
          'item_groups': null,
          'brands': null,
        },
      ]);
      stubPricingRuleDetail('PRLE-0001', <String, dynamic>{
        'name': 'PRLE-0001',
        'items': <Map<String, dynamic>>[
          <String, dynamic>{'item_code': 'ITEM-001'},
        ],
      });

      final List<PosCartEntry> entries = <PosCartEntry>[
        buildPosCartEntry(
          id: 'line-1',
          item: buildTestItem(id: 'ITEM-001', standardRate: 3500),
          qty: 1,
          price: 3500,
        ),
      ];

      final List<PosCartEntry> result = await controller
          .repriceByCatalogPricingRule(
            customer: 'CUST-001',
            priceList: 'Standard Selling',
            company: 'My Company',
            postingDate: '2026-07-14',
            entries: entries,
          );

      expect(result.length, 1);
      expect(result.first.price, closeTo(3150, 0.01)); // 3500 * 0.9
      expect(result.first.discountPercentage, 10.0);
      expect(result.first.originalPrice, 3500.0);
    });

    test('applies item group discount when rule matches', () async {
      stubItemPrice('ITEM-002', 18600);
      stubPricingRuleList(<Map<String, dynamic>>[
        <String, dynamic>{
          'name': 'PRLE-0060',
          'apply_on': 'Item Group',
          'applicable_for': 'Customer',
          'customer': 'CUST-2026-00003',
          'selling': 1,
          'disable': 0,
          'discount_percentage': 2.0,
          'rate': 0,
          'priority': 1,
          'valid_from': '',
          'valid_upto': '',
          'company': '',
          'for_price_list': '',
          'min_qty': 10,
          'max_qty': 0,
          'min_amt': 0,
          'max_amt': 0,
          'items': null,
          'item_groups': null,
          'brands': null,
        },
      ]);
      stubPricingRuleDetail('PRLE-0060', <String, dynamic>{
        'name': 'PRLE-0060',
        'item_groups': <Map<String, dynamic>>[
          <String, dynamic>{'item_group': 'Sale Market (Dining Wear)'},
        ],
      });

      final List<PosCartEntry> entries = <PosCartEntry>[
        buildPosCartEntry(
          id: 'line-1',
          item: buildTestItem(
            id: 'ITEM-002',
            itemGroup: 'Sale Market (Dining Wear)',
            standardRate: 18600,
          ),
          uom: 'pcs',
          conversionFactor: 1,
          qty: 11,
          price: 18600,
        ),
      ];

      final List<PosCartEntry> result = await controller
          .repriceByCatalogPricingRule(
            customer: 'CUST-2026-00003',
            priceList: 'Standard Selling',
            company: 'STC',
            postingDate: '2026-07-14',
            entries: entries,
          );

      expect(result.length, 1);
      expect(result.first.price, closeTo(18228, 0.01)); // 18600 * 0.98
      expect(result.first.discountPercentage, 2.0);
    });

    test('does not apply item group discount when qty below min_qty', () async {
      stubItemPrice('ITEM-002', 18600);
      stubPricingRuleList(<Map<String, dynamic>>[
        <String, dynamic>{
          'name': 'PRLE-0060',
          'apply_on': 'Item Group',
          'applicable_for': 'Customer',
          'customer': 'CUST-2026-00003',
          'selling': 1,
          'disable': 0,
          'discount_percentage': 2.0,
          'rate': 0,
          'priority': 1,
          'valid_from': '',
          'valid_upto': '',
          'company': '',
          'for_price_list': '',
          'min_qty': 10,
          'max_qty': 0,
          'min_amt': 0,
          'max_amt': 0,
          'items': null,
          'item_groups': null,
          'brands': null,
        },
      ]);
      stubPricingRuleDetail('PRLE-0060', <String, dynamic>{
        'name': 'PRLE-0060',
        'item_groups': <Map<String, dynamic>>[
          <String, dynamic>{'item_group': 'Sale Market (Dining Wear)'},
        ],
      });

      final List<PosCartEntry> entries = <PosCartEntry>[
        buildPosCartEntry(
          id: 'line-1',
          item: buildTestItem(
            id: 'ITEM-002',
            itemGroup: 'Sale Market (Dining Wear)',
            standardRate: 18600,
          ),
          uom: 'pcs',
          conversionFactor: 1,
          qty: 9, // below min_qty=10 (stock qty = 9 * 1 = 9)
          price: 18600,
        ),
      ];

      final List<PosCartEntry> result = await controller
          .repriceByCatalogPricingRule(
            customer: 'CUST-2026-00003',
            priceList: 'Standard Selling',
            company: 'STC',
            postingDate: '2026-07-14',
            entries: entries,
          );

      expect(result.length, 1);
      expect(result.first.price, 18600); // unchanged
      expect(result.first.discountPercentage, isNull);
    });

    test('does not apply discount when customer does not match', () async {
      stubItemPrice('ITEM-001', 3500);
      stubPricingRuleList(<Map<String, dynamic>>[
        <String, dynamic>{
          'name': 'PRLE-0001',
          'apply_on': 'Item Code',
          'applicable_for': 'Customer',
          'customer': 'CUST-OTHER',
          'selling': 1,
          'disable': 0,
          'discount_percentage': 10.0,
          'rate': 0,
          'priority': 1,
          'valid_from': '',
          'valid_upto': '',
          'company': '',
          'for_price_list': '',
          'min_qty': 0,
          'max_qty': 0,
          'min_amt': 0,
          'max_amt': 0,
          'items': null,
          'item_groups': null,
          'brands': null,
        },
      ]);

      final List<PosCartEntry> entries = <PosCartEntry>[
        buildPosCartEntry(
          id: 'line-1',
          item: buildTestItem(id: 'ITEM-001', standardRate: 3500),
          qty: 1,
          price: 3500,
        ),
      ];

      final List<PosCartEntry> result = await controller
          .repriceByCatalogPricingRule(
            customer: 'CUST-001',
            priceList: 'Standard Selling',
            company: 'My Company',
            postingDate: '2026-07-14',
            entries: entries,
          );

      expect(result.length, 1);
      expect(result.first.price, 3500); // unchanged
      expect(result.first.discountPercentage, isNull);
    });

    test('returns unchanged entries when customer is empty', () async {
      final List<PosCartEntry> entries = <PosCartEntry>[
        buildPosCartEntry(id: 'line-1', qty: 1, price: 3500),
      ];

      final List<PosCartEntry> result = await controller
          .repriceByCatalogPricingRule(
            customer: '',
            priceList: 'Standard Selling',
            company: 'My Company',
            postingDate: '2026-07-14',
            entries: entries,
          );

      expect(result.length, 1);
      expect(result.first.price, 3500);
      expect(result.first.hasDiscount, isFalse);
      verifyNever(
        () => apiClient.get(
          pricingRulePath,
          queryParameters: any(named: 'queryParameters'),
        ),
      );
    });

    test('higher priority rule wins over lower priority', () async {
      stubItemPrice('ITEM-001', 3500);
      stubPricingRuleList(<Map<String, dynamic>>[
        <String, dynamic>{
          'name': 'PRLE-LOW',
          'apply_on': 'Item Code',
          'applicable_for': '',
          'customer': '',
          'selling': 1,
          'disable': 0,
          'discount_percentage': 5.0,
          'rate': 0,
          'priority': 1,
          'valid_from': '',
          'valid_upto': '',
          'company': '',
          'for_price_list': '',
          'min_qty': 0,
          'max_qty': 0,
          'min_amt': 0,
          'max_amt': 0,
          'items': null,
          'item_groups': null,
          'brands': null,
        },
        <String, dynamic>{
          'name': 'PRLE-HIGH',
          'apply_on': 'Item Code',
          'applicable_for': '',
          'customer': '',
          'selling': 1,
          'disable': 0,
          'discount_percentage': 15.0,
          'rate': 0,
          'priority': 10,
          'valid_from': '',
          'valid_upto': '',
          'company': '',
          'for_price_list': '',
          'min_qty': 0,
          'max_qty': 0,
          'min_amt': 0,
          'max_amt': 0,
          'items': null,
          'item_groups': null,
          'brands': null,
        },
      ]);
      stubPricingRuleDetail('PRLE-LOW', <String, dynamic>{
        'name': 'PRLE-LOW',
        'items': <Map<String, dynamic>>[
          <String, dynamic>{'item_code': 'ITEM-001'},
        ],
      });
      stubPricingRuleDetail('PRLE-HIGH', <String, dynamic>{
        'name': 'PRLE-HIGH',
        'items': <Map<String, dynamic>>[
          <String, dynamic>{'item_code': 'ITEM-001'},
        ],
      });

      final List<PosCartEntry> entries = <PosCartEntry>[
        buildPosCartEntry(
          id: 'line-1',
          item: buildTestItem(id: 'ITEM-001', standardRate: 3500),
          qty: 1,
          price: 3500,
        ),
      ];

      final List<PosCartEntry> result = await controller
          .repriceByCatalogPricingRule(
            customer: 'CUST-001',
            priceList: 'Standard Selling',
            company: 'My Company',
            postingDate: '2026-07-14',
            entries: entries,
          );

      expect(result.first.discountPercentage, 15.0); // PRLE-HIGH wins
      expect(result.first.price, closeTo(2975, 0.01)); // 3500 * 0.85
    });

    test('reverts discount when qty drops below min_qty threshold', () async {
      // Arrange: item price list stub
      stubItemPrice('ITEM-002', 18600);

      // Rule with min_qty=10
      final Map<String, dynamic> ruleData = <String, dynamic>{
        'name': 'PRLE-0060',
        'apply_on': 'Item Group',
        'applicable_for': 'Customer',
        'customer': 'CUST-001',
        'selling': 1,
        'disable': 0,
        'discount_percentage': 2.0,
        'rate': 0,
        'priority': 1,
        'valid_from': '',
        'valid_upto': '',
        'company': '',
        'for_price_list': '',
        'min_qty': 10,
        'max_qty': 0,
        'min_amt': 0,
        'max_amt': 0,
        'items': null,
        'item_groups': null,
        'brands': null,
      };
      stubPricingRuleList(<Map<String, dynamic>>[ruleData]);
      stubPricingRuleDetail('PRLE-0060', <String, dynamic>{
        'name': 'PRLE-0060',
        'item_groups': <Map<String, dynamic>>[
          <String, dynamic>{'item_group': 'Sale Market (Dining Wear)'},
        ],
      });

      final ItemEntity item = buildTestItem(
        id: 'ITEM-002',
        itemGroup: 'Sale Market (Dining Wear)',
        standardRate: 18600,
      );

      // Use conversionFactor=1 (pcs) so stock qty == raw qty for threshold checks.
      // Step 1: qty=10 → stock qty=10 ≥ min_qty=10 → discount applied
      final List<PosCartEntry> entriesAt10 = <PosCartEntry>[
        buildPosCartEntry(
          id: 'line-1',
          item: item,
          uom: 'pcs',
          conversionFactor: 1,
          qty: 10,
          price: 18600,
        ),
      ];
      final List<PosCartEntry> repricedAt10 = await controller
          .repriceByCatalogPricingRule(
            customer: 'CUST-001',
            priceList: 'Standard Selling',
            company: 'STC',
            postingDate: '2026-07-14',
            entries: entriesAt10,
          );
      expect(repricedAt10.first.hasDiscount, isTrue);
      expect(repricedAt10.first.price, closeTo(18228, 0.01));
      expect(repricedAt10.first.qty, 10); // qty unchanged

      // Step 2: qty drops to 9 → stock qty=9 < min_qty=10 → discount must be reverted
      final List<PosCartEntry> entriesAt9 = <PosCartEntry>[
        repricedAt10.first.copyWith(qty: 9),
      ];
      final List<PosCartEntry> repricedAt9 = await controller
          .repriceByCatalogPricingRule(
            customer: 'CUST-001',
            priceList: 'Standard Selling',
            company: 'STC',
            postingDate: '2026-07-14',
            entries: entriesAt9,
          );
      expect(
        repricedAt9.first.hasDiscount,
        isFalse,
        reason: 'discount should be cleared when qty < min_qty',
      );
      expect(
        repricedAt9.first.price,
        closeTo(18600, 0.01),
        reason: 'price should revert to original',
      );
      expect(repricedAt9.first.discountPercentage, isNull);
      expect(repricedAt9.first.originalPrice, isNull);
      expect(repricedAt9.first.qty, 9); // qty preserved — not reset
    });

    test(
      'qty is preserved exactly after reprice (no auto-decrement)',
      () async {
        stubItemPrice('ITEM-001', 3500);
        stubPricingRuleList(<Map<String, dynamic>>[
          <String, dynamic>{
            'name': 'PRLE-0001',
            'apply_on': 'Item Code',
            'applicable_for': '',
            'customer': '',
            'selling': 1,
            'disable': 0,
            'discount_percentage': 5.0,
            'rate': 0,
            'priority': 1,
            'valid_from': '',
            'valid_upto': '',
            'company': '',
            'for_price_list': '',
            'min_qty': 0,
            'max_qty': 0,
            'min_amt': 0,
            'max_amt': 0,
            'items': null,
            'item_groups': null,
            'brands': null,
          },
        ]);
        stubPricingRuleDetail('PRLE-0001', <String, dynamic>{
          'name': 'PRLE-0001',
          'items': <Map<String, dynamic>>[
            <String, dynamic>{'item_code': 'ITEM-001'},
          ],
        });

        final List<PosCartEntry> entries = <PosCartEntry>[
          buildPosCartEntry(
            id: 'line-1',
            item: buildTestItem(id: 'ITEM-001', standardRate: 3500),
            qty: 7,
            price: 3500,
          ),
        ];

        final List<PosCartEntry> result = await controller
            .repriceByCatalogPricingRule(
              customer: 'CUST-001',
              priceList: 'Standard Selling',
              company: 'My Company',
              postingDate: '2026-07-14',
              entries: entries,
            );

        expect(result.first.qty, 7, reason: 'reprice must not alter qty');
        expect(result.first.price, closeTo(3325, 0.01)); // 3500 * 0.95
      },
    );

    test(
      'applies discount to UOM-specific price (Dozen: 18600 → 18228)',
      () async {
        // Item Price API returns stock-UOM rate (pcs = 1550).
        // Cart entry is in Dozen (conversionFactor=12), UOM price = 18600.
        // Discount should be applied to 18600, not to 1550.
        stubItemPrice('ITEM-002', 1550);
        stubPricingRuleList(<Map<String, dynamic>>[
          <String, dynamic>{
            'name': 'PRLE-0060',
            'apply_on': 'Item Group',
            'applicable_for': 'Customer',
            'customer': 'CUST-001',
            'selling': 1,
            'disable': 0,
            'discount_percentage': 2.0,
            'rate': 0,
            'priority': 1,
            'valid_from': '',
            'valid_upto': '',
            'company': '',
            'for_price_list': '',
            'min_qty': 10,
            'max_qty': 0,
            'min_amt': 0,
            'max_amt': 0,
            'items': null,
            'item_groups': null,
            'brands': null,
          },
        ]);
        stubPricingRuleDetail('PRLE-0060', <String, dynamic>{
          'name': 'PRLE-0060',
          'item_groups': <Map<String, dynamic>>[
            <String, dynamic>{'item_group': 'Sale Market (Dining Wear)'},
          ],
        });

        // Cart: 1 Dozen (conversionFactor=12) → stock qty = 12 ≥ min_qty 10
        final List<PosCartEntry> entries = <PosCartEntry>[
          buildPosCartEntry(
            id: 'line-1',
            item: buildTestItem(
              id: 'ITEM-002',
              itemGroup: 'Sale Market (Dining Wear)',
              standardRate: 18600,
            ),
            uom: 'Dozen',
            conversionFactor: 12,
            qty: 1,
            price: 18600,
          ),
        ];

        final List<PosCartEntry> result = await controller
            .repriceByCatalogPricingRule(
              customer: 'CUST-001',
              priceList: 'Standard Selling',
              company: 'STC',
              postingDate: '2026-07-14',
              entries: entries,
            );

        expect(
          result.first.hasDiscount,
          isTrue,
          reason: 'stock qty=12 meets min_qty=10',
        );
        // Discount applies to UOM price 18600, not stock-UOM price 1550
        expect(
          result.first.price,
          closeTo(18228, 0.01),
          reason: '18600 * 0.98 = 18228',
        );
        expect(result.first.originalPrice, closeTo(18600, 0.01));
        expect(result.first.discountPercentage, 2.0);
        expect(result.first.qty, 1, reason: 'qty must not change');
      },
    );

    test('applies discount to UOM-specific price (pcs: 1550 → 1519)', () async {
      // Cart entry in pcs (conversionFactor=1), qty=17 (stock qty=17 ≥ min_qty=10).
      // Item Price API returns 1550 (same as UOM price for pcs).
      stubItemPrice('ITEM-002', 1550);
      stubPricingRuleList(<Map<String, dynamic>>[
        <String, dynamic>{
          'name': 'PRLE-0060',
          'apply_on': 'Item Group',
          'applicable_for': 'Customer',
          'customer': 'CUST-001',
          'selling': 1,
          'disable': 0,
          'discount_percentage': 2.0,
          'rate': 0,
          'priority': 1,
          'valid_from': '',
          'valid_upto': '',
          'company': '',
          'for_price_list': '',
          'min_qty': 10,
          'max_qty': 0,
          'min_amt': 0,
          'max_amt': 0,
          'items': null,
          'item_groups': null,
          'brands': null,
        },
      ]);
      stubPricingRuleDetail('PRLE-0060', <String, dynamic>{
        'name': 'PRLE-0060',
        'item_groups': <Map<String, dynamic>>[
          <String, dynamic>{'item_group': 'Sale Market (Dining Wear)'},
        ],
      });

      // Cart: 17 pcs (conversionFactor=1) → stock qty = 17 ≥ min_qty 10
      final List<PosCartEntry> entries = <PosCartEntry>[
        buildPosCartEntry(
          id: 'line-1',
          item: buildTestItem(
            id: 'ITEM-002',
            itemGroup: 'Sale Market (Dining Wear)',
            standardRate: 1550,
          ),
          uom: 'pcs',
          conversionFactor: 1,
          qty: 17,
          price: 1550,
        ),
      ];

      final List<PosCartEntry> result = await controller
          .repriceByCatalogPricingRule(
            customer: 'CUST-001',
            priceList: 'Standard Selling',
            company: 'STC',
            postingDate: '2026-07-14',
            entries: entries,
          );

      expect(
        result.first.hasDiscount,
        isTrue,
        reason: 'stock qty=17 meets min_qty=10',
      );
      expect(
        result.first.price,
        closeTo(1519, 0.01),
        reason: '1550 * 0.98 = 1519',
      );
      expect(result.first.originalPrice, closeTo(1550, 0.01));
      expect(result.first.discountPercentage, 2.0);
      expect(result.first.qty, 17, reason: 'qty must not change');
    });

    test(
      'Dozen (conversionFactor=12) qty=1 meets min_qty=10 threshold in stock UOM',
      () async {
        // 1 Dozen = 12 pcs in stock UOM, so stock qty=12 ≥ min_qty=10 → discount applies.
        // Contrast: raw qty=1 < 10 would falsely skip the rule without conversionFactor.
        stubItemPrice('ITEM-002', 1550);
        stubPricingRuleList(<Map<String, dynamic>>[
          <String, dynamic>{
            'name': 'PRLE-0060',
            'apply_on': 'Item Group',
            'applicable_for': '',
            'customer': '',
            'selling': 1,
            'disable': 0,
            'discount_percentage': 5.0,
            'rate': 0,
            'priority': 1,
            'valid_from': '',
            'valid_upto': '',
            'company': '',
            'for_price_list': '',
            'min_qty': 10,
            'max_qty': 0,
            'min_amt': 0,
            'max_amt': 0,
            'items': null,
            'item_groups': null,
            'brands': null,
          },
        ]);
        stubPricingRuleDetail('PRLE-0060', <String, dynamic>{
          'name': 'PRLE-0060',
          'item_groups': <Map<String, dynamic>>[
            <String, dynamic>{'item_group': 'Sale Market (Dining Wear)'},
          ],
        });

        final List<PosCartEntry> entries = <PosCartEntry>[
          buildPosCartEntry(
            id: 'line-1',
            item: buildTestItem(
              id: 'ITEM-002',
              itemGroup: 'Sale Market (Dining Wear)',
              standardRate: 18600,
            ),
            uom: 'Dozen',
            conversionFactor: 12,
            qty: 1,
            price: 18600,
          ),
        ];

        final List<PosCartEntry> result = await controller
            .repriceByCatalogPricingRule(
              customer: 'CUST-001',
              priceList: 'Standard Selling',
              company: 'STC',
              postingDate: '2026-07-14',
              entries: entries,
            );

        expect(
          result.first.hasDiscount,
          isTrue,
          reason: '1 Dozen = 12 stock units ≥ min_qty=10',
        );
        expect(result.first.price, closeTo(18600 * 0.95, 0.01));
      },
    );

    test(
      'campaign rule discounts only the matching UOM row for the same item',
      () async {
        stubItemPrice('ITEM-002', 1549.38);
        stubCampaignItemGroupRule();
        final ItemEntity item = buildTestItem(
          id: 'ITEM-002',
          itemGroup: 'Sale Market (Dining Wear)',
          standardRate: 1549.38,
        );
        final List<PosCartEntry> entries = <PosCartEntry>[
          buildPosCartEntry(
            id: 'line-dozen',
            item: item,
            uom: 'Dozen',
            conversionFactor: 12,
            qty: 1,
            price: 18600,
          ),
          buildPosCartEntry(
            id: 'line-pcs',
            item: item,
            uom: 'PCS',
            conversionFactor: 1,
            qty: 14,
            price: 1549.38,
          ),
        ];

        final List<PosCartEntry> result = await controller
            .repriceByCatalogPricingRule(
              customer: 'Walk In',
              campaign: 'way retail',
              priceList: 'Way1 Price List',
              company: 'Sky Plastic Trading Co., Ltd',
              postingDate: '2026-07-14',
              entries: entries,
            );

        expect(result[0].id, 'line-dozen');
        expect(result[0].price, 18600);
        expect(result[0].hasDiscount, isFalse);
        expect(result[1].id, 'line-pcs');
        expect(result[1].price, closeTo(1518.3924, 0.0001));
        expect(result[1].originalPrice, 1549.38);
        expect(result[1].discountPercentage, 2);
        expect(
          result.fold<double>(0, (double sum, PosCartEntry e) => sum + e.total),
          closeTo(39857.4936, 0.0001),
        );
      },
    );

    test('campaign mismatch reverts a previously applied discount', () async {
      stubItemPrice('ITEM-002', 1549.38);
      stubCampaignItemGroupRule();
      final PosCartEntry discountedEntry = buildPosCartEntry(
        id: 'line-pcs',
        item: buildTestItem(
          id: 'ITEM-002',
          itemGroup: 'Sale Market (Dining Wear)',
          standardRate: 1549.38,
        ),
        uom: 'pcs',
        conversionFactor: 1,
        qty: 14,
        price: 1518.3924,
        originalPrice: 1549.38,
        discountPercentage: 2,
      );

      final List<PosCartEntry> result = await controller
          .repriceByCatalogPricingRule(
            customer: 'Walk In',
            campaign: 'Another Campaign',
            priceList: 'Way1 Price List',
            company: 'Sky Plastic Trading Co., Ltd',
            postingDate: '2026-07-14',
            entries: <PosCartEntry>[discountedEntry],
          );

      expect(result.single.price, 1549.38);
      expect(result.single.originalPrice, isNull);
      expect(result.single.discountPercentage, isNull);
      expect(result.single.hasDiscount, isFalse);
    });

    test('does not aggregate separate rows to satisfy min_qty', () async {
      stubItemPrice('ITEM-002', 1549.38);
      stubCampaignItemGroupRule();
      final ItemEntity item = buildTestItem(
        id: 'ITEM-002',
        itemGroup: 'Sale Market (Dining Wear)',
        standardRate: 1549.38,
      );

      final List<PosCartEntry> result = await controller
          .repriceByCatalogPricingRule(
            customer: 'Walk In',
            campaign: 'Way Retail',
            priceList: 'Way1 Price List',
            company: 'Sky Plastic Trading Co., Ltd',
            postingDate: '2026-07-14',
            entries: <PosCartEntry>[
              buildPosCartEntry(
                id: 'line-a',
                item: item,
                uom: 'pcs',
                conversionFactor: 1,
                qty: 6,
                price: 1549.38,
              ),
              buildPosCartEntry(
                id: 'line-b',
                item: item,
                uom: 'pcs',
                conversionFactor: 1,
                qty: 5,
                price: 1549.38,
              ),
            ],
          );

      expect(result, hasLength(2));
      expect(result.every((PosCartEntry entry) => !entry.hasDiscount), isTrue);
    });

    test('blank child UOM acts as a wildcard', () async {
      stubItemPrice('ITEM-002', 1550);
      stubCampaignItemGroupRule(childUom: '');

      final List<PosCartEntry> result = await controller
          .repriceByCatalogPricingRule(
            customer: 'Walk In',
            campaign: 'Way Retail',
            priceList: 'Way1 Price List',
            company: 'Sky Plastic Trading Co., Ltd',
            postingDate: '2026-07-14',
            entries: <PosCartEntry>[
              buildPosCartEntry(
                id: 'line-dozen',
                item: buildTestItem(
                  id: 'ITEM-002',
                  itemGroup: 'Sale Market (Dining Wear)',
                  standardRate: 18600,
                ),
                uom: 'Dozen',
                conversionFactor: 12,
                qty: 1,
                price: 18600,
              ),
            ],
          );

      expect(result.single.price, closeTo(18228, 0.01));
      expect(result.single.hasDiscount, isTrue);
    });

    test('for_price_list must match the active price list', () async {
      stubItemPrice('ITEM-002', 1549.38);
      stubCampaignItemGroupRule();

      final List<PosCartEntry> result = await controller
          .repriceByCatalogPricingRule(
            customer: 'Walk In',
            campaign: 'Way Retail',
            priceList: 'Different Price List',
            company: 'Sky Plastic Trading Co., Ltd',
            postingDate: '2026-07-14',
            entries: <PosCartEntry>[
              buildPosCartEntry(
                id: 'line-pcs',
                item: buildTestItem(
                  id: 'ITEM-002',
                  itemGroup: 'Sale Market (Dining Wear)',
                  standardRate: 1549.38,
                ),
                uom: 'pcs',
                conversionFactor: 1,
                qty: 14,
                price: 1549.38,
              ),
            ],
          );

      expect(result.single.price, 1549.38);
      expect(result.single.hasDiscount, isFalse);
    });

    test(
      'amount threshold uses the pre-discount transaction UOM amount',
      () async {
        stubItemPrice('ITEM-002', 1000);
        stubCampaignItemGroupRule(childUom: 'Dozen', minQty: 0, minAmt: 19000);

        final List<PosCartEntry> result = await controller
            .repriceByCatalogPricingRule(
              customer: 'Walk In',
              campaign: 'Way Retail',
              priceList: 'Way1 Price List',
              company: 'Sky Plastic Trading Co., Ltd',
              postingDate: '2026-07-14',
              entries: <PosCartEntry>[
                buildPosCartEntry(
                  id: 'line-dozen',
                  item: buildTestItem(
                    id: 'ITEM-002',
                    itemGroup: 'Sale Market (Dining Wear)',
                    standardRate: 20000,
                  ),
                  uom: 'Dozen',
                  conversionFactor: 12,
                  qty: 1,
                  price: 20000,
                ),
              ],
            );

        expect(result.single.price, 19600);
        expect(result.single.hasDiscount, isTrue);
      },
    );

    test(
      'mixed-condition rules are skipped by client-side repricing',
      () async {
        stubItemPrice('ITEM-002', 1549.38);
        stubCampaignItemGroupRule(mixedConditions: 1);

        final List<PosCartEntry> result = await controller
            .repriceByCatalogPricingRule(
              customer: 'Walk In',
              campaign: 'Way Retail',
              priceList: 'Way1 Price List',
              company: 'Sky Plastic Trading Co., Ltd',
              postingDate: '2026-07-14',
              entries: <PosCartEntry>[
                buildPosCartEntry(
                  id: 'line-pcs',
                  item: buildTestItem(
                    id: 'ITEM-002',
                    itemGroup: 'Sale Market (Dining Wear)',
                    standardRate: 1549.38,
                  ),
                  uom: 'pcs',
                  conversionFactor: 1,
                  qty: 14,
                  price: 1549.38,
                ),
              ],
            );

        expect(result.single.price, 1549.38);
        expect(result.single.hasDiscount, isFalse);
      },
    );

    test(
      'transient pricing-rule fetch failure preserves an existing discount',
      () async {
        stubItemPrice('ITEM-002', 1549.38);
        when(
          () => apiClient.get(
            pricingRulePath,
            queryParameters: any(named: 'queryParameters'),
          ),
        ).thenThrow(Exception('temporary network failure'));

        final PosCartEntry discountedEntry = buildPosCartEntry(
          id: 'line-pcs',
          item: buildTestItem(
            id: 'ITEM-002',
            itemGroup: 'Sale Market (Dining Wear)',
            standardRate: 1549.38,
          ),
          uom: 'pcs',
          conversionFactor: 1,
          qty: 14,
          price: 1518.3924,
          originalPrice: 1549.38,
          discountPercentage: 2,
        );

        final List<PosCartEntry> result = await controller
            .repriceByCatalogPricingRule(
              customer: 'Walk In',
              campaign: 'Way Retail',
              priceList: 'Way1 Price List',
              company: 'Sky Plastic Trading Co., Ltd',
              postingDate: '2026-07-14',
              entries: <PosCartEntry>[discountedEntry],
            );

        expect(result.single.price, discountedEntry.price);
        expect(result.single.originalPrice, discountedEntry.originalPrice);
        expect(result.single.discountPercentage, 2);
        expect(result.single.hasDiscount, isTrue);
      },
    );
  });
}
