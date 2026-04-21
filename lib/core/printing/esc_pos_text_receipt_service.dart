import 'dart:typed_data';

import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'app_receipt_models.dart';
import 'receipt_font_loader.dart';
import 'thermal_printer_config.dart';

typedef EscPosFontLoader = Future<pw.Font> Function();
typedef EscPosLineImageRenderer =
    Future<img.Image?> Function({
      required String text,
      required ThermalPrinterPaperSize paperSize,
      required PosAlign align,
      required bool bold,
      required double fontSize,
    });

final escPosTextReceiptServiceProvider = Provider<EscPosTextReceiptService>((
  Ref ref,
) {
  return EscPosTextReceiptService();
});

class EscPosTextReceiptService {
  EscPosTextReceiptService({
    EscPosFontLoader? loadRegularFont,
    EscPosFontLoader? loadBoldFont,
    EscPosLineImageRenderer? lineImageRenderer,
  }) : _loadRegularFont =
           loadRegularFont ?? loadReceiptRegularFont,
       _loadBoldFont = loadBoldFont ?? loadReceiptBoldFont,
       _lineImageRenderer = lineImageRenderer;

  final EscPosFontLoader _loadRegularFont;
  final EscPosFontLoader _loadBoldFont;
  final EscPosLineImageRenderer? _lineImageRenderer;

  Future<pw.Font>? _regularFontFuture;
  Future<pw.Font>? _boldFontFuture;

  Future<List<int>> buildReceiptBytes({
    required AppReceiptDocument receipt,
    required ThermalPrinterPaperSize paperSize,
  }) async {
    final CapabilityProfile profile = await CapabilityProfile.load();
    final Generator generator = Generator(
      paperSize == ThermalPrinterPaperSize.mm80 ? PaperSize.mm80 : PaperSize.mm58,
      profile,
    );
    final _EscPosTextStyles styles = _EscPosTextStyles.forPaperSize(paperSize);
    final List<int> bytes = <int>[...generator.reset()];

    bytes.addAll(
      await _appendSmartLine(
        generator,
        text: receipt.title,
        paperSize: paperSize,
        styles: styles.titleStyle,
        imageStyle: styles.titleImageStyle,
      ),
    );

    if (_hasText(receipt.subtitle)) {
      bytes.addAll(
        await _appendSmartLine(
          generator,
          text: receipt.subtitle!,
          paperSize: paperSize,
          styles: styles.subtitleStyle,
          imageStyle: styles.subtitleImageStyle,
        ),
      );
    }

    if (receipt.metadata.isNotEmpty) {
      bytes.addAll(generator.hr(linesAfter: 0));
      for (final AppReceiptMetaRow row in receipt.metadata) {
        bytes.addAll(
          await _appendMetadataRow(
            generator,
            row: row,
            paperSize: paperSize,
            styles: styles,
          ),
        );
      }
    }

    if (receipt.items.isNotEmpty) {
      bytes.addAll(generator.hr(linesAfter: 0));
      for (final AppReceiptItemRow item in receipt.items) {
        bytes.addAll(
          await _appendItemRow(
            generator,
            item: item,
            paperSize: paperSize,
            styles: styles,
          ),
        );
      }
    }

    if (receipt.totals.isNotEmpty) {
      bytes.addAll(generator.hr(linesAfter: 0));
      for (final AppReceiptTotalRow row in receipt.totals) {
        bytes.addAll(
          await _appendTotalRow(
            generator,
            row: row,
            paperSize: paperSize,
            styles: styles,
          ),
        );
      }
    }

    if (receipt.footerLines.isNotEmpty) {
      bytes.addAll(generator.feed(1));
      for (final String line in receipt.footerLines.where(_hasText)) {
        bytes.addAll(
          await _appendSmartLine(
            generator,
            text: line,
            paperSize: paperSize,
            styles: styles.footerStyle,
            imageStyle: styles.footerImageStyle,
          ),
        );
      }
    }

    bytes.addAll(generator.feed(3));
    bytes.addAll(generator.cut());
    return bytes;
  }

