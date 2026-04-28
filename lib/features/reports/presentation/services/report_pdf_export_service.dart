import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/printing/receipt_font_loader.dart';
import '../../domain/entities/frappe_report_result.dart';
import 'report_excel_export_service.dart';

final reportPdfExportServiceProvider = Provider<ReportPdfExportService>((Ref ref) {
  return ReportPdfExportService();
});

class ReportPdfExportResult {
  const ReportPdfExportResult({
    required this.filePath,
    required this.opened,
  });

  final String filePath;
  final bool opened;
}

class ReportPdfExportService {
  ReportPdfExportService({
    ReportExportDirectoryResolver? resolveDirectory,
    ReportExportFileLauncher? launchFile,
    ReportExportAccessRequester? requestExportAccess,
    DateTime Function()? now,
    Future<pw.Font> Function()? loadRegularFont,
    Future<pw.Font> Function()? loadBoldFont,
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
       _loadRegularFont = loadRegularFont ?? loadReceiptRegularFont,
       _loadBoldFont = loadBoldFont ?? loadReceiptBoldFont;

  final ReportExportDirectoryResolver _resolveDirectory;
  final ReportExportFileLauncher _launchFile;
  final DateTime Function() _now;
  final Future<pw.Font> Function() _loadRegularFont;
  final Future<pw.Font> Function() _loadBoldFont;

  Future<pw.Font>? _regularFontFuture;
  Future<pw.Font>? _boldFontFuture;

  Future<ReportPdfExportResult> export({
    required String title,
    required List<FrappeReportColumn> columns,
    required List<List<dynamic>> rows,
    List<FrappeReportSummaryItem> summary = const <FrappeReportSummaryItem>[],
    Map<String, dynamic>? filters,
  }) async {
    final Directory directory = await _resolveDirectory();
    await directory.create(recursive: true);

    final String timestamp = DateFormat('yyyyMMdd_HHmmss').format(_now());
    final String fileName =
        '${_sanitizeFileName(title.toLowerCase())}_$timestamp.pdf';
    final File file = File(p.join(directory.path, fileName));
    final Uint8List bytes = await _buildPdfBytes(
      title: title,
      columns: columns,
      rows: rows,
      summary: summary,
      filters: filters ?? const <String, dynamic>{},
    );
    await file.writeAsBytes(bytes, flush: true);
    return _openExportedFile(file);
  }

  Future<Uint8List> _buildPdfBytes({
    required String title,
    required List<FrappeReportColumn> columns,
    required List<List<dynamic>> rows,
    required List<FrappeReportSummaryItem> summary,
    required Map<String, dynamic> filters,
  }) async {
    final pw.Font regularFont = await (_regularFontFuture ??=
        _loadRegularFont.call());
    final pw.Font boldFont = await (_boldFontFuture ??= _loadBoldFont.call());
    final List<pw.Font> fallbackFonts = <pw.Font>[
      pw.Font.helvetica(),
      pw.Font.helveticaBold(),
      regularFont,
      boldFont,
    ];
    final pw.Document document = pw.Document();
    final _ReportPdfTextStyles textStyles = _ReportPdfTextStyles(
      regularFont: regularFont,
      boldFont: boldFont,
      fallbackFonts: fallbackFonts,
    );

    final List<List<String>> tableData = rows
        .map(
          (List<dynamic> row) => List<String>.generate(
            columns.length,
            (int index) => _formatValue(index < row.length ? row[index] : null),
            growable: false,
          ),
        )
        .toList(growable: false);

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        theme: pw.ThemeData.withFont(
          base: regularFont,
          bold: boldFont,
          fontFallback: fallbackFonts,
        ),
        margin: const pw.EdgeInsets.all(20),
        build: (pw.Context context) {
          return <pw.Widget>[
            pw.Text(
              title,
              style: textStyles.title,
            ),
            if (filters.isNotEmpty) ...<pw.Widget>[
              pw.SizedBox(height: 8),
              pw.Wrap(
                spacing: 10,
                runSpacing: 4,
                children: filters.entries
                    .where((MapEntry<String, dynamic> entry) {
                      final dynamic value = entry.value;
                      if (value == null) {
                        return false;
                      }
                      if (value is String) {
                        return value.trim().isNotEmpty;
                      }
                      if (value is Iterable) {
                        return value.isNotEmpty;
                      }
                      return true;
                    })
                    .map(
                      (MapEntry<String, dynamic> entry) => pw.Text(
                        '${_humanizeKey(entry.key)}: ${_formatFilterValue(entry.value)}',
                        style: textStyles.filter,
                      ),
                    )
                    .toList(growable: false),
              ),
            ],
            if (summary.isNotEmpty) ...<pw.Widget>[
              pw.SizedBox(height: 10),
              pw.Wrap(
                spacing: 10,
                runSpacing: 8,
                children: summary
                    .map(
                      (FrappeReportSummaryItem item) => pw.Container(
                        width: 160,
                        padding: const pw.EdgeInsets.all(8),
                        decoration: pw.BoxDecoration(
                          border: pw.Border.all(color: PdfColors.grey300),
                          borderRadius: const pw.BorderRadius.all(
                            pw.Radius.circular(6),
                          ),
                        ),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.center,
                          children: <pw.Widget>[
                            pw.Text(
                              item.label,
                              textAlign: pw.TextAlign.center,
                              style: textStyles.summaryLabel,
                            ),
                            pw.SizedBox(height: 4),
                            pw.Text(
                              _formatValue(item.value),
                              textAlign: pw.TextAlign.center,
                              style: textStyles.summaryValue,
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(growable: false),
              ),
            ],
            pw.SizedBox(height: 12),
            pw.TableHelper.fromTextArray(
              headers: columns
                  .map((FrappeReportColumn column) => column.label)
                  .toList(growable: false),
              data: tableData,
              headerStyle: textStyles.tableHeader,
              headerDecoration: const pw.BoxDecoration(
                color: PdfColors.blue50,
              ),
              cellStyle: textStyles.tableCell,
              cellAlignments: <int, pw.Alignment>{
                for (int index = 0; index < columns.length; index++)
                  index: _isNumericColumn(columns[index])
                      ? pw.Alignment.centerRight
                      : pw.Alignment.centerLeft,
              },
              cellPadding: const pw.EdgeInsets.symmetric(
                horizontal: 6,
                vertical: 5,
              ),
            ),
          ];
        },
      ),
    );

    return Uint8List.fromList(await document.save());
  }

  Future<ReportPdfExportResult> _openExportedFile(File file) async {
    bool opened = false;
    try {
      opened = await _launchFile(Uri.file(file.path));
    } catch (_) {
      opened = false;
    }

    return ReportPdfExportResult(filePath: file.path, opened: opened);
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
            // Try next candidate.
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
      // Best-effort only.
    }
  }

  String _formatValue(dynamic value) {
    if (value == null) {
      return '-';
    }
    if (value is num) {
      return NumberFormat('#,##0.##').format(value);
    }
    final String text = value.toString().trim();
    return text.isEmpty ? '-' : text;
  }

  String _formatFilterValue(dynamic value) {
    if (value is Iterable) {
      return value.map((dynamic item) => _formatValue(item)).join(', ');
    }
    return _formatValue(value);
  }

  String _humanizeKey(String input) {
    return input
        .split('_')
        .where((String part) => part.trim().isNotEmpty)
        .map(
          (String part) =>
              '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}',
        )
        .join(' ');
  }

  bool _isNumericColumn(FrappeReportColumn column) {
    final String key = '${column.fieldname} ${column.label}'.toLowerCase();
    final String fieldType = (column.fieldtype ?? '').trim().toLowerCase();
    return fieldType == 'currency' ||
        fieldType == 'float' ||
        fieldType == 'int' ||
        fieldType == 'check' ||
        key.contains('qty') ||
        key.contains('amount') ||
        key.contains('total') ||
        key.contains('balance') ||
        key.contains('rate') ||
        key.contains('price') ||
        key.contains('credit') ||
        key.contains('debit');
  }

  String _sanitizeFileName(String input) {
    final String sanitized = input
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    return sanitized.isEmpty ? 'report' : sanitized;
  }
}

class _ReportPdfTextStyles {
  _ReportPdfTextStyles({
    required pw.Font regularFont,
    required pw.Font boldFont,
    required List<pw.Font> fallbackFonts,
  }) : title = pw.TextStyle(
         fontSize: 18,
         fontWeight: pw.FontWeight.bold,
         fontNormal: regularFont,
         fontBold: boldFont,
         fontFallback: fallbackFonts,
       ),
       filter = pw.TextStyle(
         fontSize: 10,
         fontNormal: regularFont,
         fontBold: boldFont,
         fontFallback: fallbackFonts,
       ),
       summaryLabel = pw.TextStyle(
         fontSize: 10,
         color: PdfColors.grey700,
         fontNormal: regularFont,
         fontBold: boldFont,
         fontFallback: fallbackFonts,
       ),
       summaryValue = pw.TextStyle(
         fontSize: 14,
         fontWeight: pw.FontWeight.bold,
         fontNormal: regularFont,
         fontBold: boldFont,
         fontFallback: fallbackFonts,
       ),
       tableHeader = pw.TextStyle(
         fontSize: 10,
         fontWeight: pw.FontWeight.bold,
         fontNormal: regularFont,
         fontBold: boldFont,
         fontFallback: fallbackFonts,
       ),
       tableCell = pw.TextStyle(
         fontSize: 9,
         fontNormal: regularFont,
         fontBold: boldFont,
         fontFallback: fallbackFonts,
       );

  final pw.TextStyle title;
  final pw.TextStyle filter;
  final pw.TextStyle summaryLabel;
  final pw.TextStyle summaryValue;
  final pw.TextStyle tableHeader;
  final pw.TextStyle tableCell;
}
