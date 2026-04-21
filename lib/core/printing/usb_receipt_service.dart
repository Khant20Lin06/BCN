import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_thermal_printer/flutter_thermal_printer.dart';
import 'package:flutter_thermal_printer/printer_manager.dart';
import 'package:flutter_thermal_printer/utils/printer.dart';

import 'receipt_raster_bytes_builder.dart';
import '../storage/secure_storage_service.dart';
import 'thermal_printer_config.dart';
import 'usb_printer_config.dart';
import 'usb_printer_device.dart';

typedef UsbReceiptBytesBuilder =
    Future<List<int>> Function({
      required Uint8List pdfBytes,
      required ThermalPrinterPaperSize paperSize,
    });

typedef UsbReceiptImageBytesBuilder =
    Future<List<int>> Function({
      required Uint8List imageBytes,
      required ThermalPrinterPaperSize paperSize,
    });

final usbReceiptServiceProvider = Provider<UsbReceiptService>((Ref ref) {
  return UsbReceiptService(ref.read(secureStorageServiceProvider));
});

class UsbReceiptService {
  UsbReceiptService(
    this._storageService, {
    FlutterThermalPrinter? printerManager,
    UsbReceiptBytesBuilder? receiptBytesBuilder,
    UsbReceiptImageBytesBuilder? imageReceiptBytesBuilder,
    Future<bool> Function(Printer device)? isPrinterConnected,
    bool Function()? isAndroid,
    bool Function()? isSupportedPlatform,
    Future<void> Function(Duration duration)? delay,
  }) : _printerManager = printerManager ?? FlutterThermalPrinter.instance,
       _receiptBytesBuilder =
           receiptBytesBuilder ?? buildEscPosReceiptBytesFromPdf,
       _imageReceiptBytesBuilder =
           imageReceiptBytesBuilder ?? buildEscPosReceiptBytesFromImage,
       _isPrinterConnected =
           isPrinterConnected ?? _defaultIsPrinterConnected,
       _isAndroid = isAndroid ?? _defaultIsAndroid,
       _isSupportedPlatform =
           isSupportedPlatform ?? _defaultIsSupportedPlatform,
       _delay = delay ?? Future<void>.delayed;

  static bool _defaultIsAndroid() => Platform.isAndroid;

  static bool _defaultIsSupportedPlatform() =>
      Platform.isAndroid || Platform.isWindows || Platform.isMacOS;

  static Future<bool> _defaultIsPrinterConnected(Printer device) {
    return PrinterManager.instance.isConnected(device);
  }

  final SecureStorageService _storageService;
  final FlutterThermalPrinter _printerManager;
  final UsbReceiptBytesBuilder _receiptBytesBuilder;
  final UsbReceiptImageBytesBuilder _imageReceiptBytesBuilder;
  final Future<bool> Function(Printer device) _isPrinterConnected;
  final bool Function() _isAndroid;
  final bool Function() _isSupportedPlatform;
  final Future<void> Function(Duration duration) _delay;

  Future<String?> ensureUsbReady() async {
    if (!_isSupportedPlatform()) {
      return 'USB receipt printing is not supported on this device.';
    }
    return null;
  }

  Future<List<UsbPrinterDevice>> discoverUsbPrinters() async {
    final String? readyError = await ensureUsbReady();
    if (readyError != null) {
      return const <UsbPrinterDevice>[];
    }

    final Map<String, UsbPrinterDevice> discovered = <String, UsbPrinterDevice>{};
    final StreamSubscription<List<Printer>> subscription = _printerManager
        .devicesStream
        .listen((List<Printer> devices) {
          for (final Printer device in devices) {
            if (device.connectionType != ConnectionType.USB) {
              continue;
            }
            final UsbPrinterDevice usbPrinter = UsbPrinterDevice(
              name: (device.name ?? '').trim(),
              vendorId: (device.vendorId ?? '').trim(),
              productId: (device.productId ?? '').trim(),
              address: (device.address ?? '').trim(),
            );
            final String key =
                '${usbPrinter.vendorId}:${usbPrinter.productId}:${usbPrinter.address}';
            discovered[key] = usbPrinter;
          }
        });

    try {
      await _printerManager.getPrinters(
        refreshDuration: const Duration(seconds: 2),
        connectionTypes: const <ConnectionType>[ConnectionType.USB],
      );
      await Future<void>.delayed(const Duration(seconds: 3));
    } finally {
      await _printerManager.stopScan();
      await subscription.cancel();
    }

    final List<UsbPrinterDevice> printers = discovered.values.toList(growable: false)
      ..sort(
        (UsbPrinterDevice left, UsbPrinterDevice right) => left.displayName
            .toLowerCase()
            .compareTo(right.displayName.toLowerCase()),
      );
    return printers;
  }