  Future<List<int>> _appendMetadataRow(
    Generator generator, {
    required AppReceiptMetaRow row,
    required ThermalPrinterPaperSize paperSize,
    required _EscPosTextStyles styles,
  }) async {
    if (_requiresImageFallback(row.label) || _requiresImageFallback(row.value)) {
      return _appendImageLine(
        generator,
        text: '${row.label}: ${row.value}',
        paperSize: paperSize,
        imageStyle: styles.metadataImageStyle,
      );
    }

    return generator.row(<PosColumn>[
      PosColumn(
        text: row.label,
        width: styles.labelColumnWidth,
        styles: styles.metadataLabelStyle,
      ),
      PosColumn(
        text: row.value,
        width: 12 - styles.labelColumnWidth,
        styles: styles.metadataValueStyle,
      ),
    ]);
  }

  Future<List<int>> _appendItemRow(
    Generator generator, {
    required AppReceiptItemRow item,
    required ThermalPrinterPaperSize paperSize,
    required _EscPosTextStyles styles,
  }) async {
    final List<int> bytes = <int>[];
    bytes.addAll(
      await _appendSmartLine(
        generator,
        text: item.title,
        paperSize: paperSize,
        styles: styles.itemTitleStyle,
        imageStyle: styles.itemTitleImageStyle,
      ),
    );

    if (_requiresImageFallback(item.quantityLabel) ||
        _requiresImageFallback(item.amountLabel)) {
      bytes.addAll(
        await _appendImageLine(
          generator,
          text: '${item.quantityLabel}   ${item.amountLabel}',
          paperSize: paperSize,
          imageStyle: styles.itemDetailImageStyle,
        ),
      );
    } else {
      bytes.addAll(
        generator.row(<PosColumn>[
          PosColumn(
            text: item.quantityLabel,
            width: 7,
            styles: styles.itemQuantityStyle,
          ),
          PosColumn(
            text: item.amountLabel,
            width: 5,
            styles: styles.itemAmountStyle,
          ),
        ]),
      );
    }

    if (_hasText(item.subtitle)) {
      bytes.addAll(
        await _appendSmartLine(
          generator,
          text: item.subtitle!,
          paperSize: paperSize,
          styles: styles.itemDetailStyle,
          imageStyle: styles.itemDetailImageStyle,
        ),
      );
    }

    for (final String detail in item.detailLines.where(_hasText)) {
      bytes.addAll(
        await _appendSmartLine(
          generator,
          text: detail,
          paperSize: paperSize,
          styles: styles.itemDetailStyle,
          imageStyle: styles.itemDetailImageStyle,
        ),
      );
    }

    return bytes;
  }

  Future<List<int>> _appendTotalRow(
    Generator generator, {
    required AppReceiptTotalRow row,
    required ThermalPrinterPaperSize paperSize,
    required _EscPosTextStyles styles,
  }) async {
    if (_requiresImageFallback(row.label) || _requiresImageFallback(row.value)) {
      return _appendImageLine(
        generator,
        text: '${row.label}: ${row.value}',
        paperSize: paperSize,
        imageStyle: row.emphasize
            ? styles.totalEmphasisImageStyle
            : styles.totalImageStyle,
      );
    }

    final PosStyles lineStyle = row.emphasize
        ? styles.totalEmphasisStyle
        : styles.totalStyle;
    return generator.row(<PosColumn>[
      PosColumn(
        text: row.label,
        width: 7,
        styles: lineStyle,
      ),
      PosColumn(
        text: row.value,
        width: 5,
        styles: lineStyle.copyWith(align: PosAlign.right),
      ),
    ]);
  }

  Future<List<int>> _appendSmartLine(
    Generator generator, {
    required String text,
    required ThermalPrinterPaperSize paperSize,
    required PosStyles styles,
    required _EscPosImageLineStyle imageStyle,
  }) async {
    if (!_hasText(text)) {
      return const <int>[];
    }
    if (_requiresImageFallback(text)) {
      return _appendImageLine(
        generator,
        text: text,
        paperSize: paperSize,
        imageStyle: imageStyle,
      );
    }
    return generator.text(text, styles: styles, linesAfter: 0);
  }

