import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:flutter/painting.dart' as fp;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;

import 'app_receipt_models.dart';
import 'thermal_printer_config.dart';
import '../utils/number_display.dart';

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

enum EscPosReceiptLayout { standard, standaloneForm }

class EscPosTextReceiptService {
  EscPosTextReceiptService({EscPosLineImageRenderer? lineImageRenderer})
    : _lineImageRenderer = lineImageRenderer;

  static Future<CapabilityProfile>? _cachedCapabilityProfile;

  final EscPosLineImageRenderer? _lineImageRenderer;

  double _myanmarFontScale = 1.0;
  double _latinFontScale = 1.0;

  Future<List<int>> buildReceiptBytes({
    required AppReceiptDocument receipt,
    required ThermalPrinterPaperSize paperSize,
    EscPosReceiptLayout layout = EscPosReceiptLayout.standard,
    bool useImageFallback = true,
    double myanmarFontScale = 1.0,
    double latinFontScale = 1.0,
  }) async {
    _myanmarFontScale = myanmarFontScale;
    _latinFontScale = latinFontScale;
    final CapabilityProfile profile = await (_cachedCapabilityProfile ??=
        CapabilityProfile.load());
    final Generator generator = Generator(
      paperSize == ThermalPrinterPaperSize.mm80
          ? PaperSize.mm80
          : PaperSize.mm58,
      profile,
    );
    if (layout == EscPosReceiptLayout.standaloneForm) {
      return _buildStandaloneFormReceiptBytes(
        generator,
        receipt: receipt,
        paperSize: paperSize,
        useImageFallback: useImageFallback,
      );
    }
    return _buildStandardReceiptBytes(
      generator,
      receipt: receipt,
      paperSize: paperSize,
      useImageFallback: useImageFallback,
    );
  }

