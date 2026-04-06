import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'app_receipt_models.dart';
import 'thermal_printer_config.dart';

typedef PdfFontLoader = Future<pw.Font> Function();

final appReceiptPdfServiceProvider = Provider<AppReceiptPdfService>((Ref ref) {
  return AppReceiptPdfService();
});

class AppReceiptPdfService {
  AppReceiptPdfService({
    PdfFontLoader? loadRegularFont,
    PdfFontLoader? loadBoldFont,
  }) : _loadRegularFont =
           loadRegularFont ?? PdfGoogleFonts.notoSansMyanmarRegular,
       _loadBoldFont = loadBoldFont ?? PdfGoogleFonts.notoSansMyanmarSemiBold;

  final PdfFontLoader _loadRegularFont;
  final PdfFontLoader _loadBoldFont;

  Future<pw.Font>? _regularFontFuture;
  Future<pw.Font>? _boldFontFuture;

  Future<Uint8List> buildReceiptPdf({
    required AppReceiptDocument receipt,
    required ThermalPrinterPaperSize paperSize,
  }) async {
    final pw.Font regularFont = await (_regularFontFuture ??=
        _loadRegularFont.call());
    final pw.Font boldFont = await (_boldFontFuture ??= _loadBoldFont.call());

    final _ReceiptTypography typography = _ReceiptTypography.forPaperSize(
      paperSize,
    );
    final pw.Document document = pw.Document();

    document.addPage(
      pw.Page(
        pageFormat: paperSize == ThermalPrinterPaperSize.mm80
            ? PdfPageFormat.roll80
            : PdfPageFormat.roll57,
        theme: pw.ThemeData.withFont(
          base: regularFont,
          bold: boldFont,
        ),
        build: (pw.Context context) {
          return pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 2),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: <pw.Widget>[
                pw.Center(
                  child: pw.Text(
                    receipt.title,
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(
                      fontSize: typography.titleFontSize,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                if (_hasText(receipt.subtitle))
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(top: 2),
                    child: pw.Center(
                      child: pw.Text(
                        receipt.subtitle!,
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(
                          fontSize: typography.subtitleFontSize,
                        ),
                      ),
                    ),
                  ),
                if (receipt.metadata.isNotEmpty) ...<pw.Widget>[
                  pw.SizedBox(height: typography.sectionSpacing),
                  _buildDivider(),
                  pw.SizedBox(height: typography.rowSpacing),
                  ...receipt.metadata.map(
                    (AppReceiptMetaRow row) =>
                        _buildMetadataRow(row, typography),
                  ),
                ],
                if (receipt.items.isNotEmpty) ...<pw.Widget>[
                  pw.SizedBox(height: typography.sectionSpacing),
                  _buildDivider(),
                  pw.SizedBox(height: typography.rowSpacing),
                  ...receipt.items.map(
                    (AppReceiptItemRow item) => _buildItemRow(item, typography),
                  ),
                ],
                if (receipt.totals.isNotEmpty) ...<pw.Widget>[
                  _buildDivider(),
                  pw.SizedBox(height: typography.rowSpacing),
                  ...receipt.totals.map(
                    (AppReceiptTotalRow row) => _buildTotalRow(row, typography),
                  ),
                ],
                if (receipt.footerLines.isNotEmpty) ...<pw.Widget>[
                  pw.SizedBox(height: typography.sectionSpacing + 2),
                  ...receipt.footerLines
                      .where(_hasText)
                      .map(
                        (String line) => pw.Center(
                          child: pw.Padding(
                            padding: const pw.EdgeInsets.only(bottom: 2),
                            child: pw.Text(
                              line,
                              textAlign: pw.TextAlign.center,
                              style: pw.TextStyle(
                                fontSize: typography.footerFontSize,
                              ),
                            ),
                          ),
                        ),
                      ),
                ],
              ],
            ),
          );
        },
      ),
    );

