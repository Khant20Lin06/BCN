import '../entities/app_report_definition.dart';

const AppReportDefinition bcnSalesAnalysisByQtyReportDefinition =
    AppReportDefinition(
      slug: 'bcn-sales-analysis-by-qty',
      reportName: 'BCN Sales Analysis by Qty',
      title: 'BCN Sales Analysis by Qty',
      description:
          'Review item-wise sales quantities for a date range and company.',
      dataMode: AppReportDataMode.salesSummaryByItemList,
      searchHintText: 'Search in BCN Sales Analysis by Qty',
    );