  Future<List<int>> _appendImageLine(
    Generator generator, {
    required String text,
    required ThermalPrinterPaperSize paperSize,
    required _EscPosImageLineStyle imageStyle,
  }) async {
    final EscPosLineImageRenderer? lineImageRenderer = _lineImageRenderer;
    final img.Image? lineImage = lineImageRenderer != null
        ? await lineImageRenderer(
            text: text,
            paperSize: paperSize,
            align: imageStyle.align,
            bold: imageStyle.bold,
            fontSize: imageStyle.fontSize,
          )
        : await _renderLineImage(
            text: text,
            paperSize: paperSize,
            imageStyle: imageStyle,
          );
    if (lineImage == null) {
      return generator.text(text, styles: imageStyle.fallbackTextStyle);
    }
    return <int>[
      ...generator.image(lineImage, align: imageStyle.align),
      ...generator.feed(1),
    ];
  }

  Future<img.Image?> _renderLineImage({
    required String text,
    required ThermalPrinterPaperSize paperSize,
    required _EscPosImageLineStyle imageStyle,
  }) async {
    final pw.Font regularFont = await (_regularFontFuture ??=
        _loadRegularFont.call());
    final pw.Font boldFont = await (_boldFontFuture ??= _loadBoldFont.call());
    final PdfPageFormat pageFormat = paperSize == ThermalPrinterPaperSize.mm80
        ? PdfPageFormat(PdfPageFormat.roll80.width, imageStyle.pageHeight)
        : PdfPageFormat(PdfPageFormat.roll57.width, imageStyle.pageHeight);
    final pw.Document document = pw.Document();
    document.addPage(
      pw.Page(
        pageFormat: pageFormat,
        margin: pw.EdgeInsets.zero,
        build: (_) {
          return pw.Container(
            color: PdfColors.white,
            width: double.infinity,
            height: double.infinity,
            padding: pw.EdgeInsets.symmetric(
              horizontal: 6,
              vertical: 4,
            ),
            child: pw.Align(
              alignment: _toPdfAlignment(imageStyle.align),
              child: pw.Text(
                text,
                textAlign: _toPdfTextAlign(imageStyle.align),
                style: pw.TextStyle(
                  font: imageStyle.bold ? boldFont : regularFont,
                  fontSize: imageStyle.fontSize,
                  fontWeight: imageStyle.bold
                      ? pw.FontWeight.bold
                      : pw.FontWeight.normal,
                ),
              ),
            ),
          );
        },
      ),
    );

    final Uint8List pdfBytes = Uint8List.fromList(await document.save());
    await for (final PdfRaster page in Printing.raster(pdfBytes, dpi: imageStyle.dpi)) {
      final Uint8List pngBytes = await page.toPng();
      final img.Image? decoded = img.decodePng(pngBytes);
      if (decoded == null) {
        continue;
      }
      return _cropToInkBounds(decoded);
    }

    return null;
  }

  img.Image _cropToInkBounds(img.Image source) {
    int minX = source.width;
    int minY = source.height;
    int maxX = -1;
    int maxY = -1;

    for (int y = 0; y < source.height; y++) {
      for (int x = 0; x < source.width; x++) {
        final img.Pixel pixel = source.getPixel(x, y);
        final bool hasInk =
            pixel.r.toInt() < 245 ||
            pixel.g.toInt() < 245 ||
            pixel.b.toInt() < 245;
        if (!hasInk) {
          continue;
        }
        if (x < minX) {
          minX = x;
        }
        if (x > maxX) {
          maxX = x;
        }
        if (y < minY) {
          minY = y;
        }
        if (y > maxY) {
          maxY = y;
        }
      }
    }

    if (maxX < 0 || maxY < 0) {
      return source;
    }

    const int padding = 6;
    final int cropX = (minX - padding).clamp(0, source.width - 1);
    final int cropY = (minY - padding).clamp(0, source.height - 1);
    final int cropWidth =
        (maxX - minX + 1 + padding * 2).clamp(1, source.width - cropX);
    final int cropHeight =
        (maxY - minY + 1 + padding * 2).clamp(1, source.height - cropY);

    return img.copyCrop(
      source,
      x: cropX,
      y: cropY,
      width: cropWidth,
      height: cropHeight,
    );
  }

