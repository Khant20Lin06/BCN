import '../entities/app_report_definition.dart';

const AppReportDefinition bcnStockBalanceWithPricesReportDefinition =
    AppReportDefinition(
      slug: 'bcn-stock-balance-with-prices',
      reportName: 'BCN Stock Balance with Prices',
      title: 'BCN Stock Balance with Prices',
      description:
          'View current stock balances alongside valuation and price context.',
      dataMode: AppReportDataMode.stockBalanceWithPricesList,
      searchHintText: 'Search in BCN Stock Balance with Prices',
    );
