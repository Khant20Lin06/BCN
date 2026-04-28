import '../entities/app_report_definition.dart';

const AppReportDefinition
bcnPaymentLedgerReportDefinition = AppReportDefinition(
  slug: 'bcn-payment-ledger',
  reportName: 'BCN Payment Ledger',
  title: 'BCN Payment Ledger',
  description:
      'Review payment ledger movements with summary balances for the selected period.',
  dataMode: AppReportDataMode.paymentLedgerList,
  searchHintText: 'Search in BCN Payment Ledger',
);
