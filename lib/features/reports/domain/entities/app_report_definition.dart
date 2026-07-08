enum AppReportDataMode {
  availableBatchList,
  salesSummaryByItemList,
  salesAnalysisByQtyList,
  stockBalanceWithPricesList,
  salesTotalByCustomerWithInvoiceList,
  paymentLedgerList,
}

class AppReportDefinition {
  const AppReportDefinition({
    required this.slug,
    required this.reportName,
    required this.title,
    required this.description,
    required this.dataMode,
    this.searchHintText,
  });

  final String slug;
  final String reportName;
  final String title;
  final String description;
  final AppReportDataMode dataMode;
  final String? searchHintText;

  String get routePath => '/$slug';
}
