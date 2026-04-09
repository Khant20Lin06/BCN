import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/logging/app_logger.dart';
import '../../../../core/network/dio_factory.dart';
import '../../../../core/network/frappe_api_client.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../domain/entities/frappe_report_result.dart';

final reportExcelExportServiceProvider = Provider<ReportExcelExportService>((
  Ref ref,
) {
  final FrappeApiClient apiClient = FrappeApiClient(
    storageService: ref.watch(secureStorageServiceProvider),
    dioFactory: DioFactory(ref.watch(appLoggerProvider)),
  );
  return ReportExcelExportService(
    requestServerExport: (Map<String, dynamic> params) {
      return apiClient.getRaw(
        '/api/method/frappe.desk.query_report.export_query',
        queryParameters: params,
        options: Options(responseType: ResponseType.bytes),
        receiveTimeout: const Duration(seconds: 45),
      );
    },
  );
});

class ReportExcelExportResult {
  const ReportExcelExportResult({
    required this.filePath,
    required this.opened,
  });

  final String filePath;
  final bool opened;
}

typedef ReportExportDirectoryResolver = Future<Directory> Function();
typedef ReportExportFileLauncher = Future<bool> Function(Uri uri);
typedef ReportExportAccessRequester = Future<void> Function();

class ReportExcelExportService {
  ReportExcelExportService({
    ReportExportDirectoryResolver? resolveDirectory,
    ReportExportFileLauncher? launchFile,
    ReportExportAccessRequester? requestExportAccess,
    DateTime Function()? now,
    Future<Response<dynamic>> Function(Map<String, dynamic> params)?
    requestServerExport,
  }) : _resolveDirectory =
           resolveDirectory ??
           _buildDefaultResolveDirectory(
             requestExportAccess ?? _defaultRequestExportAccess,
           ),
       _launchFile =
           launchFile ??
           ((Uri uri) =>
               launchUrl(uri, mode: LaunchMode.externalApplication)),
       _now = now ?? DateTime.now,
       _requestServerExport = requestServerExport;

  final ReportExportDirectoryResolver _resolveDirectory;
  final ReportExportFileLauncher _launchFile;
  final DateTime Function() _now;
  final Future<Response<dynamic>> Function(Map<String, dynamic> params)?
  _requestServerExport;

  Future<ReportExcelExportResult> export({
    required String title,
    required List<FrappeReportColumn> columns,
    required List<List<dynamic>> rows,
    List<FrappeReportSummaryItem> summary = const <FrappeReportSummaryItem>[],
    String? reportName,
    Map<String, dynamic>? filters,
    bool preferServerExport = true,
  }) async {
    if (preferServerExport &&
        _requestServerExport != null &&
        (reportName ?? '').trim().isNotEmpty) {
      try {
        return await _exportFromServer(
          title: title,
          reportName: reportName!.trim(),
          filters: filters ?? const <String, dynamic>{},
        );
      } catch (_) {
        // Fall back to local export when server-side export is unavailable.
      }
    }

    return _exportLocally(
      title: title,
      columns: columns,
      rows: rows,
      summary: summary,
    );
  }

  Future<ReportExcelExportResult> _exportFromServer({
    required String title,
    required String reportName,
    required Map<String, dynamic> filters,
  }) async {
    final Map<String, dynamic> params = <String, dynamic>{
      'report_name': reportName,
      'filters': _jsonMap(filters),
      'applied_filters': _jsonMap(filters),
      'file_format_type': 'Excel',
      'include_filters': 1,
      'include_indentation': 1,
      'ignore_visible_idx': 1,
      'include_hidden_columns': 0,
      'visible_idx': '[]',
      'custom_columns': '[]',
      'export_in_background': 0,
    };

    final Response<dynamic> response = await _requestServerExport!(params);
    final Uint8List bytes = _extractServerBytes(response.data);
    if (!_looksLikeExcelBytes(bytes)) {
      throw StateError('Server did not return an Excel file.');
    }

    final String fileName =
        _extractServerFileName(response) ?? _defaultServerFileName(title);
    final Directory directory = await _resolveDirectory();
    await directory.create(recursive: true);
    final File file = File(p.join(directory.path, fileName));
    await file.writeAsBytes(bytes, flush: true);
    return _openExportedFile(file);
  }

