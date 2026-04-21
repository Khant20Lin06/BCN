import 'dart:typed_data';

import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:image/image.dart' as img;
import 'package:printing/printing.dart';

import 'thermal_printer_config.dart';

Future<List<int>> buildEscPosReceiptBytesFromPdf({
  required Uint8List pdfBytes,
  required ThermalPrinterPaperSize paperSize,
  bool preferCompatibilityMode = false,
}) async {
  final List<img.Image> preparedPages = <img.Image>[];
  final int targetWidth = paperSize == ThermalPrinterPaperSize.mm80 ? 576 : 384;

  await for (final PdfRaster page in Printing.raster(pdfBytes, dpi: 320)) {
    final Uint8List pngBytes = await page.toPng();
    final img.Image? decoded = img.decodePng(pngBytes);
    if (decoded == null) {
      continue;
    }
    preparedPages.add(
      prepareReceiptRasterImageForEscPos(
        source: decoded,
        targetWidth: targetWidth,
        paperSize: paperSize,
      ),
    );
  }

  return _buildEscPosBytesFromPreparedImages(
    pages: preparedPages,
    paperSize: paperSize,
    preferCompatibilityMode: preferCompatibilityMode,
  );
}

Future<List<int>> buildEscPosReceiptBytesFromImage({
  required Uint8List imageBytes,
  required ThermalPrinterPaperSize paperSize,
  bool preferCompatibilityMode = false,
}) async {
  final img.Image? decoded = img.decodeImage(imageBytes);
  if (decoded == null) {
    return const <int>[];
  }

  final int targetWidth = paperSize == ThermalPrinterPaperSize.mm80 ? 576 : 384;
  final img.Image prepared = prepareReceiptRasterImageForEscPos(
    source: decoded,
    targetWidth: targetWidth,
    paperSize: paperSize,
  );

  return _buildEscPosBytesFromPreparedImages(
    pages: <img.Image>[prepared],
    paperSize: paperSize,
    preferCompatibilityMode: preferCompatibilityMode,
  );
}

Future<List<int>> _buildEscPosBytesFromPreparedImages({
  required List<img.Image> pages,
  required ThermalPrinterPaperSize paperSize,
  required bool preferCompatibilityMode,
}) async {
  final CapabilityProfile profile = await CapabilityProfile.load();
  final Generator generator = Generator(
    paperSize == ThermalPrinterPaperSize.mm80 ? PaperSize.mm80 : PaperSize.mm58,
    profile,
  );

  final List<int> bytes = <int>[...generator.reset()];
  for (final img.Image page in pages) {
    for (final img.Image slice in _sliceReceiptImage(page, paperSize: paperSize)) {
      bytes.addAll(
        preferCompatibilityMode
            ? generator.image(
                slice,
                align: PosAlign.center,
              )
            : generator.imageRaster(
                slice,
                align: PosAlign.center,
                imageFn: PosImageFn.graphics,
              ),
      );
    }
  }

  if (pages.isEmpty) {
    return const <int>[];
  }

  bytes.addAll(generator.feed(2));
  bytes.addAll(generator.cut());
  return bytes;
}

Iterable<img.Image> _sliceReceiptImage(
  img.Image source, {
  required ThermalPrinterPaperSize paperSize,
}) sync* {
  final int maxSliceHeight = paperSize == ThermalPrinterPaperSize.mm80 ? 960 : 720;
  if (source.height <= maxSliceHeight) {
    yield source;
    return;
  }

  for (int offsetY = 0; offsetY < source.height; offsetY += maxSliceHeight) {
    final int sliceHeight = (source.height - offsetY) < maxSliceHeight
        ? source.height - offsetY
        : maxSliceHeight;
    yield img.copyCrop(
      source,
      x: 0,
      y: offsetY,
      width: source.width,
      height: sliceHeight,
    );
  }
}

