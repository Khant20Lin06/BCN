import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/domain/entities/session_entity.dart';
import 'frappe_print_view_page.dart';
import 'thermal_printer_config.dart';

final frappePrintCaptureServiceProvider =
    Provider<FrappePrintCaptureService>((Ref ref) {
      return FrappePrintCaptureService();
    });

class FrappePrintCaptureService {
  FrappePrintCaptureService({MethodChannel? channel})
    : _channel =
          channel ??
          const MethodChannel(
            'com.erpcore.frappe_mobile_item_app/print_capture',
          );

  final MethodChannel _channel;
  final Map<String, _CachedPreviewImage> _previewCache =
      <String, _CachedPreviewImage>{};

  Future<Uint8List> capturePrintPreview({
    required SessionEntity session,
    required String doctype,
    required String documentName,
    required ThermalPrinterPaperSize paperSize,
    String? printFormat,
    bool noLetterhead = false,
    String? languageCode,
  }) async {
    final _PrintCaptureProfile profile = _captureProfileFor(paperSize);
    final Uri previewUri = buildFrappePrintViewUri(
      baseUrl: session.baseUrl,
      doctype: doctype,
      documentName: documentName,
      printFormat: printFormat,
      noLetterhead: noLetterhead,
      languageCode: languageCode,
    );
    final String cacheKey =
        '$previewUri|${paperSize.name}|${session.cookieHeader.hashCode}';
    final _CachedPreviewImage? cachedPreview = _previewCache[cacheKey];
    if (cachedPreview != null &&
        DateTime.now().difference(cachedPreview.capturedAt) <
            const Duration(minutes: 2)) {
      return cachedPreview.bytes;
    }

    try {
      final Uint8List? pngBytes = await _channel.invokeMethod<Uint8List>(
        'capturePrintPreview',
        <String, dynamic>{
          'url': previewUri.toString(),
          'cookieHeader': session.cookieHeader,
          'targetWidthPx': profile.targetWidthPx,
          'textZoomPercent': profile.textZoomPercent,
          'renderDelayMs': profile.renderDelayMs,
        },
      );
      if (pngBytes == null || pngBytes.isEmpty) {
        throw const FormatException('Capture returned no image bytes.');
      }
      _previewCache[cacheKey] = _CachedPreviewImage(
        bytes: pngBytes,
        capturedAt: DateTime.now(),
      );
      return pngBytes;
    } on PlatformException catch (error) {
      final String message = (error.message ?? '').trim();
      throw StateError(
        message.isEmpty ? 'Unable to capture the print preview.' : message,
      );
    }
  }

  _PrintCaptureProfile _captureProfileFor(
    ThermalPrinterPaperSize paperSize,
  ) {
    return switch (paperSize) {
      ThermalPrinterPaperSize.mm80 => const _PrintCaptureProfile(
        targetWidthPx: 840,
        textZoomPercent: 132,
        renderDelayMs: 420,
      ),
      ThermalPrinterPaperSize.mm58 => const _PrintCaptureProfile(
        targetWidthPx: 620,
        textZoomPercent: 148,
        renderDelayMs: 480,
      ),
    };
  }
}

class _PrintCaptureProfile {
  const _PrintCaptureProfile({
    required this.targetWidthPx,
    required this.textZoomPercent,
    required this.renderDelayMs,
  });

  final int targetWidthPx;
  final int textZoomPercent;
  final int renderDelayMs;
}

class _CachedPreviewImage {
  const _CachedPreviewImage({
    required this.bytes,
    required this.capturedAt,
  });

  final Uint8List bytes;
  final DateTime capturedAt;
}
