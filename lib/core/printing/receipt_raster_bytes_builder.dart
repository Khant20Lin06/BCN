import 'dart:typed_data';

import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:image/image.dart' as img;
import 'package:printing/printing.dart';

import 'thermal_printer_config.dart';

Future<List<int>> buildEscPosReceiptBytesFromPdf({
  required Uint8List pdfBytes,
  required ThermalPrinterPaperSize paperSize,
}) async {
  final CapabilityProfile profile = await CapabilityProfile.load();
  final Generator generator = Generator(
    paperSize == ThermalPrinterPaperSize.mm80 ? PaperSize.mm80 : PaperSize.mm58,
    profile,
  );

  final int targetWidth = paperSize == ThermalPrinterPaperSize.mm80 ? 576 : 384;
  final List<int> bytes = <int>[...generator.reset()];
  bool hasPage = false;

  await for (final PdfRaster page in Printing.raster(pdfBytes, dpi: 180)) {
    final Uint8List pngBytes = await page.toPng();
    final img.Image? decoded = img.decodePng(pngBytes);
    if (decoded == null) {
      continue;
    }
    hasPage = true;
    final img.Image prepared = decoded.width == targetWidth
        ? decoded
        : img.copyResize(decoded, width: targetWidth);
    bytes.addAll(
      generator.imageRaster(
        prepared,
        align: PosAlign.center,
        imageFn: PosImageFn.graphics,
      ),
    );
    bytes.addAll(generator.feed(1));
  }

  if (!hasPage) {
    return const <int>[];
  }

  bytes.addAll(generator.feed(3));
  bytes.addAll(generator.cut());
  return bytes;
}