  Future<ReportExcelExportResult> _exportLocally({
    required String title,
    required List<FrappeReportColumn> columns,
    required List<List<dynamic>> rows,
    required List<FrappeReportSummaryItem> summary,
  }) async {
    final Directory directory = await _resolveDirectory();
    await directory.create(recursive: true);

    final String timestamp = DateFormat('yyyyMMdd_HHmmss').format(_now());
    final String fileName =
        '${_sanitizeFileName(title.toLowerCase())}_$timestamp.xls';
    final File file = File(p.join(directory.path, fileName));

    await file.writeAsString(
      _buildWorkbookXml(
        title: title,
        columns: columns,
        rows: rows,
        summary: summary,
      ),
      flush: true,
    );

    return _openExportedFile(file);
  }

  Future<ReportExcelExportResult> _openExportedFile(File file) async {
    bool opened = false;
    try {
      opened = await _launchFile(Uri.file(file.path));
    } catch (_) {
      opened = false;
    }

    return ReportExcelExportResult(
      filePath: file.path,
      opened: opened,
    );
  }

  static ReportExportDirectoryResolver _buildDefaultResolveDirectory(
    ReportExportAccessRequester requestExportAccess,
  ) {
    return () async {
      await requestExportAccess();

      if (Platform.isAndroid) {
        for (final String rawPath in <String>[
          '/storage/emulated/0/Download',
          '/sdcard/Download',
        ]) {
          final Directory publicDirectory = Directory(rawPath);
          try {
            if (!await publicDirectory.exists()) {
              await publicDirectory.create(recursive: true);
            }
            return publicDirectory;
          } catch (_) {
            // Try the next public candidate, then fall back below.
          }
        }
      }

      final List<Directory>? downloadDirectories =
          await getExternalStorageDirectories(type: StorageDirectory.downloads);
      final Directory? downloads = downloadDirectories?.firstWhere(
        (Directory entry) => entry.path.isNotEmpty,
        orElse: () => Directory(''),
      );
      if (downloads != null && downloads.path.isNotEmpty) {
        return downloads;
      }

      final Directory? externalDirectory = await getExternalStorageDirectory();
      if (externalDirectory != null) {
        return externalDirectory;
      }

      return getApplicationDocumentsDirectory();
    };
  }

  static Future<void> _defaultRequestExportAccess() async {
    if (!Platform.isAndroid) {
      return;
    }

    try {
      if (await Permission.manageExternalStorage.isGranted) {
        return;
      }
      final PermissionStatus manageStatus =
          await Permission.manageExternalStorage.request();
      if (manageStatus.isGranted) {
        return;
      }
    } catch (_) {
      // Fall through to storage permission fallback.
    }

    try {
      await Permission.storage.request();
    } catch (_) {
      // Best-effort only. Save logic will fall back if public downloads is blocked.
    }
  }

  String _buildWorkbookXml({
    required String title,
    required List<FrappeReportColumn> columns,
    required List<List<dynamic>> rows,
    required List<FrappeReportSummaryItem> summary,
  }) {
    final StringBuffer buffer = StringBuffer()
      ..writeln('<?xml version="1.0"?>')
      ..writeln('<?mso-application progid="Excel.Sheet"?>')
      ..writeln(
        '<Workbook xmlns="urn:schemas-microsoft-com:office:spreadsheet" '
        'xmlns:o="urn:schemas-microsoft-com:office:office" '
        'xmlns:x="urn:schemas-microsoft-com:office:excel" '
        'xmlns:ss="urn:schemas-microsoft-com:office:spreadsheet" '
        'xmlns:html="http://www.w3.org/TR/REC-html40">',
      )
      ..writeln('<Styles>')
      ..writeln(
        '<Style ss:ID="Header">'
        '<Font ss:Bold="1"/>'
        '<Interior ss:Color="#DCE6F1" ss:Pattern="Solid"/>'
        '</Style>',
      )
      ..writeln(
        '<Style ss:ID="Title">'
        '<Font ss:Bold="1" ss:Size="14"/>'
        '</Style>',
      )
      ..writeln('</Styles>')
      ..writeln('<Worksheet ss:Name="${_escape(_sheetName(title))}">')
      ..writeln('<Table>')
      ..writeln(
        '<Row><Cell ss:MergeAcross="${columns.isEmpty ? 0 : columns.length - 1}" '
        'ss:StyleID="Title"><Data ss:Type="String">${_escape(title)}</Data></Cell></Row>',
      )
      ..writeln('<Row/>')
      ..writeln('<Row>');

    for (final FrappeReportColumn column in columns) {
      buffer.writeln(
        '<Cell ss:StyleID="Header"><Data ss:Type="String">'
        '${_escape(column.label)}'
        '</Data></Cell>',
      );
    }
    buffer.writeln('</Row>');

    for (final List<dynamic> row in rows) {
      buffer.writeln('<Row>');
      for (int index = 0; index < columns.length; index++) {
        final dynamic value = index < row.length ? row[index] : null;
        buffer.writeln(_buildCell(value));
      }
      buffer.writeln('</Row>');
    }

    buffer.writeln('</Table></Worksheet>');

    if (summary.isNotEmpty) {
      buffer.writeln('<Worksheet ss:Name="Summary"><Table>');
      buffer.writeln(
        '<Row>'
        '<Cell ss:StyleID="Header"><Data ss:Type="String">Label</Data></Cell>'
        '<Cell ss:StyleID="Header"><Data ss:Type="String">Value</Data></Cell>'
        '</Row>',
      );
      for (final FrappeReportSummaryItem item in summary) {
        buffer.writeln('<Row>');
        buffer.writeln(
          '<Cell><Data ss:Type="String">${_escape(item.label)}</Data></Cell>',
        );
        buffer.writeln(_buildCell(item.value));
        buffer.writeln('</Row>');
      }
      buffer.writeln('</Table></Worksheet>');
    }

    buffer.writeln('</Workbook>');
    return buffer.toString();
  }