  Future<UsbPrinterConfig?> getSavedPrinter() {
    return _storageService.getPreferredUsbPrinter();
  }

  Future<void> savePreferredPrinter(UsbPrinterConfig printer) {
    return _storageService.savePreferredUsbPrinter(printer);
  }

  Future<String?> warmConnection({
    required UsbPrinterConfig printer,
  }) async {
    final String? readyError = await ensureUsbReady();
    if (readyError != null) {
      return readyError;
    }
    final Printer device = _buildPrinterDevice(printer);
    try {
      bool readyToPrint = await _isPrinterConnected(device);
      if (!readyToPrint) {
        await _printerManager.connect(device);
        if (_isAndroid()) {
          await _delay(const Duration(milliseconds: 250));
        }
        readyToPrint = await _isPrinterConnected(device);
      }
      if (!readyToPrint) {
        if (_isAndroid()) {
          return 'Allow USB access for ${printer.displayName}, then tap Print again.';
        }
        return 'Unable to connect to ${printer.displayName}.';
      }
      return null;
    } catch (_) {
      return 'Unable to connect to ${printer.displayName}.';
    }
  }

  Future<String?> printEscPosBytes({
    required List<int> bytes,
    required UsbPrinterConfig printer,
  }) async {
    final String? readyError = await ensureUsbReady();
    if (readyError != null) {
      return readyError;
    }
    if (bytes.isEmpty) {
      return 'Unable to prepare the USB receipt.';
    }
    return _sendEscPosBytes(bytes: bytes, printer: printer);
  }

  Future<void> savePreferredPrintFormat(String? printFormat) {
    return _storageService.savePreferredUsbPrintFormat(printFormat);
  }

  Future<String?> getPreferredPrintFormat() {
    return _storageService.getPreferredUsbPrintFormat();
  }

  Future<String?> printPdfReceipt({
    required Uint8List pdfBytes,
    required UsbPrinterConfig printer,
  }) async {
    final String? readyError = await ensureUsbReady();
    if (readyError != null) {
      return readyError;
    }

    final List<int> bytes = await _receiptBytesBuilder(
      pdfBytes: pdfBytes,
      paperSize: printer.paperSize,
    );
    if (bytes.isEmpty) {
      return 'Unable to prepare the USB receipt.';
    }

    return _sendEscPosBytes(bytes: bytes, printer: printer);
  }

  Future<String?> printImageReceipt({
    required Uint8List imageBytes,
    required UsbPrinterConfig printer,
  }) async {
    final String? readyError = await ensureUsbReady();
    if (readyError != null) {
      return readyError;
    }

    final List<int> bytes = await _imageReceiptBytesBuilder(
      imageBytes: imageBytes,
      paperSize: printer.paperSize,
    );
    if (bytes.isEmpty) {
      return 'Unable to prepare the USB receipt.';
    }

    return _sendEscPosBytes(bytes: bytes, printer: printer);
  }

  Future<String?> _sendEscPosBytes({
    required List<int> bytes,
    required UsbPrinterConfig printer,
  }) async {
    final Printer device = _buildPrinterDevice(printer);

    try {
      bool readyToPrint = await _isPrinterConnected(device);
      if (!readyToPrint) {
        await _printerManager.connect(device);
        if (_isAndroid()) {
          await _delay(const Duration(milliseconds: 250));
        }
        readyToPrint = await _isPrinterConnected(device);
      }

      if (!readyToPrint) {
        if (_isAndroid()) {
          return 'Allow USB access for ${printer.displayName}, then tap Print again.';
        }
        return 'Unable to connect to ${printer.displayName}.';
      }

      await _printerManager.printData(device, bytes, longData: true);
      await savePreferredPrinter(printer);
      return null;
    } catch (_) {
      return 'Unable to print the USB receipt.';
    }
  }

  Printer _buildPrinterDevice(UsbPrinterConfig printer) {
    return Printer(
      name: printer.name.trim().isEmpty ? null : printer.name.trim(),
      address: printer.address.trim().isEmpty ? null : printer.address.trim(),
      vendorId: printer.vendorId.trim().isEmpty ? null : printer.vendorId.trim(),
      productId: printer.productId.trim().isEmpty ? null : printer.productId.trim(),
      connectionType: ConnectionType.USB,
    );
  }
}
