import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:frappe_mobile_item_app/features/reports/domain/entities/frappe_report_result.dart';
import 'package:frappe_mobile_item_app/features/reports/presentation/services/report_pdf_export_service.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  group('ReportPdfExportService', () {
    test('exports report rows and summary into pdf document', () async {
      final Directory directory = await Directory.systemTemp.createTemp(
        'report_pdf_export_test',
      );
      addTearDown(() async {
        if (await directory.exists()) {
          await directory.delete(recursive: true);
        }
      });

      final ReportPdfExportService service = ReportPdfExportService(
        resolveDirectory: () async => directory,
        launchFile: (_) async => false,
        now: () => DateTime(2026, 4, 28, 18, 20),
        loadRegularFont: () async => pw.Font.helvetica(),
        loadBoldFont: () async => pw.Font.helveticaBold(),
      );

      final ReportPdfExportResult result = await service.export(
        title: 'BCN Sales Analysis by Qty',
        columns: const <FrappeReportColumn>[
          FrappeReportColumn(label: 'Item', fieldname: 'item'),
          FrappeReportColumn(label: 'Qty', fieldname: 'qty'),
        ],
        rows: const <List<dynamic>>[
          <dynamic>['ITEM-001', 10],
          <dynamic>['ITEM-002', 5],
        ],
        summary: const <FrappeReportSummaryItem>[
          FrappeReportSummaryItem(label: 'Total Qty', value: 15),
        ],
        filters: const <String, dynamic>{
          'company': 'BCN Trading',
          'from_date': '2026-04-28',
        },
      );

      expect(result.filePath, endsWith('.pdf'));
      expect(result.opened, isFalse);

      final File file = File(result.filePath);
      expect(await file.exists(), isTrue);

      final List<int> bytes = await file.readAsBytes();
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    });

    test('marks pdf export as opened when launcher succeeds', () async {
      final Directory directory = await Directory.systemTemp.createTemp(
        'report_pdf_export_open_test',
      );
      addTearDown(() async {
        if (await directory.exists()) {
          await directory.delete(recursive: true);
        }
      });

      final ReportPdfExportService service = ReportPdfExportService(
        resolveDirectory: () async => directory,
        launchFile: (_) async => true,
        loadRegularFont: () async => pw.Font.helvetica(),
        loadBoldFont: () async => pw.Font.helveticaBold(),
      );

      final ReportPdfExportResult result = await service.export(
        title: 'BCN Sales Analysis by Qty',
        columns: const <FrappeReportColumn>[
          FrappeReportColumn(label: 'Qty', fieldname: 'qty'),
        ],
        rows: const <List<dynamic>>[
          <dynamic>[10],
        ],
      );

      expect(result.opened, isTrue);
    });
  });
}