  bool _requiresImageFallback(String text) {
    for (final int rune in text.runes) {
      if (rune > 0x7f) {
        return true;
      }
    }
    return false;
  }

  static bool _hasText(String? value) => (value ?? '').trim().isNotEmpty;

  pw.Alignment _toPdfAlignment(PosAlign align) {
    switch (align) {
      case PosAlign.center:
        return pw.Alignment.center;
      case PosAlign.right:
        return pw.Alignment.centerRight;
      case PosAlign.left:
        return pw.Alignment.centerLeft;
    }
  }

  pw.TextAlign _toPdfTextAlign(PosAlign align) {
    switch (align) {
      case PosAlign.center:
        return pw.TextAlign.center;
      case PosAlign.right:
        return pw.TextAlign.right;
      case PosAlign.left:
        return pw.TextAlign.left;
    }
  }
}

class _EscPosTextStyles {
  const _EscPosTextStyles({
    required this.titleStyle,
    required this.subtitleStyle,
    required this.metadataLabelStyle,
    required this.metadataValueStyle,
    required this.itemTitleStyle,
    required this.itemQuantityStyle,
    required this.itemAmountStyle,
    required this.itemDetailStyle,
    required this.totalStyle,
    required this.totalEmphasisStyle,
    required this.footerStyle,
    required this.titleImageStyle,
    required this.subtitleImageStyle,
    required this.metadataImageStyle,
    required this.itemTitleImageStyle,
    required this.itemDetailImageStyle,
    required this.totalImageStyle,
    required this.totalEmphasisImageStyle,
    required this.footerImageStyle,
    required this.labelColumnWidth,
  });

  final PosStyles titleStyle;
  final PosStyles subtitleStyle;
  final PosStyles metadataLabelStyle;
  final PosStyles metadataValueStyle;
  final PosStyles itemTitleStyle;
  final PosStyles itemQuantityStyle;
  final PosStyles itemAmountStyle;
  final PosStyles itemDetailStyle;
  final PosStyles totalStyle;
  final PosStyles totalEmphasisStyle;
  final PosStyles footerStyle;
  final _EscPosImageLineStyle titleImageStyle;
  final _EscPosImageLineStyle subtitleImageStyle;
  final _EscPosImageLineStyle metadataImageStyle;
  final _EscPosImageLineStyle itemTitleImageStyle;
  final _EscPosImageLineStyle itemDetailImageStyle;
  final _EscPosImageLineStyle totalImageStyle;
  final _EscPosImageLineStyle totalEmphasisImageStyle;
  final _EscPosImageLineStyle footerImageStyle;
  final int labelColumnWidth;

