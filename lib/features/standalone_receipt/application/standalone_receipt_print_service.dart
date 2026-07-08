import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/printing/app_receipt_form_input.dart';
import '../../../core/printing/app_receipt_form_mapper.dart';
import '../../../core/printing/esc_pos_text_receipt_service.dart';
import '../../../core/printing/printer_interface.dart';
import '../../../core/printing/thermal_printer_config.dart';
import '../../../core/printing/thermal_receipt_service.dart';
import '../../../core/printing/usb_printer_config.dart';
import '../../../core/printing/usb_receipt_service.dart';
import '../../../core/storage/secure_storage_service.dart';

final standaloneReceiptPrintServiceProvider =
    Provider<StandaloneReceiptPrintService>((Ref ref) {
      return StandaloneReceiptPrintService(
        storageService: ref.read(secureStorageServiceProvider),
        escPosTextReceiptService: ref.read(escPosTextReceiptServiceProvider),
        thermalReceiptService: ref.read(thermalReceiptServiceProvider),
        usbReceiptService: ref.read(usbReceiptServiceProvider),
      );
    });

class StandaloneReceiptPrintService {
  StandaloneReceiptPrintService({
    required SecureStorageService storageService,
    required EscPosTextReceiptService escPosTextReceiptService,
    required ThermalReceiptService thermalReceiptService,
    required UsbReceiptService usbReceiptService,
    AppReceiptFormMapper? mapper,
  }) : _storageService = storageService,
       _escPosTextReceiptService = escPosTextReceiptService,
       _thermalReceiptService = thermalReceiptService,
       _usbReceiptService = usbReceiptService,
       _mapper = mapper ?? const AppReceiptFormMapper();

  final SecureStorageService _storageService;
  final EscPosTextReceiptService _escPosTextReceiptService;
  final ThermalReceiptService _thermalReceiptService;
  final UsbReceiptService _usbReceiptService;
  final AppReceiptFormMapper _mapper;

  Future<PrinterInterface> _loadPreferredInterface() async {
    return await _storageService.getPreferredPrinterInterface() ??
        PrinterInterface.bluetooth;
  }

  Future<StandaloneReceiptPrinterStatus> getPrinterStatus() async {
    final PrinterInterface interface = await _loadPreferredInterface();

    if (interface == PrinterInterface.usb) {
      final UsbPrinterConfig? printer = await _usbReceiptService
          .getSavedPrinter();
      return _buildPrinterStatus(
        interface: interface,
        printerName: printer?.displayName,
        paperSize: printer?.paperSize,
      );
    }

    final ThermalPrinterConfig? printer = await _thermalReceiptService
        .getSavedPrinter();
    return _buildPrinterStatus(
      interface: interface,
      printerName: printer?.displayName,
      paperSize: printer?.paperSize,
    );
  }

  Future<StandaloneReceiptPrintResult> printReceipt(
    AppReceiptFormInput input,
  ) async {
    final PrinterInterface interface = await _loadPreferredInterface();

    if (interface == PrinterInterface.usb) {
      final UsbPrinterConfig? printer = await _usbReceiptService
          .getSavedPrinter();
      if (printer == null) {
        return _missingPrinterResult(interface);
      }
      return _printWithPreparedBytes(
        input: input,
        printerName: printer.displayName,
        paperSize: printer.paperSize,
        warmConnection: () =>
            _usbReceiptService.warmConnection(printer: printer),
        sendBytes: (List<int> bytes) =>
            _usbReceiptService.printEscPosBytes(bytes: bytes, printer: printer),
      );
    }

    final ThermalPrinterConfig? printer = await _thermalReceiptService
        .getSavedPrinter();
    if (printer == null) {
      return _missingPrinterResult(interface);
    }
    return _printWithPreparedBytes(
      input: input,
      printerName: printer.displayName,
      paperSize: printer.paperSize,
      warmConnection: () =>
          _thermalReceiptService.warmConnection(printer: printer),
      sendBytes: (List<int> bytes) => _thermalReceiptService.printEscPosBytes(
        bytes: bytes,
        printer: printer,
      ),
    );
  }

