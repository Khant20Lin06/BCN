import '../entities/app_report_definition.dart';

const AppReportDefinition bcnSalesTotalByCustomerWithInvoiceReportDefinition =
    AppReportDefinition(
      slug: 'bcn-sales-total-by-customer-with-invoice',
      reportName: 'BCN Sales Total by Customer with Invoice',
      title: 'BCN Sales Total by Customer with Invoice',
      description:
          'Summarize sales by customer with linked invoice totals for the chosen period.',
      dataMode: AppReportDataMode.salesTotalByCustomerWithInvoiceList,
      searchHintText: 'Search in BCN Sales Total by Customer with Invoice',
    );
