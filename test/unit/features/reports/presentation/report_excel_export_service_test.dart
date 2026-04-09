import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frappe_mobile_item_app/features/reports/domain/entities/frappe_report_result.dart';
import 'package:frappe_mobile_item_app/features/reports/presentation/services/report_excel_export_service.dart';

void main() {
  group('ReportExcelExportService', () {
    test('exports report rows and summary into xls workbook', () async {
      final Directory directory = await Directory.systemTemp.createTemp(
        'report_export_test',
      );
      addTearDown(() async {
        if (await directory.exists()) {
          await directory.delete(recursive: true);
        }
      });

      final ReportExcelExportService service = ReportExcelExportService(
        resolveDirectory: () async => directory,
        launchFile: (_) async => false,
        now: () => DateTime(2026, 4, 7, 16, 35),
      );

      final ReportExcelExportResult result = await service.export(
        title: 'BCN Sales Summary by Item',
        columns: const <FrappeReportColumn>[
          FrappeReportColumn(label: 'Item', fieldname: 'item_code'),
          FrappeReportColumn(label: 'Amount', fieldname: 'amount'),
        ],
        rows: const <List<dynamic>>[
          <dynamic>['ITEM-001', 1200],
          <dynamic>['ITEM-002', 2500.5],
        ],
        summary: const <FrappeReportSummaryItem>[
          FrappeReportSummaryItem(label: 'Grand Total', value: 3700.5),
        ],
      );

      expect(result.filePath, endsWith('.xls'));
      expect(result.opened, isFalse);

      final File file = File(result.filePath);
      expect(await file.exists(), isTrue);

      final String content = await file.readAsString();
      expect(content, contains('BCN Sales Summary by Item'));
      expect(content, contains('ITEM-001'));
      expect(content, contains('3700.5'));
      expect(content, contains('Summary'));
    });

    test('marks export as opened when launcher succeeds', () async {
      final Directory directory = await Directory.systemTemp.createTemp(
        'report_export_open_test',
      );
      addTearDown(() async {
        if (await directory.exists()) {
          await directory.delete(recursive: true);
        }
      });

      final ReportExcelExportService service = ReportExcelExportService(
        resolveDirectory: () async => directory,
        launchFile: (_) async => true,
      );

      final ReportExcelExportResult result = await service.export(
        title: 'Available Batch Report',
        columns: const <FrappeReportColumn>[
          FrappeReportColumn(label: 'Batch', fieldname: 'batch_no'),
        ],
        rows: const <List<dynamic>>[
          <dynamic>['A01'],
        ],
      );

      expect(result.opened, isTrue);
    });

    test('uses server-side export when available', () async {
      final Directory directory = await Directory.systemTemp.createTemp(
        'report_export_server_test',
      );
      addTearDown(() async {
        if (await directory.exists()) {
          await directory.delete(recursive: true);
        }
      });

      final ReportExcelExportService service = ReportExcelExportService(
        resolveDirectory: () async => directory,
        launchFile: (_) async => false,
        requestServerExport: (Map<String, dynamic> params) async {
          expect(params['report_name'], 'Available Batch Report');
          expect(params['file_format_type'], 'Excel');
          return Response<dynamic>(
            requestOptions: RequestOptions(path: '/api/method/frappe.desk.query_report.export_query'),
            data: Uint8List.fromList(<int>[0x50, 0x4B, 0x03, 0x04, 0x14, 0x00]),
            headers: Headers.fromMap(<String, List<String>>{
              'content-disposition': <String>['attachment; filename="available_batch.xlsx"'],
            }),
          );
        },
      );

      final ReportExcelExportResult result = await service.export(
        title: 'Available Batch Report',
        reportName: 'Available Batch Report',
        filters: const <String, dynamic>{'company': 'BCN'},
        columns: const <FrappeReportColumn>[
          FrappeReportColumn(label: 'Batch', fieldname: 'batch_no'),
        ],
        rows: const <List<dynamic>>[
          <dynamic>['A01'],
        ],
      );

      expect(result.filePath, endsWith('available_batch.xlsx'));
      expect(await File(result.filePath).exists(), isTrue);
    });

    test('falls back to local export when server export fails', () async {
      final Directory directory = await Directory.systemTemp.createTemp(
        'report_export_fallback_test',
      );
      addTearDown(() async {
        if (await directory.exists()) {
          await directory.delete(recursive: true);
        }
      });

      final ReportExcelExportService service = ReportExcelExportService(
        resolveDirectory: () async => directory,
        launchFile: (_) async => false,
        requestServerExport: (_) async {
          throw DioException(
            requestOptions: RequestOptions(path: '/api/method/frappe.desk.query_report.export_query'),
          );
        },
        now: () => DateTime(2026, 4, 7, 16, 50),
      );

      final ReportExcelExportResult result = await service.export(
        title: 'BCN Stock Balance with Prices',
        reportName: 'BCN Stock Balance with Prices',
        filters: const <String, dynamic>{'company': 'BCN'},
        columns: const <FrappeReportColumn>[
          FrappeReportColumn(label: 'Item', fieldname: 'item_code'),
        ],
        rows: const <List<dynamic>>[
          <dynamic>['ITEM-001'],
        ],
      );

      expect(result.filePath, endsWith('.xls'));
      final String content = await File(result.filePath).readAsString();
      expect(content, contains('BCN Stock Balance with Prices'));
      expect(content, contains('ITEM-001'));
    });
  });
}
