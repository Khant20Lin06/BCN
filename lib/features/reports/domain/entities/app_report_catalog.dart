export 'app_report_definition.dart';

import '../definitions/available_batch_report_definition.dart';
import '../definitions/bcn_sales_summary_by_item_report_definition.dart';
import '../definitions/bcn_sales_total_by_customer_with_invoice_report_definition.dart';
import '../definitions/bcn_stock_balance_with_prices_report_definition.dart';
import 'app_report_definition.dart';

class AppReportCatalog {
  AppReportCatalog._();

  static final List<AppReportDefinition> definitions = <AppReportDefinition>[
    availableBatchReportDefinition,
    bcnSalesSummaryByItemReportDefinition,
    bcnStockBalanceWithPricesReportDefinition,
    bcnSalesTotalByCustomerWithInvoiceReportDefinition,
  ];

  static AppReportDefinition? bySlug(String slug) {
    for (final AppReportDefinition definition in definitions) {
      if (definition.slug == slug) {
        return definition;
      }
    }
    return null;
  }
}