  factory _EscPosTextStyles.forPaperSize(ThermalPrinterPaperSize paperSize) {
    if (paperSize == ThermalPrinterPaperSize.mm80) {
      return _EscPosTextStyles(
        titleStyle: const PosStyles(
          align: PosAlign.center,
          bold: true,
          width: PosTextSize.size2,
          height: PosTextSize.size2,
        ),
        subtitleStyle: const PosStyles(
          align: PosAlign.center,
        ),
        metadataLabelStyle: const PosStyles(
          bold: true,
        ),
        metadataValueStyle: const PosStyles(
          align: PosAlign.right,
        ),
        itemTitleStyle: const PosStyles(
          bold: true,
        ),
        itemQuantityStyle: const PosStyles(),
        itemAmountStyle: const PosStyles(
          align: PosAlign.right,
          bold: true,
        ),
        itemDetailStyle: const PosStyles(
          fontType: PosFontType.fontB,
        ),
        totalStyle: const PosStyles(
          bold: true,
        ),
        totalEmphasisStyle: const PosStyles(
          bold: true,
          width: PosTextSize.size2,
          height: PosTextSize.size2,
        ),
        footerStyle: const PosStyles(
          align: PosAlign.center,
        ),
      titleImageStyle: const _EscPosImageLineStyle(
        align: PosAlign.center,
        bold: true,
        fontSize: 18,
        pageHeight: 60,
        dpi: 210,
      ),
      subtitleImageStyle: const _EscPosImageLineStyle(
        align: PosAlign.center,
        fontSize: 11.5,
      ),
      metadataImageStyle: const _EscPosImageLineStyle(
        fontSize: 11.5,
      ),
      itemTitleImageStyle: const _EscPosImageLineStyle(
        bold: true,
        fontSize: 13.5,
      ),
      itemDetailImageStyle: const _EscPosImageLineStyle(
        fontSize: 11.2,
      ),
      totalImageStyle: const _EscPosImageLineStyle(
        bold: true,
        fontSize: 12.4,
      ),
      totalEmphasisImageStyle: const _EscPosImageLineStyle(
        bold: true,
        fontSize: 14.8,
      ),
      footerImageStyle: const _EscPosImageLineStyle(
        align: PosAlign.center,
        fontSize: 11,
      ),
        labelColumnWidth: 4,
      );
    }

    return _EscPosTextStyles(
      titleStyle: const PosStyles(
        align: PosAlign.center,
        bold: true,
        width: PosTextSize.size2,
        height: PosTextSize.size2,
      ),
      subtitleStyle: const PosStyles(
        align: PosAlign.center,
        bold: true,
      ),
      metadataLabelStyle: const PosStyles(
        bold: true,
      ),
      metadataValueStyle: const PosStyles(
        align: PosAlign.right,
        fontType: PosFontType.fontB,
      ),
      itemTitleStyle: const PosStyles(
        bold: true,
      ),
      itemQuantityStyle: const PosStyles(
        fontType: PosFontType.fontB,
      ),
      itemAmountStyle: const PosStyles(
        align: PosAlign.right,
        bold: true,
      ),
      itemDetailStyle: const PosStyles(
        fontType: PosFontType.fontB,
      ),
      totalStyle: const PosStyles(
        bold: true,
      ),
      totalEmphasisStyle: const PosStyles(
        bold: true,
        width: PosTextSize.size2,
        height: PosTextSize.size2,
      ),
      footerStyle: const PosStyles(
        align: PosAlign.center,
      ),
      titleImageStyle: const _EscPosImageLineStyle(
        align: PosAlign.center,
        bold: true,
        fontSize: 17,
        pageHeight: 58,
        dpi: 210,
      ),
      subtitleImageStyle: const _EscPosImageLineStyle(
        align: PosAlign.center,
        fontSize: 11.2,
      ),
      metadataImageStyle: const _EscPosImageLineStyle(
        fontSize: 11.4,
      ),
      itemTitleImageStyle: const _EscPosImageLineStyle(
        bold: true,
        fontSize: 13.2,
      ),
      itemDetailImageStyle: const _EscPosImageLineStyle(
        fontSize: 10.9,
      ),
      totalImageStyle: const _EscPosImageLineStyle(
        bold: true,
        fontSize: 11.8,
      ),
      totalEmphasisImageStyle: const _EscPosImageLineStyle(
        bold: true,
        fontSize: 14.2,
      ),
      footerImageStyle: const _EscPosImageLineStyle(
        align: PosAlign.center,
        fontSize: 10.8,
      ),
      labelColumnWidth: 5,
    );
  }
}

class _EscPosImageLineStyle {
  const _EscPosImageLineStyle({
    this.align = PosAlign.left,
    this.bold = false,
    required this.fontSize,
    this.pageHeight = 46,
    this.dpi = 200,
  });

  final PosAlign align;
  final bool bold;
  final double fontSize;
  final double pageHeight;
  final double dpi;

  PosStyles get fallbackTextStyle => PosStyles(
    align: align,
    bold: bold,
  );
}
