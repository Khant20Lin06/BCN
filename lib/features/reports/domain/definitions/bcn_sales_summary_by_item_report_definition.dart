import '../entities/app_report_definition.dart';

const AppReportDefinition bcnSalesSummaryByItemReportDefinition =
    AppReportDefinition(
      slug: 'bcn-sales-summary-by-item',
      reportName: 'BCN Sales Summary by Item',
      title: 'BCN Sales Summary by Item',
      description: 'Review item-wise sales totals for a date range and company.',
      dataMode: AppReportDataMode.salesSummaryByItemList,
      searchHintText: 'Search in BCN Sales Summary by Item',
    );
