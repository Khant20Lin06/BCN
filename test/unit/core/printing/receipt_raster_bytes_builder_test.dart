import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:frappe_mobile_item_app/core/printing/receipt_raster_bytes_builder.dart';
import 'package:frappe_mobile_item_app/core/printing/thermal_printer_config.dart';

void main() {
  group('prepareReceiptRasterImageForEscPos', () {
    test('flattens transparent pixels onto a white background', () {
      final img.Image source = img.Image(width: 1, height: 1, numChannels: 4);
      source.setPixel(0, 0, img.ColorRgba8(0, 0, 0, 0));

      final img.Image prepared = prepareReceiptRasterImageForEscPos(
        source: source,
        targetWidth: 1,
      );

      final img.Pixel pixel = prepared.getPixel(0, 0);
      expect(pixel.r.toInt(), 255);
      expect(pixel.g.toInt(), 255);
      expect(pixel.b.toInt(), 255);
      expect(pixel.a.toInt(), 255);
    });

    test('preserves the source polarity for opaque pixels', () {
      final img.Image source = img.Image(width: 2, height: 1, numChannels: 4);
      source.setPixel(0, 0, img.ColorRgba8(255, 255, 255, 255));
      source.setPixel(1, 0, img.ColorRgba8(0, 0, 0, 255));

      final img.Image prepared = prepareReceiptRasterImageForEscPos(
        source: source,
        targetWidth: 2,
      );

      final img.Pixel leftPixel = prepared.getPixel(0, 0);
      final img.Pixel rightPixel = prepared.getPixel(1, 0);
      expect(leftPixel.r.toInt(), 255);
      expect(leftPixel.g.toInt(), 255);
      expect(leftPixel.b.toInt(), 255);
      expect(rightPixel.r.toInt(), 0);
      expect(rightPixel.g.toInt(), 0);
      expect(rightPixel.b.toInt(), 0);
    });

    test('trims excess white margins before resizing the receipt image', () {
      final img.Image source = img.Image(width: 40, height: 20, numChannels: 4);
      img.fill(source, color: img.ColorRgb8(255, 255, 255));
      for (int y = 6; y <= 13; y += 1) {
        for (int x = 14; x <= 25; x += 1) {
          source.setPixel(x, y, img.ColorRgb8(0, 0, 0));
        }
      }

      final img.Image prepared = prepareReceiptRasterImageForEscPos(
        source: source,
        targetWidth: 16,
      );

      int darkColumns = 0;
      for (int x = 0; x < prepared.width; x += 1) {
        bool hasDarkPixel = false;
        for (int y = 0; y < prepared.height; y += 1) {
          final img.Pixel pixel = prepared.getPixel(x, y);
          if (pixel.r.toInt() < 245 ||
              pixel.g.toInt() < 245 ||
              pixel.b.toInt() < 245) {
            hasDarkPixel = true;
            break;
          }
        }
        if (hasDarkPixel) {
          darkColumns += 1;
        }
      }

      expect(prepared.width, 16);
      expect(darkColumns, greaterThanOrEqualTo(8));
    });

    test('converts faint gray text into stronger black pixels for printing', () {
      final img.Image source = img.Image(width: 12, height: 12, numChannels: 4);
      img.fill(source, color: img.ColorRgb8(255, 255, 255));
      for (int y = 3; y <= 8; y += 1) {
        source.setPixel(6, y, img.ColorRgb8(180, 180, 180));
      }

      final img.Image prepared = prepareReceiptRasterImageForEscPos(
        source: source,
        targetWidth: 12,
      );

      int darkPixels = 0;
      for (int y = 0; y < prepared.height; y += 1) {
        for (int x = 0; x < prepared.width; x += 1) {
          final img.Pixel pixel = prepared.getPixel(x, y);
          final bool isDark =
              pixel.r.toInt() == 0 &&
              pixel.g.toInt() == 0 &&
              pixel.b.toInt() == 0;
          final bool isWhite =
              pixel.r.toInt() == 255 &&
              pixel.g.toInt() == 255 &&
              pixel.b.toInt() == 255;
          expect(isDark || isWhite, isTrue);
          if (isDark) {
            darkPixels += 1;
          }
        }
      }

      expect(darkPixels, greaterThan(6));
    });

    test('uses a larger render profile for 58 mm than 80 mm', () {
      final img.Image source = img.Image(width: 30, height: 18, numChannels: 4);
      img.fill(source, color: img.ColorRgb8(255, 255, 255));
      for (int y = 3; y <= 14; y += 1) {
        for (int x = 6; x <= 23; x += 1) {
          source.setPixel(x, y, img.ColorRgb8(0, 0, 0));
        }
      }

      final img.Image prepared58 = prepareReceiptRasterImageForEscPos(
        source: source,
        targetWidth: 60,
      );
      final img.Image prepared80 = prepareReceiptRasterImageForEscPos(
        source: source,
        targetWidth: 60,
        paperSize: ThermalPrinterPaperSize.mm80,
      );

      expect(prepared58.height, greaterThan(prepared80.height));
    });
  });
}
