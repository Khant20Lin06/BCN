import '../entities/app_report_definition.dart';

const AppReportDefinition availableBatchReportDefinition = AppReportDefinition(
  slug: 'available-batch-report',
  reportName: 'Available Batch Report',
  title: 'Available Batch Report',
  description:
      'Inspect available batches by warehouse and item code with current stock context.',
  dataMode: AppReportDataMode.availableBatchList,
  searchHintText: 'Search in Available Batch Report',
);