  Future<List<int>> _buildStandardReceiptBytes(
    Generator generator, {
    required AppReceiptDocument receipt,
    required ThermalPrinterPaperSize paperSize,
    required bool useImageFallback,
  }) async {
    final _EscPosTextStyles styles = _EscPosTextStyles.forPaperSize(paperSize);
    final List<int> bytes = <int>[...generator.reset()];

    bytes.addAll(
      await _appendSmartLine(
        generator,
        text: receipt.title,
        paperSize: paperSize,
        styles: styles.titleStyle,
        imageStyle: styles.titleImageStyle,
        useImageFallback: useImageFallback,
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
          useImageFallback: useImageFallback,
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
            useImageFallback: useImageFallback,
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
            useImageFallback: useImageFallback,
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
            useImageFallback: useImageFallback,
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
            useImageFallback: useImageFallback,
          ),
        );
      }
    }

    bytes.addAll(generator.feed(3));
    bytes.addAll(generator.cut());
    return bytes;
  }

  Future<List<int>> _buildStandaloneFormReceiptBytes(
    Generator generator, {
    required AppReceiptDocument receipt,
    required ThermalPrinterPaperSize paperSize,
    required bool useImageFallback,
  }) async {
    final _StandaloneReceiptLayoutProfile profile =
        _StandaloneReceiptLayoutProfile.forPaperSize(paperSize);
    final List<int> bytes = <int>[...generator.reset()];

    bytes.addAll(
      await _appendImageLine(
        generator,
        text: receipt.title,
        paperSize: paperSize,
        imageStyle: _EscPosImageLineStyle(
          align: PosAlign.center,
          bold: true,
          fontSize: profile.titleFontSize,
        ),
        useImageFallback: useImageFallback,
        trailingFeedLines: 0,
      ),
    );

    if (_hasText(receipt.subtitle)) {
      bytes.addAll(
        await _appendImageLine(
          generator,
          text: receipt.subtitle!,
          paperSize: paperSize,
          imageStyle: _EscPosImageLineStyle(
            align: PosAlign.center,
            fontSize: profile.subtitleFontSize,
          ),
          useImageFallback: useImageFallback,
          trailingFeedLines: 0,
        ),
      );
    }

    if (receipt.metadata.isNotEmpty) {
      bytes.addAll(
        await _appendStandaloneDivider(
          generator,
          profile: profile,
          useImageFallback: useImageFallback,
        ),
      );
      for (final AppReceiptMetaRow row in receipt.metadata) {
        bytes.addAll(
          await _appendStandaloneCompositeRow(
            generator,
            profile: profile,
            cells: <_StandaloneCompositeCell>[
              _StandaloneCompositeCell(
                text: row.label,
                widthFactor: profile.metadataLabelWidth,
                align: PosAlign.left,
              ),
              _StandaloneCompositeCell(
                text: ':',
                widthFactor: profile.metadataColonWidth,
                align: PosAlign.center,
              ),
              _StandaloneCompositeCell(
                text: row.value,
                widthFactor: profile.metadataValueWidth,
                align: PosAlign.left,
              ),
            ],
            fontSize: profile.bodyFontSize,
            useImageFallback: useImageFallback,
            trailingFeedLines: profile.rowFeedLines,
          ),
        );
      }
    }

    if (receipt.items.isNotEmpty) {
      bytes.addAll(
        await _appendStandaloneDivider(
          generator,
          profile: profile,
          useImageFallback: useImageFallback,
        ),
      );
      bytes.addAll(
        await _appendStandaloneCompositeRow(
          generator,
          profile: profile,
          cells: <_StandaloneCompositeCell>[
            _StandaloneCompositeCell(
              text: 'Qty.',
              widthFactor: profile.qtyWidth,
              align: PosAlign.left,
              bold: true,
            ),
            _StandaloneCompositeCell(
              text: 'Item Name',
              widthFactor: profile.itemNameWidth,
              align: PosAlign.left,
              bold: true,
            ),
            _StandaloneCompositeCell(
              text: 'Price',
              widthFactor: profile.priceWidth,
              align: PosAlign.right,
              bold: true,
            ),
            _StandaloneCompositeCell(
              text: 'Amount',
              widthFactor: profile.amountWidth,
              align: PosAlign.right,
              bold: true,
            ),
          ],
          fontSize: profile.headerFontSize,
          useImageFallback: useImageFallback,
          trailingFeedLines: profile.rowFeedLines,
        ),
      );
      bytes.addAll(
        await _appendStandaloneDivider(
          generator,
          profile: profile,
          useImageFallback: useImageFallback,
        ),
      );

      for (final AppReceiptItemRow item in receipt.items) {
        bytes.addAll(
          await _appendStandaloneCompositeRow(
            generator,
            profile: profile,
            cells: <_StandaloneCompositeCell>[
              _StandaloneCompositeCell(
                text: _extractQuantityDisplay(item.quantityLabel),
                widthFactor: profile.qtyWidth,
                align: PosAlign.left,
              ),
              _StandaloneCompositeCell(
                text: item.title,
                widthFactor: profile.itemNameWidth,
                align: PosAlign.left,
              ),
              _StandaloneCompositeCell(
                text: _extractPriceDisplay(item),
                widthFactor: profile.priceWidth,
                align: PosAlign.right,
              ),
              _StandaloneCompositeCell(
                text: item.amountLabel,
                widthFactor: profile.amountWidth,
                align: PosAlign.right,
              ),
            ],
            fontSize: profile.bodyFontSize,
            useImageFallback: useImageFallback,
            trailingFeedLines: profile.rowFeedLines,
          ),
        );
        bytes.addAll(
          await _appendStandaloneItemDetailLines(
            generator,
            profile: profile,
            item: item,
            useImageFallback: useImageFallback,
          ),
        );
      }
    }

    if (receipt.totals.isNotEmpty) {
      bytes.addAll(
        await _appendStandaloneDivider(
          generator,
          profile: profile,
          useImageFallback: useImageFallback,
        ),
      );
      final String totalQuantity = _calculateStandaloneTotalQuantity(
        receipt.items,
      );
      for (int index = 0; index < receipt.totals.length; index++) {
        final AppReceiptTotalRow row = receipt.totals[index];
        bytes.addAll(
          await _appendStandaloneCompositeRow(
            generator,
            profile: profile,
            cells: <_StandaloneCompositeCell>[
              _StandaloneCompositeCell(
                text: index == 0 ? totalQuantity : '',
                widthFactor: profile.qtyWidth,
                align: PosAlign.left,
              ),
              _StandaloneCompositeCell(
                text: row.label,
                widthFactor: profile.itemNameWidth + profile.priceWidth,
                align: PosAlign.left,
              ),
              _StandaloneCompositeCell(
                text: row.value,
                widthFactor: profile.amountWidth,
                align: PosAlign.right,
              ),
            ],
            fontSize: row.emphasize
                ? profile.totalEmphasisFontSize
                : profile.bodyFontSize,
            bold: row.emphasize,
            useImageFallback: useImageFallback,
            trailingFeedLines: profile.rowFeedLines,
          ),
        );
      }
    }

    if (receipt.footerLines.isNotEmpty) {
      bytes.addAll(
        await _appendStandaloneDivider(
          generator,
          profile: profile,
          useImageFallback: useImageFallback,
        ),
      );
      bytes.addAll(generator.feed(1));
      for (final String line in receipt.footerLines.where(_hasText)) {
        bytes.addAll(
          await _appendImageLine(
            generator,
            text: line,
            paperSize: paperSize,
            imageStyle: _EscPosImageLineStyle(
              align: PosAlign.center,
              fontSize: profile.footerFontSize,
            ),
            useImageFallback: useImageFallback,
            trailingFeedLines: 0,
          ),
        );
      }
    }

    bytes.addAll(generator.feed(profile.trailingFeedLines));
    bytes.addAll(generator.cut());
    return bytes;
  }

  Future<List<int>> _appendMetadataRow(
    Generator generator, {
    required AppReceiptMetaRow row,
    required ThermalPrinterPaperSize paperSize,
    required _EscPosTextStyles styles,
    required bool useImageFallback,
  }) async {
    if (styles.useCompactStackedLayout) {
      return _appendStackedPair(
        generator,
        label: row.label,
        value: row.value,
        paperSize: paperSize,
        labelStyle: styles.metadataLabelStyle,
        valueStyle: styles.metadataValueStyle,
        labelImageStyle: styles.metadataImageStyle,
        valueImageStyle: styles.metadataImageStyle.copyWith(
          align: PosAlign.right,
        ),
        useImageFallback: useImageFallback,
      );
    }

    if (useImageFallback &&
        (_requiresImageFallback(row.label) ||
            _requiresImageFallback(row.value))) {
      return _appendImageLine(
        generator,
        text: '${row.label}: ${row.value}',
        paperSize: paperSize,
        imageStyle: _resolveImageStyleForText(
          '${row.label}: ${row.value}',
          styles.metadataImageStyle,
        ),
        useImageFallback: useImageFallback,
      );
    }

    return generator.row(<PosColumn>[
      PosColumn(
        text: useImageFallback ? row.label : _safePrinterText(row.label),
        width: styles.labelColumnWidth,
        styles: styles.metadataLabelStyle,
      ),
      PosColumn(
        text: useImageFallback ? row.value : _safePrinterText(row.value),
        width: 12 - styles.labelColumnWidth,
        styles: styles.metadataValueStyle,
      ),
    ]);
  }

  Future<List<int>> _appendStandaloneCompositeRow(
    Generator generator, {
    required _StandaloneReceiptLayoutProfile profile,
    required List<_StandaloneCompositeCell> cells,
    required double fontSize,
    required bool useImageFallback,
    bool bold = false,
    int trailingFeedLines = 0,
  }) async {
    if (!_shouldRenderStandaloneCompositeAsImage(
      cells,
      useImageFallback: useImageFallback,
    )) {
      return _appendStandaloneTextCompositeRow(
        generator,
        cells: cells,
        bold: bold,
        fontSize: fontSize,
        trailingFeedLines: trailingFeedLines,
      );
    }
    final img.Image? rowImage = await _renderStandaloneCompositeRowImage(
      profile: profile,
      cells: cells,
      fontSize: fontSize,
      bold: bold,
    );
    if (rowImage == null) {
      return generator.text(
        cells
            .map((_StandaloneCompositeCell cell) => cell.text)
            .where((String text) => text.isNotEmpty)
            .join('  '),
      );
    }
    return <int>[
      ...generator.image(rowImage, align: PosAlign.center),
      if (trailingFeedLines > 0) ...generator.feed(trailingFeedLines),
    ];
  }

  bool _shouldRenderStandaloneCompositeAsImage(
    List<_StandaloneCompositeCell> cells, {
    required bool useImageFallback,
  }) {
    if (!useImageFallback) {
      return false;
    }
    // Keep the standalone receipt layout fully image-based when the user
    // enables Myanmar font support so column widths stay visually consistent.
    return true;
  }

  Future<List<int>> _appendStandaloneItemDetailLines(
    Generator generator, {
    required _StandaloneReceiptLayoutProfile profile,
    required AppReceiptItemRow item,
    required bool useImageFallback,
  }) async {
    final List<String> visibleLines = _visibleStandaloneDetailLines(item);
    if (visibleLines.isEmpty) {
      return const <int>[];
    }

    final List<int> bytes = <int>[];
    for (final String detailLine in visibleLines) {
      bytes.addAll(
        await _appendStandaloneCompositeRow(
          generator,
          profile: profile,
          cells: <_StandaloneCompositeCell>[
            _StandaloneCompositeCell(
              text: '',
              widthFactor: profile.qtyWidth,
              align: PosAlign.left,
            ),
            _StandaloneCompositeCell(
              text: detailLine,
              widthFactor:
                  profile.itemNameWidth +
                  profile.priceWidth +
                  profile.amountWidth,
              align: PosAlign.left,
            ),
          ],
          fontSize: profile.footerFontSize,
          useImageFallback: useImageFallback,
          trailingFeedLines: profile.rowFeedLines,
        ),
      );
    }
    return bytes;
  }

  List<int> _appendStandaloneTextCompositeRow(
    Generator generator, {
    required List<_StandaloneCompositeCell> cells,
    required double fontSize,
    required bool bold,
    required int trailingFeedLines,
  }) {
    final List<int> widths = _standaloneColumnWidths(
      cells.map((_StandaloneCompositeCell cell) => cell.widthFactor).toList(),
    );
    final bool useFontB = fontSize <= 12.4;
    final List<PosColumn> columns = <PosColumn>[];
    for (int index = 0; index < cells.length; index++) {
      final _StandaloneCompositeCell cell = cells[index];
      columns.add(
        PosColumn(
          text: _safePrinterText(cell.text),
          width: widths[index],
          styles: PosStyles(
            align: cell.align,
            bold: bold || cell.bold,
            fontType: useFontB ? PosFontType.fontB : PosFontType.fontA,
          ),
        ),
      );
    }

    return <int>[
      ...generator.row(columns),
      if (trailingFeedLines > 0) ...generator.feed(trailingFeedLines),
    ];
  }

  List<int> _standaloneColumnWidths(List<double> widthFactors) {
    final List<int> widths = widthFactors
        .map((double factor) => (factor * 12).round().clamp(1, 12))
        .toList(growable: false);
    int total = widths.fold<int>(0, (int sum, int value) => sum + value);
    int index = widths.length - 1;
    while (total != 12 && widths.isNotEmpty) {
      if (total > 12 && widths[index] > 1) {
        widths[index] = widths[index] - 1;
        total -= 1;
      } else if (total < 12 && widths[index] < 12) {
        widths[index] = widths[index] + 1;
        total += 1;
      }
      index -= 1;
      if (index < 0) {
        index = widths.length - 1;
      }
    }
    return widths;
  }

  Future<List<int>> _appendStackedPair(
    Generator generator, {
    required String label,
    required String value,
    required ThermalPrinterPaperSize paperSize,
    required PosStyles labelStyle,
    required PosStyles valueStyle,
    required _EscPosImageLineStyle labelImageStyle,
    required _EscPosImageLineStyle valueImageStyle,
    required bool useImageFallback,
  }) async {
    return <int>[
      ...await _appendSmartLine(
        generator,
        text: label,
        paperSize: paperSize,
        styles: labelStyle,
        imageStyle: labelImageStyle,
        useImageFallback: useImageFallback,
      ),
      ...await _appendSmartLine(
        generator,
        text: value,
        paperSize: paperSize,
        styles: valueStyle,
        imageStyle: valueImageStyle,
        useImageFallback: useImageFallback,
      ),
    ];
  }

  Future<List<int>> _appendStandaloneDivider(
    Generator generator, {
    required _StandaloneReceiptLayoutProfile profile,
    required bool useImageFallback,
  }) async {
    if (!useImageFallback) {
      return generator.hr(linesAfter: 0);
    }
    final img.Image divider = _renderStandaloneDividerImage(profile: profile);
    return <int>[...generator.image(divider, align: PosAlign.center)];
  }

  img.Image _renderStandaloneDividerImage({
    required _StandaloneReceiptLayoutProfile profile,
  }) {
    final img.Image canvas = img.Image(
      width: profile.canvasWidth,
      height: 12,
      numChannels: 4,
    );
    img.fill(canvas, color: img.ColorRgb8(255, 255, 255));

    final int startX = profile.horizontalPadding.round();
    final int endX = canvas.width - profile.horizontalPadding.round() - 1;
    const int dashLength = 8;
    const int gapLength = 5;
    const int lineHeight = 1;
    const int lineY = 6;

    for (int x = startX; x <= endX; x += dashLength + gapLength) {
      final int dashEnd = (x + dashLength).clamp(startX, endX);
      for (int drawX = x; drawX <= dashEnd; drawX++) {
        for (int drawY = lineY; drawY < lineY + lineHeight; drawY++) {
          canvas.setPixel(drawX, drawY, img.ColorRgb8(0, 0, 0));
        }
      }
    }

    return canvas;
  }

  Future<img.Image?> _renderStandaloneCompositeRowImage({
    required _StandaloneReceiptLayoutProfile profile,
    required List<_StandaloneCompositeCell> cells,
    required double fontSize,
    required bool bold,
  }) async {
    final int canvasWidth = profile.canvasWidth;
    final double horizontalPadding = profile.horizontalPadding;
    final double verticalPadding = profile.verticalPadding;
    final double cellGap = profile.cellGap;
    final double contentWidth =
        canvasWidth - (horizontalPadding * 2) - (cellGap * (cells.length - 1));
    if (contentWidth <= 0) {
      return null;
    }

    final List<fp.TextPainter> painters = <fp.TextPainter>[];
    final List<double> cellWidths = <double>[];

    for (final _StandaloneCompositeCell cell in cells) {
      final double width = contentWidth * cell.widthFactor;
      cellWidths.add(width);
      final bool containsMyanmar = _containsMyanmarScript(cell.text);
      final fp.TextPainter painter = fp.TextPainter(
        text: fp.TextSpan(
          text: cell.text,
          style: fp.TextStyle(
            color: const ui.Color(0xFF000000),
            fontSize: containsMyanmar
                ? fontSize * profile.myanmarScale * _myanmarFontScale
                : fontSize * profile.latinScale * _latinFontScale,
            height: containsMyanmar ? 1.26 : 1.12,
            fontFamily: containsMyanmar ? 'NotoSansMyanmar' : null,
            fontWeight: cell.bold || bold
                ? fp.FontWeight.w700
                : fp.FontWeight.w500,
            fontFamilyFallback: const <String>[
              'NotoSansMyanmar',
              'Noto Sans Myanmar',
              'Pyidaungsu',
              'Myanmar Text',
              'Roboto',
              'sans-serif',
            ],
          ),
        ),
        textDirection: ui.TextDirection.ltr,
        textAlign: _toFlutterTextAlign(cell.align),
        locale: const ui.Locale('my'),
      )..layout(maxWidth: width.clamp(8, canvasWidth.toDouble()));
      painters.add(painter);
    }

    final double rowHeight = painters.fold<double>(
      0,
      (double current, fp.TextPainter painter) =>
          painter.height > current ? painter.height : current,
    );
    final int canvasHeight = (rowHeight + (verticalPadding * 2)).ceil().clamp(
      24,
      300,
    );

    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final ui.Canvas canvas = ui.Canvas(
      recorder,
      ui.Rect.fromLTWH(0, 0, canvasWidth.toDouble(), canvasHeight.toDouble()),
    );
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, canvasWidth.toDouble(), canvasHeight.toDouble()),
      ui.Paint()..color = const ui.Color(0xFFFFFFFF),
    );

    double dx = horizontalPadding;
    for (int index = 0; index < painters.length; index++) {
      final fp.TextPainter painter = painters[index];
      final _StandaloneCompositeCell cell = cells[index];
      final double width = cellWidths[index];
      final double paintX = switch (cell.align) {
        PosAlign.left => dx,
        PosAlign.center => dx + ((width - painter.width) / 2),
        PosAlign.right => dx + width - painter.width,
      };
      final double paintY =
          verticalPadding + ((rowHeight - painter.height) / 2);
      painter.paint(canvas, ui.Offset(paintX, paintY));
      dx += width + cellGap;
    }

    final ui.Image rendered = await recorder.endRecording().toImage(
      canvasWidth,
      canvasHeight,
    );
    final ByteData? pngByteData = await rendered.toByteData(
      format: ui.ImageByteFormat.png,
    );
    rendered.dispose();
    final Uint8List? pngBytes = pngByteData?.buffer.asUint8List();
    if (pngBytes == null) {
      return null;
    }
    final img.Image? decoded = img.decodePng(pngBytes);
    if (decoded == null) {
      return null;
    }
    return _cropVerticalWhitespace(decoded);
  }

  Future<List<int>> _appendItemRow(
    Generator generator, {
    required AppReceiptItemRow item,
    required ThermalPrinterPaperSize paperSize,
    required _EscPosTextStyles styles,
    required bool useImageFallback,
  }) async {
    final List<int> bytes = <int>[];
    bytes.addAll(
      await _appendSmartLine(
        generator,
        text: item.title,
        paperSize: paperSize,
        styles: styles.itemTitleStyle,
        imageStyle: styles.itemTitleImageStyle,
        useImageFallback: useImageFallback,
      ),
    );

    if (useImageFallback &&
        (_requiresImageFallback(item.quantityLabel) ||
            _requiresImageFallback(item.amountLabel))) {
      bytes.addAll(
        await _appendImageLine(
          generator,
          text: '${item.quantityLabel}   ${item.amountLabel}',
          paperSize: paperSize,
          imageStyle: _resolveImageStyleForText(
            '${item.quantityLabel}   ${item.amountLabel}',
            styles.itemDetailImageStyle,
          ),
          useImageFallback: useImageFallback,
        ),
      );
    } else {
      bytes.addAll(
        generator.row(<PosColumn>[
          PosColumn(
            text: useImageFallback
                ? item.quantityLabel
                : _safePrinterText(item.quantityLabel),
            width: 7,
            styles: styles.itemQuantityStyle,
          ),
          PosColumn(
            text: useImageFallback
                ? item.amountLabel
                : _safePrinterText(item.amountLabel),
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
          useImageFallback: useImageFallback,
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
          useImageFallback: useImageFallback,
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
    required bool useImageFallback,
  }) async {
    if (styles.useCompactStackedLayout) {
      final PosStyles valueStyle = row.emphasize
          ? styles.totalEmphasisStyle.copyWith(align: PosAlign.right)
          : styles.totalStyle.copyWith(align: PosAlign.right);
      final _EscPosImageLineStyle valueImageStyle = row.emphasize
          ? styles.totalEmphasisImageStyle.copyWith(align: PosAlign.right)
          : styles.totalImageStyle.copyWith(align: PosAlign.right);
      return _appendStackedPair(
        generator,
        label: row.label,
        value: row.value,
        paperSize: paperSize,
        labelStyle: styles.totalStyle,
        valueStyle: valueStyle,
        labelImageStyle: styles.totalImageStyle,
        valueImageStyle: valueImageStyle,
        useImageFallback: useImageFallback,
      );
    }

    if (useImageFallback &&
        (_requiresImageFallback(row.label) ||
            _requiresImageFallback(row.value))) {
      final String combined = '${row.label}: ${row.value}';
      return _appendImageLine(
        generator,
        text: combined,
        paperSize: paperSize,
        imageStyle: _resolveImageStyleForText(
          combined,
          row.emphasize
              ? styles.totalEmphasisImageStyle
              : styles.totalImageStyle,
        ),
        useImageFallback: useImageFallback,
      );
    }

    final PosStyles lineStyle = row.emphasize
        ? styles.totalEmphasisStyle
        : styles.totalStyle;
    return generator.row(<PosColumn>[
      PosColumn(
        text: useImageFallback ? row.label : _safePrinterText(row.label),
        width: 7,
        styles: lineStyle,
      ),
      PosColumn(
        text: useImageFallback ? row.value : _safePrinterText(row.value),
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
    required bool useImageFallback,
  }) async {
    if (!_hasText(text)) {
      return const <int>[];
    }
    if (useImageFallback && _requiresImageFallback(text)) {
      return _appendImageLine(
        generator,
        text: text,
        paperSize: paperSize,
        imageStyle: _resolveImageStyleForText(text, imageStyle),
        useImageFallback: useImageFallback,
      );
    }
    return generator.text(
      useImageFallback ? text : _safePrinterText(text),
      styles: styles,
      linesAfter: 0,
    );
  }

  Future<List<int>> _appendImageLine(
    Generator generator, {
    required String text,
    required ThermalPrinterPaperSize paperSize,
    required _EscPosImageLineStyle imageStyle,
    required bool useImageFallback,
    int trailingFeedLines = 1,
  }) async {
    if (!useImageFallback) {
      return <int>[
        ...generator.text(
          _safePrinterText(text),
          styles: imageStyle.fallbackTextStyle,
        ),
        if (trailingFeedLines > 0) ...generator.feed(trailingFeedLines),
      ];
    }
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
      if (trailingFeedLines > 0) ...generator.feed(trailingFeedLines),
    ];
  }

  Future<img.Image?> _renderLineImage({
    required String text,
    required ThermalPrinterPaperSize paperSize,
    required _EscPosImageLineStyle imageStyle,
  }) async {
    final bool containsMyanmar = _containsMyanmarScript(text);
    final double horizontalPadding = paperSize == ThermalPrinterPaperSize.mm80
        ? 18
        : 14;
    final double verticalPadding = paperSize == ThermalPrinterPaperSize.mm80
        ? 10
        : 9;
    final int canvasWidth = paperSize == ThermalPrinterPaperSize.mm80
        ? 560
        : 380;
    final double effectiveFontSize = containsMyanmar
        ? imageStyle.fontSize * 1.42 * _myanmarFontScale
        : imageStyle.fontSize * _latinFontScale;
    final double effectiveLineHeight = containsMyanmar ? 1.3 : 1.18;

    final fp.TextPainter textPainter = fp.TextPainter(
      text: fp.TextSpan(
        text: text,
        style: fp.TextStyle(
          color: const ui.Color(0xFF000000),
          fontSize: effectiveFontSize,
          height: effectiveLineHeight,
          fontFamily: containsMyanmar ? 'NotoSansMyanmar' : null,
          fontWeight: imageStyle.bold ? fp.FontWeight.w700 : fp.FontWeight.w500,
          fontFamilyFallback: const <String>[
            'NotoSansMyanmar',
            'Noto Sans Myanmar',
            'Pyidaungsu',
            'Myanmar Text',
            'Roboto',
            'sans-serif',
          ],
        ),
      ),
      textDirection: ui.TextDirection.ltr,
      textAlign: _toFlutterTextAlign(imageStyle.align),
      locale: const ui.Locale('my'),
      textWidthBasis: fp.TextWidthBasis.longestLine,
    )..layout(maxWidth: canvasWidth - (horizontalPadding * 2));

    final int canvasHeight = (textPainter.height + (verticalPadding * 2))
        .ceil()
        .clamp(24, 240);
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final ui.Canvas canvas = ui.Canvas(
      recorder,
      ui.Rect.fromLTWH(0, 0, canvasWidth.toDouble(), canvasHeight.toDouble()),
    );

    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, canvasWidth.toDouble(), canvasHeight.toDouble()),
      ui.Paint()..color = const ui.Color(0xFFFFFFFF),
    );

    final double dx = switch (imageStyle.align) {
      PosAlign.left => horizontalPadding,
      PosAlign.center => (canvasWidth - textPainter.width) / 2,
      PosAlign.right => canvasWidth - horizontalPadding - textPainter.width,
    };
    textPainter.paint(canvas, ui.Offset(dx, verticalPadding));

    final ui.Image rendered = await recorder.endRecording().toImage(
      canvasWidth,
      canvasHeight,
    );
    final ByteData? pngByteData = await rendered.toByteData(
      format: ui.ImageByteFormat.png,
    );
    rendered.dispose();
    final Uint8List? pngBytes = pngByteData?.buffer.asUint8List();
    if (pngBytes == null) {
      return null;
    }
    final img.Image? decoded = img.decodePng(pngBytes);
    if (decoded == null) {
      return null;
    }
    return _cropToInkBounds(decoded);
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

    const int padding = 10;
    final int cropX = (minX - padding).clamp(0, source.width - 1);
    final int cropY = (minY - padding).clamp(0, source.height - 1);
    final int cropWidth = (maxX - minX + 1 + padding * 2).clamp(
      1,
      source.width - cropX,
    );
    final int cropHeight = (maxY - minY + 1 + padding * 2).clamp(
      1,
      source.height - cropY,
    );

    return img.copyCrop(
      source,
      x: cropX,
      y: cropY,
      width: cropWidth,
      height: cropHeight,
    );
  }

  img.Image _cropVerticalWhitespace(img.Image source) {
    int minY = source.height;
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
        if (y < minY) {
          minY = y;
        }
        if (y > maxY) {
          maxY = y;
        }
      }
    }

    if (maxY < 0) {
      return source;
    }

    const int padding = 2;
    final int cropY = (minY - padding).clamp(0, source.height - 1);
    final int cropHeight = (maxY - minY + 1 + (padding * 2)).clamp(
      1,
      source.height - cropY,
    );

    return img.copyCrop(
      source,
      x: 0,
      y: cropY,
      width: source.width,
      height: cropHeight,
    );
  }

  String _extractQuantityDisplay(String quantityLabel) {
    final double? quantity = _extractQuantityValue(quantityLabel);
    if (quantity == null) {
      return quantityLabel.trim();
    }
    return NumberDisplay.decimal(quantity);
  }

  String _extractPriceDisplay(AppReceiptItemRow item) {
    if (_hasText(item.subtitle)) {
      return _cleanStandalonePriceText(item.subtitle!);
    }

    for (final String candidate in item.detailLines.where(_hasText)) {
      if (_looksLikeStandalonePriceLine(candidate)) {
        return _cleanStandalonePriceText(candidate);
      }
    }

    return '';
  }

  List<String> _visibleStandaloneDetailLines(AppReceiptItemRow item) {
    final List<String> detailLines = item.detailLines
        .where(_hasText)
        .map((String line) => line.trim())
        .toList(growable: false);
    if (detailLines.isEmpty) {
      return const <String>[];
    }
    if (_hasText(item.subtitle)) {
      return detailLines;
    }

    bool skippedPriceLine = false;
    final List<String> visibleLines = <String>[];
    for (final String detailLine in detailLines) {
      if (!skippedPriceLine && _looksLikeStandalonePriceLine(detailLine)) {
        skippedPriceLine = true;
        continue;
      }
      visibleLines.add(detailLine);
    }
    return visibleLines;
  }

  String _calculateStandaloneTotalQuantity(Iterable<AppReceiptItemRow> items) {
    double total = 0;
    bool hasQuantity = false;
    for (final AppReceiptItemRow item in items) {
      final double? quantity = _extractQuantityValue(item.quantityLabel);
      if (quantity == null) {
        continue;
      }
      total += quantity;
      hasQuantity = true;
    }
    if (!hasQuantity) {
      return '';
    }
    return NumberDisplay.decimal(total);
  }

  double? _extractQuantityValue(String quantityLabel) {
    final Match? match = RegExp(
      r'-?\d[\d,]*(?:\.\d+)?|-?\d+(?:,\d+)?',
    ).firstMatch(quantityLabel);
    final String rawValue = match?.group(0)?.trim() ?? '';
    if (rawValue.isEmpty) {
      return null;
    }

    String normalizedValue;
    if (rawValue.contains(',') && !rawValue.contains('.')) {
      final List<String> commaParts = rawValue.split(',');
      final bool looksLikeDecimalComma =
          commaParts.length == 2 &&
          commaParts.first.isNotEmpty &&
          commaParts.last.length <= 2;
      normalizedValue = looksLikeDecimalComma
          ? rawValue.replaceFirst(',', '.')
          : rawValue.replaceAll(',', '');
    } else {
      normalizedValue = rawValue.replaceAll(',', '');
    }

    return double.tryParse(normalizedValue);
  }

  bool _looksLikeStandalonePriceLine(String text) {
    return RegExp(
      r'^(unit|price|rate)\b',
      caseSensitive: false,
    ).hasMatch(text.trim());
  }

  String _cleanStandalonePriceText(String text) {
    return text
        .trim()
        .replaceFirst(
          RegExp(r'^(unit|price|rate)\s*', caseSensitive: false),
          '',
        )
        .replaceFirst(RegExp(r'^[:\-]\s*'), '')
        .trim();
  }

  bool _requiresImageFallback(String text) {
    if (_latinFontScale != 1.0 && _hasText(text)) {
      return true;
    }
    for (final int rune in text.runes) {
      if (rune > 0x7f) {
        return true;
      }
    }
    return false;
  }

  _EscPosImageLineStyle _resolveImageStyleForText(
    String text,
    _EscPosImageLineStyle imageStyle,
  ) {
    if (!_containsMyanmarScript(text)) {
      return imageStyle;
    }
    return imageStyle.copyWith(fontSize: imageStyle.fontSize * 1.22);
  }

  bool _containsMyanmarScript(String text) {
    for (final int rune in text.runes) {
      final bool isMyanmarBlock =
          (rune >= 0x1000 && rune <= 0x109F) ||
          (rune >= 0xA9E0 && rune <= 0xA9FF) ||
          (rune >= 0xAA60 && rune <= 0xAA7F);
      if (isMyanmarBlock) {
        return true;
      }
    }
    return false;
  }

  String _safePrinterText(String text) {
    final StringBuffer buffer = StringBuffer();
    for (final int rune in text.runes) {
      if (rune <= 0xFF) {
        buffer.writeCharCode(rune);
      } else {
        buffer.write('?');
      }
    }
    return buffer.toString();
  }

  static bool _hasText(String? value) => (value ?? '').trim().isNotEmpty;

  fp.TextAlign _toFlutterTextAlign(PosAlign align) {
    switch (align) {
      case PosAlign.center:
        return fp.TextAlign.center;
      case PosAlign.right:
        return fp.TextAlign.right;
      case PosAlign.left:
        return fp.TextAlign.left;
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
    required this.useCompactStackedLayout,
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
  final bool useCompactStackedLayout;

  factory _EscPosTextStyles.forPaperSize(ThermalPrinterPaperSize paperSize) {
    if (paperSize == ThermalPrinterPaperSize.mm80) {
      return _EscPosTextStyles(
        titleStyle: const PosStyles(
          align: PosAlign.center,
          bold: true,
          width: PosTextSize.size2,
          height: PosTextSize.size2,
        ),
        subtitleStyle: const PosStyles(align: PosAlign.center),
        metadataLabelStyle: const PosStyles(bold: true),
        metadataValueStyle: const PosStyles(align: PosAlign.right),
        itemTitleStyle: const PosStyles(bold: true),
        itemQuantityStyle: const PosStyles(),
        itemAmountStyle: const PosStyles(align: PosAlign.right, bold: true),
        itemDetailStyle: const PosStyles(fontType: PosFontType.fontB),
        totalStyle: const PosStyles(bold: true),
        totalEmphasisStyle: const PosStyles(
          bold: true,
          width: PosTextSize.size2,
          height: PosTextSize.size2,
        ),
        footerStyle: const PosStyles(align: PosAlign.center),
        titleImageStyle: const _EscPosImageLineStyle(
          align: PosAlign.center,
          bold: true,
          fontSize: 18,
        ),
        subtitleImageStyle: const _EscPosImageLineStyle(
          align: PosAlign.center,
          fontSize: 11.5,
        ),
        metadataImageStyle: const _EscPosImageLineStyle(fontSize: 11.5),
        itemTitleImageStyle: const _EscPosImageLineStyle(
          bold: true,
          fontSize: 13.5,
        ),
        itemDetailImageStyle: const _EscPosImageLineStyle(fontSize: 11.2),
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
        useCompactStackedLayout: false,
      );
    }

    return _EscPosTextStyles(
      titleStyle: const PosStyles(
        align: PosAlign.center,
        bold: true,
        width: PosTextSize.size2,
        height: PosTextSize.size2,
      ),
      subtitleStyle: const PosStyles(align: PosAlign.center, bold: true),
      metadataLabelStyle: const PosStyles(
        bold: true,
        fontType: PosFontType.fontB,
      ),
      metadataValueStyle: const PosStyles(
        align: PosAlign.right,
        fontType: PosFontType.fontB,
      ),
      itemTitleStyle: const PosStyles(bold: true),
      itemQuantityStyle: const PosStyles(fontType: PosFontType.fontB),
      itemAmountStyle: const PosStyles(align: PosAlign.right, bold: true),
      itemDetailStyle: const PosStyles(fontType: PosFontType.fontB),
      totalStyle: const PosStyles(bold: true, fontType: PosFontType.fontB),
      totalEmphasisStyle: const PosStyles(
        bold: true,
        width: PosTextSize.size1,
        height: PosTextSize.size2,
      ),
      footerStyle: const PosStyles(
        align: PosAlign.center,
        fontType: PosFontType.fontB,
      ),
      titleImageStyle: const _EscPosImageLineStyle(
        align: PosAlign.center,
        bold: true,
        fontSize: 17,
      ),
      subtitleImageStyle: const _EscPosImageLineStyle(
        align: PosAlign.center,
        fontSize: 11.2,
      ),
      metadataImageStyle: const _EscPosImageLineStyle(fontSize: 11.4),
      itemTitleImageStyle: const _EscPosImageLineStyle(
        bold: true,
        fontSize: 13.2,
      ),
      itemDetailImageStyle: const _EscPosImageLineStyle(fontSize: 10.9),
      totalImageStyle: const _EscPosImageLineStyle(bold: true, fontSize: 11.8),
      totalEmphasisImageStyle: const _EscPosImageLineStyle(
        bold: true,
        fontSize: 14.2,
      ),
      footerImageStyle: const _EscPosImageLineStyle(
        align: PosAlign.center,
        fontSize: 10.8,
      ),
      labelColumnWidth: 4,
      useCompactStackedLayout: true,
    );
  }
}

class _EscPosImageLineStyle {
  const _EscPosImageLineStyle({
    this.align = PosAlign.left,
    this.bold = false,
    required this.fontSize,
  });

  final PosAlign align;
  final bool bold;
  final double fontSize;

  _EscPosImageLineStyle copyWith({
    PosAlign? align,
    bool? bold,
    double? fontSize,
  }) {
    return _EscPosImageLineStyle(
      align: align ?? this.align,
      bold: bold ?? this.bold,
      fontSize: fontSize ?? this.fontSize,
    );
  }

  PosStyles get fallbackTextStyle => PosStyles(align: align, bold: bold);
}

class _StandaloneReceiptLayoutProfile {
  const _StandaloneReceiptLayoutProfile({
    required this.canvasWidth,
    required this.titleFontSize,
    required this.subtitleFontSize,
    required this.headerFontSize,
    required this.bodyFontSize,
    required this.totalEmphasisFontSize,
    required this.footerFontSize,
    required this.horizontalPadding,
    required this.verticalPadding,
    required this.cellGap,
    required this.metadataLabelWidth,
    required this.metadataColonWidth,
    required this.metadataValueWidth,
    required this.qtyWidth,
    required this.itemNameWidth,
    required this.priceWidth,
    required this.amountWidth,
    required this.latinScale,
    required this.myanmarScale,
    required this.rowFeedLines,
    required this.trailingFeedLines,
  });

  final int canvasWidth;
  final double titleFontSize;
  final double subtitleFontSize;
  final double headerFontSize;
  final double bodyFontSize;
  final double totalEmphasisFontSize;
  final double footerFontSize;
  final double horizontalPadding;
  final double verticalPadding;
  final double cellGap;
  final double metadataLabelWidth;
  final double metadataColonWidth;
  final double metadataValueWidth;
  final double qtyWidth;
  final double itemNameWidth;
  final double priceWidth;
  final double amountWidth;
  final double latinScale;
  final double myanmarScale;
  final int rowFeedLines;
  final int trailingFeedLines;

  factory _StandaloneReceiptLayoutProfile.forPaperSize(
    ThermalPrinterPaperSize paperSize,
  ) {
    if (paperSize == ThermalPrinterPaperSize.mm80) {
      return const _StandaloneReceiptLayoutProfile(
        canvasWidth: 520,
        titleFontSize: 19.4,
        subtitleFontSize: 13.0,
        headerFontSize: 13.2,
        bodyFontSize: 14.2,
        totalEmphasisFontSize: 15.4,
        footerFontSize: 12.2,
        horizontalPadding: 14,
        verticalPadding: 4,
        cellGap: 6,
        metadataLabelWidth: 0.22,
        metadataColonWidth: 0.04,
        metadataValueWidth: 0.74,
        qtyWidth: 0.08,
        itemNameWidth: 0.48,
        priceWidth: 0.20,
        amountWidth: 0.24,
        latinScale: 1.10,
        myanmarScale: 1.18,
        rowFeedLines: 0,
        trailingFeedLines: 3,
      );
    }

    return const _StandaloneReceiptLayoutProfile(
      canvasWidth: 340,
      titleFontSize: 19.6,
      subtitleFontSize: 13.1,
      headerFontSize: 13.2,
      bodyFontSize: 14.4,
      totalEmphasisFontSize: 15.6,
      footerFontSize: 12.0,
      horizontalPadding: 10,
      verticalPadding: 3,
      cellGap: 4,
      metadataLabelWidth: 0.26,
      metadataColonWidth: 0.05,
      metadataValueWidth: 0.69,
      qtyWidth: 0.09,
      itemNameWidth: 0.45,
      priceWidth: 0.20,
      amountWidth: 0.26,
      latinScale: 1.16,
      myanmarScale: 1.24,
      rowFeedLines: 0,
      trailingFeedLines: 2,
    );
  }
}

class _StandaloneCompositeCell {
  const _StandaloneCompositeCell({
    required this.text,
    required this.widthFactor,
    required this.align,
    this.bold = false,
  });

  final String text;
  final double widthFactor;
  final PosAlign align;
  final bool bold;
}