    return Uint8List.fromList(await document.save());
  }

  pw.Widget _buildMetadataRow(
    AppReceiptMetaRow row,
    _ReceiptTypography typography,
  ) {
    return pw.Padding(
      padding: pw.EdgeInsets.only(bottom: typography.rowSpacing),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.SizedBox(
            width: typography.metaLabelWidth,
            child: pw.Text(
              row.label,
              style: pw.TextStyle(
                fontSize: typography.metadataFontSize,
                color: PdfColors.grey700,
              ),
            ),
          ),
          pw.SizedBox(width: 4),
          pw.Expanded(
            child: pw.Text(
              row.value,
              textAlign: pw.TextAlign.right,
              style: pw.TextStyle(fontSize: typography.metadataFontSize),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildItemRow(
    AppReceiptItemRow item,
    _ReceiptTypography typography,
  ) {
    return pw.Padding(
      padding: pw.EdgeInsets.only(bottom: typography.itemSpacing),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: <pw.Widget>[
              pw.Expanded(
                child: pw.Text(
                  item.title,
                  style: pw.TextStyle(
                    fontSize: typography.itemTitleFontSize,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.SizedBox(width: 6),
              pw.Text(
                item.amountLabel,
                textAlign: pw.TextAlign.right,
                style: pw.TextStyle(
                  fontSize: typography.itemTitleFontSize,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 1),
          pw.Text(
            item.quantityLabel,
            style: pw.TextStyle(
              fontSize: typography.itemDetailFontSize,
              color: PdfColors.grey700,
            ),
          ),
          if (_hasText(item.subtitle))
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 1),
              child: pw.Text(
                item.subtitle!,
                style: pw.TextStyle(
                  fontSize: typography.itemDetailFontSize,
                  color: PdfColors.grey700,
                ),
              ),
            ),
          ...item.detailLines
              .where(_hasText)
              .map(
                (String detail) => pw.Padding(
                  padding: const pw.EdgeInsets.only(top: 1, left: 6),
                  child: pw.Text(
                    detail,
                    style: pw.TextStyle(
                      fontSize: typography.itemDetailFontSize,
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  pw.Widget _buildTotalRow(
    AppReceiptTotalRow row,
    _ReceiptTypography typography,
  ) {
    final pw.TextStyle style = pw.TextStyle(
      fontSize: row.emphasize
          ? typography.totalEmphasisFontSize
          : typography.totalFontSize,
      fontWeight: row.emphasize ? pw.FontWeight.bold : pw.FontWeight.normal,
    );

    return pw.Padding(
      padding: pw.EdgeInsets.only(bottom: typography.rowSpacing),
      child: pw.Row(
        children: <pw.Widget>[
          pw.Expanded(child: pw.Text(row.label, style: style)),
          pw.SizedBox(width: 6),
          pw.Text(row.value, textAlign: pw.TextAlign.right, style: style),
        ],
      ),
    );
  }

  pw.Widget _buildDivider() {
    return pw.Container(
      height: 0.7,
      color: PdfColors.grey400,
    );
  }

  static bool _hasText(String? value) => (value ?? '').trim().isNotEmpty;
}

class _ReceiptTypography {
  const _ReceiptTypography({
    required this.titleFontSize,
    required this.subtitleFontSize,
    required this.metadataFontSize,
    required this.itemTitleFontSize,
    required this.itemDetailFontSize,
    required this.totalFontSize,
    required this.totalEmphasisFontSize,
    required this.footerFontSize,
    required this.metaLabelWidth,
    required this.sectionSpacing,
    required this.rowSpacing,
    required this.itemSpacing,
  });

  final double titleFontSize;
  final double subtitleFontSize;
  final double metadataFontSize;
  final double itemTitleFontSize;
  final double itemDetailFontSize;
  final double totalFontSize;
  final double totalEmphasisFontSize;
  final double footerFontSize;
  final double metaLabelWidth;
  final double sectionSpacing;
  final double rowSpacing;
  final double itemSpacing;

  factory _ReceiptTypography.forPaperSize(ThermalPrinterPaperSize paperSize) {
    if (paperSize == ThermalPrinterPaperSize.mm80) {
      return const _ReceiptTypography(
        titleFontSize: 16,
        subtitleFontSize: 10,
        metadataFontSize: 9.6,
        itemTitleFontSize: 10.8,
        itemDetailFontSize: 9,
        totalFontSize: 10,
        totalEmphasisFontSize: 11.2,
        footerFontSize: 9.4,
        metaLabelWidth: 68,
        sectionSpacing: 6,
        rowSpacing: 3.5,
        itemSpacing: 6,
      );
    }

    return const _ReceiptTypography(
      titleFontSize: 13.5,
      subtitleFontSize: 8.8,
      metadataFontSize: 8.2,
      itemTitleFontSize: 9.2,
      itemDetailFontSize: 8,
      totalFontSize: 8.8,
      totalEmphasisFontSize: 10,
      footerFontSize: 8.4,
      metaLabelWidth: 52,
      sectionSpacing: 5.5,
      rowSpacing: 3,
      itemSpacing: 5,
    );
  }
}