  String _buildCell(dynamic value) {
    if (value is num) {
      return '<Cell><Data ss:Type="Number">${value.toString()}</Data></Cell>';
    }
    final String normalized = (value ?? '').toString();
    return '<Cell><Data ss:Type="String">${_escape(normalized)}</Data></Cell>';
  }

  String _sheetName(String input) {
    final String trimmed = input.trim();
    if (trimmed.isEmpty) {
      return 'Report';
    }
    final String sanitized = trimmed.replaceAll(RegExp(r'[:\\/?*\[\]]'), ' ');
    if (sanitized.length <= 31) {
      return sanitized;
    }
    return sanitized.substring(0, 31);
  }

  String _sanitizeFileName(String input) {
    final String sanitized = input
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    return sanitized.isEmpty ? 'report' : sanitized;
  }

  String _escape(String value) {
    return value
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');
  }

  String _jsonMap(Map<String, dynamic> value) {
    final Map<String, dynamic> compact = <String, dynamic>{};
    value.forEach((String key, dynamic entry) {
      if (entry == null) {
        return;
      }
      if (entry is String && entry.trim().isEmpty) {
        return;
      }
      compact[key] = entry;
    });
    return jsonEncode(compact);
  }

  Uint8List _extractServerBytes(dynamic data) {
    if (data is Uint8List) {
      return data;
    }
    if (data is List<int>) {
      return Uint8List.fromList(data);
    }
    if (data is List<dynamic>) {
      return Uint8List.fromList(data.cast<int>());
    }
    throw StateError('Unexpected server export response type: ${data.runtimeType}');
  }

  bool _looksLikeExcelBytes(Uint8List bytes) {
    if (bytes.length < 4) {
      return false;
    }
    final bool isZipBasedXlsx =
        bytes[0] == 0x50 &&
        bytes[1] == 0x4B &&
        bytes[2] == 0x03 &&
        bytes[3] == 0x04;
    if (isZipBasedXlsx) {
      return true;
    }
    final String head = String.fromCharCodes(
      bytes.take(bytes.length > 32 ? 32 : bytes.length),
    ).trimLeft();
    if (head.startsWith('<?xml') || head.startsWith('<Workbook')) {
      return true;
    }
    if (head.startsWith('<!DOCTYPE') || head.startsWith('<html')) {
      return false;
    }
    return false;
  }

  String? _extractServerFileName(Response<dynamic> response) {
    final String disposition =
        response.headers.value('content-disposition')?.trim() ?? '';
    if (disposition.isEmpty) {
      return null;
    }

    final RegExpMatch? quoted = RegExp(
      r'''filename\*?=(?:UTF-8'')?"?([^";]+)"?''',
      caseSensitive: false,
    ).firstMatch(disposition);
    final String? fileName = quoted?.group(1)?.trim();
    if ((fileName ?? '').isEmpty) {
      return null;
    }
    final String normalized = Uri.decodeComponent(fileName!);
    return normalized.toLowerCase().endsWith('.xlsx')
        ? normalized
        : '$normalized.xlsx';
  }

  String _defaultServerFileName(String title) {
    final String timestamp = DateFormat('yyyyMMdd_HHmmss').format(_now());
    return '${_sanitizeFileName(title.toLowerCase())}_$timestamp.xlsx';
  }
}
