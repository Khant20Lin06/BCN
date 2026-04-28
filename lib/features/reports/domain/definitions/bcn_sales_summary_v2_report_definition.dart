import '../entities/app_report_definition.dart';

const AppReportDefinition
bcnSalesSummaryV2ReportDefinition = AppReportDefinition(
  slug: 'bcn-sales-summary-v2',
  reportName: 'BCN Sales Summary V2',
  title: 'BCN Sales Summary V2',
  description:
      'Review sales summary totals in a list table for a date range and company.',
  dataMode: AppReportDataMode.salesSummaryByItemList,
  searchHintText: 'Search in BCN Sales Summary V2',
);
