import 'package:flutter_test/flutter_test.dart';

import 'package:frappe_mobile_item_app/features/reports/data/datasources/frappe_report_remote_ds.dart';
import 'package:frappe_mobile_item_app/features/reports/domain/definitions/available_batch_report_definition.dart';
import 'package:frappe_mobile_item_app/features/reports/domain/definitions/bcn_sales_analysis_by_qty_report_definition.dart';
import 'package:frappe_mobile_item_app/features/reports/domain/definitions/bcn_sales_summary_by_item_report_definition.dart';
import 'package:frappe_mobile_item_app/features/reports/domain/definitions/bcn_sales_summary_v2_report_definition.dart';
import 'package:frappe_mobile_item_app/features/reports/domain/definitions/bcn_sales_total_by_customer_with_invoice_report_definition.dart';
import 'package:frappe_mobile_item_app/features/reports/domain/definitions/bcn_stock_balance_with_prices_report_definition.dart';
import 'package:frappe_mobile_item_app/features/reports/domain/entities/app_report_definition.dart';

void main() {
  group('FrappeReportRemoteDataSource.selectRunReportPayload', () {
    test('prefers root report payload when top-level message is plain text', () {
      final Map<String, dynamic> response = <String, dynamic>{
        'message': '<span>Please select Account.</span>',
        'columns': <Map<String, dynamic>>[
          <String, dynamic>{'label': 'Account', 'fieldname': 'account'},
        ],
        'result': <List<dynamic>>[
          <dynamic>['1110 - Cash - BT'],
        ],
      };

      final dynamic payload =
          FrappeReportRemoteDataSource.selectRunReportPayload(response);

      expect(payload, same(response));
    });

    test('uses nested message payload when message contains report data', () {
      final Map<String, dynamic> nestedPayload = <String, dynamic>{
        'columns': <Map<String, dynamic>>[
          <String, dynamic>{'label': 'Debit', 'fieldname': 'debit'},
        ],
        'result': <List<dynamic>>[
          <dynamic>[7400],
        ],
      };
      final Map<String, dynamic> response = <String, dynamic>{
        'message': nestedPayload,
      };

      final dynamic payload =
          FrappeReportRemoteDataSource.selectRunReportPayload(response);

      expect(payload, same(nestedPayload));
    });

    test('uses data key payload when data contains report columns', () {
      final Map<String, dynamic> dataPayload = <String, dynamic>{
        'columns': <dynamic>[],
        'result': <dynamic>[],
      };
      final Map<String, dynamic> response = <String, dynamic>{
        'message': 'OK',
        'data': dataPayload,
      };

      final dynamic payload =
          FrappeReportRemoteDataSource.selectRunReportPayload(response);

      expect(payload, same(dataPayload));
    });

    test('falls back to root json when neither message nor data look like report payload', () {
      final Map<String, dynamic> response = <String, dynamic>{
        'message': 'success',
        'status': 200,
      };

      final dynamic payload =
          FrappeReportRemoteDataSource.selectRunReportPayload(response);

      // message is plain string → falls through to message ?? data ?? json
      // message is non-null so returns 'success'
      expect(payload, equals('success'));
    });

    test('returns json itself when message and data are both null but json has columns', () {
      final Map<String, dynamic> response = <String, dynamic>{
        'columns': <dynamic>[],
        'result': <dynamic>[],
      };

      final dynamic payload =
          FrappeReportRemoteDataSource.selectRunReportPayload(response);

      expect(payload, same(response));
    });

    test('prefers message over data when both look like report payloads', () {
      final Map<String, dynamic> messagePayload = <String, dynamic>{
        'columns': <dynamic>[],
        'result': <dynamic>[['row-from-message']],
      };
      final Map<String, dynamic> dataPayload = <String, dynamic>{
        'columns': <dynamic>[],
        'result': <dynamic>[['row-from-data']],
      };
      final Map<String, dynamic> response = <String, dynamic>{
        'message': messagePayload,
        'data': dataPayload,
      };

      final dynamic payload =
          FrappeReportRemoteDataSource.selectRunReportPayload(response);

      expect(payload, same(messagePayload));
    });

    test('recognises report_summary key as valid report payload', () {
      final Map<String, dynamic> nestedPayload = <String, dynamic>{
        'report_summary': <dynamic>[],
      };
      final Map<String, dynamic> response = <String, dynamic>{
        'message': nestedPayload,
      };

      final dynamic payload =
          FrappeReportRemoteDataSource.selectRunReportPayload(response);

      expect(payload, same(nestedPayload));
    });
  });

  group('Report definition dataMode routing', () {
    test('availableBatchReportDefinition uses availableBatchList dataMode', () {
      expect(
        availableBatchReportDefinition.dataMode,
        equals(AppReportDataMode.availableBatchList),
      );
    });

    test('bcnSalesSummaryByItemReportDefinition uses salesSummaryByItemList dataMode', () {
      expect(
        bcnSalesSummaryByItemReportDefinition.dataMode,
        equals(AppReportDataMode.salesSummaryByItemList),
      );
    });

    test('bcnSalesSummaryV2ReportDefinition uses salesSummaryByItemList dataMode', () {
      // V2 shares the same filter-seed builder as by-item but is distinguished
      // by reportName inside the builder.
      expect(
        bcnSalesSummaryV2ReportDefinition.dataMode,
        equals(AppReportDataMode.salesSummaryByItemList),
      );
    });

    test('bcnSalesAnalysisByQtyReportDefinition uses salesAnalysisByQtyList dataMode', () {
      expect(
        bcnSalesAnalysisByQtyReportDefinition.dataMode,
        equals(AppReportDataMode.salesAnalysisByQtyList),
      );
    });

    test('bcnStockBalanceWithPricesReportDefinition uses stockBalanceWithPricesList dataMode', () {
      expect(
        bcnStockBalanceWithPricesReportDefinition.dataMode,
        equals(AppReportDataMode.stockBalanceWithPricesList),
      );
    });

    test('bcnSalesTotalByCustomerWithInvoiceReportDefinition uses salesTotalByCustomerWithInvoiceList dataMode', () {
      expect(
        bcnSalesTotalByCustomerWithInvoiceReportDefinition.dataMode,
        equals(AppReportDataMode.salesTotalByCustomerWithInvoiceList),
      );
    });

    test('salesAnalysisByQtyList is a distinct value from salesSummaryByItemList', () {
      expect(
        AppReportDataMode.salesAnalysisByQtyList,
        isNot(equals(AppReportDataMode.salesSummaryByItemList)),
      );
    });

    test('each definition has a non-empty reportName and slug', () {
      final List<AppReportDefinition> definitions = <AppReportDefinition>[
        availableBatchReportDefinition,
        bcnSalesSummaryByItemReportDefinition,
        bcnSalesSummaryV2ReportDefinition,
        bcnSalesAnalysisByQtyReportDefinition,
        bcnStockBalanceWithPricesReportDefinition,
        bcnSalesTotalByCustomerWithInvoiceReportDefinition,
      ];
      for (final AppReportDefinition def in definitions) {
        expect(def.reportName.trim(), isNotEmpty,
            reason: '${def.slug} reportName must not be empty');
        expect(def.slug.trim(), isNotEmpty,
            reason: '${def.slug} slug must not be empty');
      }
    });

    test('all definition slugs are unique', () {
      final List<String> slugs = <String>[
        availableBatchReportDefinition.slug,
        bcnSalesSummaryByItemReportDefinition.slug,
        bcnSalesSummaryV2ReportDefinition.slug,
        bcnSalesAnalysisByQtyReportDefinition.slug,
        bcnStockBalanceWithPricesReportDefinition.slug,
        bcnSalesTotalByCustomerWithInvoiceReportDefinition.slug,
      ];
      expect(slugs.toSet().length, equals(slugs.length),
          reason: 'Each report definition must have a unique slug');
    });
  });
}