img.Image prepareReceiptRasterImageForEscPos({
  required img.Image source,
  required int targetWidth,
  ThermalPrinterPaperSize paperSize = ThermalPrinterPaperSize.mm58,
}) {
  final _ReceiptRasterProfile profile = _rasterProfileFor(paperSize);
  final img.Image flattened = img.Image(
    width: source.width,
    height: source.height,
    numChannels: 4,
  );

  img.fill(flattened, color: img.ColorRgb8(255, 255, 255));
  img.compositeImage(flattened, source);

  final img.Image trimmed = _trimWhiteMargins(flattened);
  final img.Image resized = trimmed.width == targetWidth
      ? img.Image.from(trimmed)
      : img.copyResize(
          trimmed,
          width: targetWidth,
          interpolation: img.Interpolation.linear,
        );

  final img.Image stretched = img.copyResize(
    resized,
    width: resized.width,
    height: (resized.height * profile.verticalScale).round(),
    interpolation: img.Interpolation.linear,
  );

  return _prepareReadableReceiptText(
    stretched,
    threshold: profile.binaryThreshold,
  );
}

img.Image _trimWhiteMargins(img.Image source) {
  const int whiteThreshold = 250;
  const int padding = 1;

  int left = source.width;
  int top = source.height;
  int right = -1;
  int bottom = -1;

  for (int y = 0; y < source.height; y += 1) {
    for (int x = 0; x < source.width; x += 1) {
      final img.Pixel pixel = source.getPixel(x, y);
      if (pixel.a.toInt() == 0) {
        continue;
      }

      if (pixel.r.toInt() >= whiteThreshold &&
          pixel.g.toInt() >= whiteThreshold &&
          pixel.b.toInt() >= whiteThreshold) {
        continue;
      }

      if (x < left) {
        left = x;
      }
      if (x > right) {
        right = x;
      }
      if (y < top) {
        top = y;
      }
      if (y > bottom) {
        bottom = y;
      }
    }
  }

  if (right < left || bottom < top) {
    return img.Image.from(source);
  }

  final int cropLeft = (left - padding).clamp(0, source.width - 1);
  final int cropTop = (top - padding).clamp(0, source.height - 1);
  final int cropRight = (right + padding).clamp(0, source.width - 1);
  final int cropBottom = (bottom + padding).clamp(0, source.height - 1);

  final int cropWidth = (cropRight - cropLeft) + 1;
  final int cropHeight = (cropBottom - cropTop) + 1;

  return img.copyCrop(
    source,
    x: cropLeft,
    y: cropTop,
    width: cropWidth,
    height: cropHeight,
  );
}

_ReceiptRasterProfile _rasterProfileFor(ThermalPrinterPaperSize paperSize) {
  return switch (paperSize) {
    ThermalPrinterPaperSize.mm80 => const _ReceiptRasterProfile(
      verticalScale: 1.08,
      binaryThreshold: 198,
    ),
    ThermalPrinterPaperSize.mm58 => const _ReceiptRasterProfile(
      verticalScale: 1.13,
      binaryThreshold: 192,
    ),
  };
}

img.Image _prepareReadableReceiptText(
  img.Image source, {
  required int threshold,
}) {
  final img.Image binary = img.Image.from(source);

  for (int y = 0; y < binary.height; y += 1) {
    for (int x = 0; x < binary.width; x += 1) {
      final img.Pixel pixel = binary.getPixel(x, y);
      final double luminance =
          (0.299 * pixel.r.toDouble()) +
          (0.587 * pixel.g.toDouble()) +
          (0.114 * pixel.b.toDouble());
      final bool isDark = luminance < threshold;
      binary.setPixelRgb(x, y, isDark ? 0 : 255, isDark ? 0 : 255, isDark ? 0 : 255);
    }
  }
  return binary;
}

class _ReceiptRasterProfile {
  const _ReceiptRasterProfile({
    required this.verticalScale,
    required this.binaryThreshold,
  });

  final double verticalScale;
  final int binaryThreshold;
}
