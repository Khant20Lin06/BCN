import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/secure_storage_service.dart';
import 'receipt_raster_bytes_builder.dart';
import 'thermal_printer_config.dart';
import 'wifi_printer_config.dart';
import 'wifi_printer_device.dart';

typedef WifiReceiptBytesBuilder = Future<List<int>> Function({
  required Uint8List pdfBytes,
  required ThermalPrinterPaperSize paperSize,
});

typedef WifiReceiptImageBytesBuilder = Future<List<int>> Function({
  required Uint8List imageBytes,
  required ThermalPrinterPaperSize paperSize,
});

final wifiReceiptServiceProvider = Provider<WifiReceiptService>((Ref ref) {
  return WifiReceiptService(ref.read(secureStorageServiceProvider));
});

class WifiReceiptService {
  WifiReceiptService(
    this._storageService, {
    WifiReceiptBytesBuilder? receiptBytesBuilder,
    WifiReceiptImageBytesBuilder? imageReceiptBytesBuilder,
    Future<Socket> Function(String host, int port, {Duration? timeout})? socketConnect,
    Duration connectionTimeout = const Duration(seconds: 8),
  }) : _receiptBytesBuilder =
           receiptBytesBuilder ?? buildEscPosReceiptBytesFromPdf,
       _imageReceiptBytesBuilder =
           imageReceiptBytesBuilder ?? buildEscPosReceiptBytesFromImage,
       _socketConnect = socketConnect ?? Socket.connect,
       _connectionTimeout = connectionTimeout;

  final SecureStorageService? _storageService;
  final WifiReceiptBytesBuilder _receiptBytesBuilder;
  final WifiReceiptImageBytesBuilder _imageReceiptBytesBuilder;
  final Future<Socket> Function(String host, int port, {Duration? timeout})
      _socketConnect;
  final Duration _connectionTimeout;

  // ── Saved printer persistence ─────────────────────────────

  Future<WifiPrinterConfig?> getSavedPrinter() async {
    return _storageService?.getPreferredWifiPrinter();
  }

  Future<void> savePreferredPrinter(WifiPrinterConfig printer) async {
    await _storageService?.savePreferredWifiPrinter(printer);
  }

  Future<void> clearPreferredPrinter() async {
    await _storageService?.clearPreferredWifiPrinter();
  }

  Future<String?> getPreferredPrintFormat() async {
    return _storageService?.getPreferredWifiPrintFormat();
  }

  Future<void> savePreferredPrintFormat(String? format) async {
    await _storageService?.savePreferredWifiPrintFormat(format);
  }

  // ── Connectivity test ─────────────────────────────────────

  /// Returns null when the printer is reachable, or an error string when not.
  /// Does not send any data — connect + close only (same pattern as reference).
  Future<String?> testConnection(String ipAddress, int port) async {
    try {
      final Socket socket = await _socketConnect(
        ipAddress.trim(),
        port,
        timeout: _connectionTimeout,
      );
      try {
        await socket.flush();
        await socket.close();
      } catch (_) {}
      return null;
    } on SocketException catch (e) {
      return 'Cannot reach $ipAddress:$port — ${e.message}';
    } catch (e) {
      return 'Connection failed: $e';
    }
  }

  // ── Print via TCP ─────────────────────────────────────────

  /// Sends raw ESC-POS bytes built from [pdfBytes] to the printer over TCP.
  Future<String?> printPdfBytes({
    required WifiPrinterConfig printer,
    required Uint8List pdfBytes,
  }) async {
    final List<int> escPosBytes = await _receiptBytesBuilder(
      pdfBytes: pdfBytes,
      paperSize: printer.paperSize,
    );
    return _sendBytes(printer, escPosBytes);
  }

  /// Sends raw ESC-POS bytes built from [imageBytes] to the printer over TCP.
  Future<String?> printImageBytes({
    required WifiPrinterConfig printer,
    required Uint8List imageBytes,
  }) async {
    final List<int> escPosBytes = await _imageReceiptBytesBuilder(
      imageBytes: imageBytes,
      paperSize: printer.paperSize,
    );
    return _sendBytes(printer, escPosBytes);
  }

  /// Sends raw [bytes] directly to the printer over TCP.
  Future<String?> printRawBytes({
    required WifiPrinterConfig printer,
    required List<int> bytes,
  }) {
    return _sendBytes(printer, bytes);
  }

  Future<String?> _sendBytes(WifiPrinterConfig printer, List<int> bytes) async {
    final String host = printer.ipAddress.trim();
    if (host.isEmpty) {
      return 'Printer IP address is not configured.';
    }
    Socket? socket;
    try {
      // 1. Connect (raw TCP — no http/scheme, just host + port).
      socket = await _socketConnect(
        host,
        printer.port,
        timeout: _connectionTimeout,
      );
      // 2. Send ESC/POS bytes.
      socket.add(bytes);
      // 3. flush() is required — without it the data stays in the buffer
      //    and may never reach the printer.
      await socket.flush();
      return null;
    } on SocketException catch (e) {
      return 'Cannot reach ${printer.displayName} — ${e.message}';
    } catch (e) {
      return 'Print failed: $e';
    } finally {
      // 4. Always disconnect cleanly.
      try {
        await socket?.flush();
        await socket?.close();
      } catch (_) {}
    }
  }

  // ── Manual device entry ───────────────────────────────────

  /// Wraps a manually entered IP/port as a [WifiPrinterDevice] for display.
  static WifiPrinterDevice deviceFromAddress({
    required String ipAddress,
    required int port,
    String name = '',
  }) {
    return WifiPrinterDevice(
      name: name,
      ipAddress: ipAddress.trim(),
      port: port,
    );
  }
}