  StandaloneReceiptPrinterStatus _buildPrinterStatus({
    required PrinterInterface interface,
    required String? printerName,
    required ThermalPrinterPaperSize? paperSize,
  }) {
    if (printerName == null || paperSize == null) {
      return StandaloneReceiptPrinterStatus.unconfigured(interface);
    }
    return StandaloneReceiptPrinterStatus(
      interface: interface,
      printerName: printerName,
      paperSize: paperSize,
    );
  }

  StandaloneReceiptPrintResult _missingPrinterResult(
    PrinterInterface interface,
  ) {
    if (interface == PrinterInterface.usb) {
      return const StandaloneReceiptPrintResult.failure(
        'Open Printer Setup and choose a USB printer before printing.',
        needsPrinterSetup: true,
      );
    }
    return const StandaloneReceiptPrintResult.failure(
      'Open Printer Setup and choose a Bluetooth printer before printing.',
      needsPrinterSetup: true,
    );
  }

  Future<StandaloneReceiptPrintResult> _printWithPreparedBytes({
    required AppReceiptFormInput input,
    required String printerName,
    required ThermalPrinterPaperSize paperSize,
    required Future<String?> Function() warmConnection,
    required Future<String?> Function(List<int> bytes) sendBytes,
  }) async {
    final List<int> bytes = await _buildEscPosBytes(
      input: input,
      paperSize: paperSize,
    );
    final String? warmError = await warmConnection();
    if (warmError != null) {
      return StandaloneReceiptPrintResult.failure(warmError);
    }
    final String? printError = await sendBytes(bytes);
    if (printError != null) {
      return StandaloneReceiptPrintResult.failure(printError);
    }
    return StandaloneReceiptPrintResult.success(
      'Receipt sent to $printerName.',
    );
  }

  Future<List<int>> _buildEscPosBytes({
    required AppReceiptFormInput input,
    required ThermalPrinterPaperSize paperSize,
  }) async {
    final receipt = _mapper.map(input);
    final bool useImageFallback =
        await _storageService.getPreferredEscPosImageFallbackEnabled() ?? true;
    final double myanmarFontScale =
        await _storageService.getMyanmarFontScale() ?? 1.0;
    final double latinFontScale =
        await _storageService.getLatinFontScale() ?? 1.0;
    return _escPosTextReceiptService.buildReceiptBytes(
      receipt: receipt,
      paperSize: paperSize,
      layout: EscPosReceiptLayout.standaloneForm,
      useImageFallback: useImageFallback,
      myanmarFontScale: myanmarFontScale,
      latinFontScale: latinFontScale,
    );
  }
}

class StandaloneReceiptPrinterStatus {
  const StandaloneReceiptPrinterStatus({
    required this.interface,
    required this.printerName,
    required this.paperSize,
  });

  const StandaloneReceiptPrinterStatus.unconfigured(this.interface)
    : printerName = null,
      paperSize = null;

  final PrinterInterface interface;
  final String? printerName;
  final ThermalPrinterPaperSize? paperSize;

  bool get isConfigured => printerName != null && paperSize != null;

  String get summary {
    if (!isConfigured) {
      return '${interface.label} printer is not configured yet.';
    }
    return '${interface.label} printer: $printerName (${paperSize!.label})';
  }
}

class StandaloneReceiptPrintResult {
  const StandaloneReceiptPrintResult._({
    required this.isSuccess,
    required this.message,
    this.needsPrinterSetup = false,
  });

  const StandaloneReceiptPrintResult.success(String message)
    : this._(isSuccess: true, message: message);

  const StandaloneReceiptPrintResult.failure(
    String message, {
    bool needsPrinterSetup = false,
  }) : this._(
         isSuccess: false,
         message: message,
         needsPrinterSetup: needsPrinterSetup,
       );

  final bool isSuccess;
  final String message;
  final bool needsPrinterSetup;
}
