import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import '../storage/secure_storage_service.dart';
import 'receipt_raster_bytes_builder.dart';
import 'thermal_printer_config.dart';
import 'thermal_printer_device.dart';

typedef ThermalReceiptBytesBuilder =
    Future<List<int>> Function({
      required Uint8List pdfBytes,
      required ThermalPrinterPaperSize paperSize,
      bool preferCompatibilityMode,
    });

typedef ThermalReceiptImageBytesBuilder =
    Future<List<int>> Function({
      required Uint8List imageBytes,
      required ThermalPrinterPaperSize paperSize,
      bool preferCompatibilityMode,
    });

typedef ThermalReadyChecker =
    Future<String?> Function({bool forDiscovery});

final thermalReceiptServiceProvider = Provider<ThermalReceiptService>((Ref ref) {
  return ThermalReceiptService(ref.read(secureStorageServiceProvider));
});

const String kBluetoothPermissionPermanentlyDenied =
    'BLUETOOTH_PERMISSION_PERMANENTLY_DENIED';

class ThermalReceiptService {
  ThermalReceiptService(
    this._storageService, {
    MethodChannel? bluetoothDiscoveryChannel,
    ThermalReceiptBytesBuilder? receiptBytesBuilder,
    ThermalReceiptImageBytesBuilder? imageReceiptBytesBuilder,
    ThermalReadyChecker? readyChecker,
    Future<bool> Function()? connectionStatus,
    Future<void> Function()? disconnect,
    Future<bool> Function(String macAddress)? connect,
    Future<bool> Function(List<int> bytes)? writeBytes,
    Duration warmDisconnectDuration = const Duration(seconds: 35),
  }) : _bluetoothDiscoveryChannel =
           bluetoothDiscoveryChannel ??
           const MethodChannel(
             'com.bcncl.erpnext_mobile/bluetooth_discovery',
           ),
       _receiptBytesBuilder =
           receiptBytesBuilder ?? buildEscPosReceiptBytesFromPdf,
       _imageReceiptBytesBuilder =
           imageReceiptBytesBuilder ?? buildEscPosReceiptBytesFromImage,
       _readyChecker = readyChecker,
       _connectionStatus = connectionStatus ?? _defaultConnectionStatus,
       _disconnect = disconnect ?? _defaultDisconnect,
       _connect = connect ?? _defaultConnect,
       _writeBytes = writeBytes ?? _defaultWriteBytes,
       _warmDisconnectDuration = warmDisconnectDuration;

  static Future<bool> _defaultConnectionStatus() =>
      PrintBluetoothThermal.connectionStatus;
  static Future<void> _defaultDisconnect() async {
    await PrintBluetoothThermal.disconnect;
  }
  static Future<bool> _defaultConnect(String macAddress) {
    return PrintBluetoothThermal.connect(macPrinterAddress: macAddress);
  }
  static Future<bool> _defaultWriteBytes(List<int> bytes) {
    return PrintBluetoothThermal.writeBytes(bytes);
  }

  final SecureStorageService _storageService;
  final MethodChannel _bluetoothDiscoveryChannel;
  final ThermalReceiptBytesBuilder _receiptBytesBuilder;
  final ThermalReceiptImageBytesBuilder _imageReceiptBytesBuilder;
  final ThermalReadyChecker? _readyChecker;
  final Future<bool> Function() _connectionStatus;
  final Future<void> Function() _disconnect;
  final Future<bool> Function(String macAddress) _connect;
  final Future<bool> Function(List<int> bytes) _writeBytes;
  final Duration _warmDisconnectDuration;
  Timer? _warmDisconnectTimer;
  String? _connectedPrinterAddress;

  /// Silent permission check — reads current status without triggering any OS
  /// dialog. Returns [kBluetoothPermissionPermanentlyDenied] if permanently
  /// denied, a non-null error string if denied/unknown, or null if granted.
  Future<String?> checkBluetoothPermission() async {
    if (!Platform.isAndroid) return null;
    final PermissionStatus connect = await Permission.bluetoothConnect.status;
    final PermissionStatus scan = await Permission.bluetoothScan.status;
    if (connect.isPermanentlyDenied || scan.isPermanentlyDenied) {
      return kBluetoothPermissionPermanentlyDenied;
    }
    if (connect.isGranted && scan.isGranted) return null;
    return 'denied';
  }

  Future<String?> ensureBluetoothReady({bool forDiscovery = false}) async {
    if (!(Platform.isAndroid || Platform.isIOS || Platform.isMacOS || Platform.isWindows)) {
      return 'Bluetooth receipt printing is not supported on this device.';
    }

    if (Platform.isAndroid) {
      // Check current status first — no OS dialog, instant return.
      final PermissionStatus connectStatus =
          await Permission.bluetoothConnect.status;
      final PermissionStatus scanStatus = await Permission.bluetoothScan.status;

      if (connectStatus.isPermanentlyDenied || scanStatus.isPermanentlyDenied) {
        return kBluetoothPermissionPermanentlyDenied;
      }

      if (!connectStatus.isGranted || !scanStatus.isGranted) {
        // Not yet granted and not permanently denied — show OS dialog.
        final List<Permission> permissions = <Permission>[
          Permission.bluetoothConnect,
          Permission.bluetoothScan,
        ];
        if (forDiscovery && await _requiresLegacyLocationPermission()) {
          permissions.add(Permission.locationWhenInUse);
        }
        final Map<Permission, PermissionStatus> statuses =
            await permissions.request();
        final PermissionStatus connectAfter =
            statuses[Permission.bluetoothConnect] ??
            await Permission.bluetoothConnect.status;
        final PermissionStatus scanAfter =
            statuses[Permission.bluetoothScan] ??
            await Permission.bluetoothScan.status;
        if (connectAfter.isPermanentlyDenied || scanAfter.isPermanentlyDenied) {
          return kBluetoothPermissionPermanentlyDenied;
        }
        if (!connectAfter.isGranted || !scanAfter.isGranted) {
          return 'Bluetooth permission is required to print receipts.';
        }
        if (forDiscovery && await _requiresLegacyLocationPermission()) {
          final PermissionStatus locationStatus =
              statuses[Permission.locationWhenInUse] ??
              await Permission.locationWhenInUse.status;
          if (!locationStatus.isGranted) {
            return 'Location permission is required to scan nearby Bluetooth printers.';
          }
        }
      }
    }

    final bool bluetoothEnabled = await PrintBluetoothThermal.bluetoothEnabled
        .timeout(const Duration(seconds: 5), onTimeout: () => false);
    if (!bluetoothEnabled) {
      return 'Bluetooth is off. Please enable it and try again.';
    }

    return null;
  }

  Future<bool> _requiresLegacyLocationPermission() async {
    if (!Platform.isAndroid) {
      return false;
    }
    try {
      // Use a short timeout — the platform channel can hang on some devices
      // (MIUI/Xiaomi) when Bluetooth permission has not yet been granted.
      // If we can't determine the SDK version quickly, assume Android 12+
      // (SDK >= 31) which does not require location for BT scan.
      final String rawVersion = await PrintBluetoothThermal.platformVersion
          .timeout(const Duration(seconds: 3), onTimeout: () => 'Android 31');
      final Match? match = RegExp(r'(\d+)').firstMatch(rawVersion);
      final int sdkVersion = int.tryParse(match?.group(1) ?? '') ?? 31;
      return sdkVersion <= 30;
    } catch (_) {
      return false;
    }
  }

  Future<List<ThermalPrinterConfig>> getPairedPrinters({
    ThermalPrinterPaperSize defaultPaperSize = ThermalPrinterPaperSize.mm58,
  }) async {
    final List<BluetoothInfo> printers = await PrintBluetoothThermal.pairedBluetooths;
    return printers
        .map(
          (BluetoothInfo printer) => ThermalPrinterConfig(
            name: printer.name,
            macAddress: printer.macAdress,
            paperSize: defaultPaperSize,
          ),
        )
        .where((ThermalPrinterConfig printer) => printer.macAddress.trim().isNotEmpty)
        .toList(growable: false);
  }

  Future<List<ThermalPrinterDevice>> discoverNearbyPrinters() async {
    if (!Platform.isAndroid) {
      final List<ThermalPrinterConfig> paired = await getPairedPrinters();
      return paired
          .map(
            (ThermalPrinterConfig printer) => ThermalPrinterDevice(
              name: printer.name,
              macAddress: printer.macAddress,
              isPaired: true,
            ),
          )
          .toList(growable: false);
    }

    final List<dynamic>? rawDevices = await _bluetoothDiscoveryChannel
        .invokeMethod<List<dynamic>>('discoverDevices');
    if (rawDevices == null) {
      return const <ThermalPrinterDevice>[];
    }

    return rawDevices
        .whereType<Map<dynamic, dynamic>>()
        .map(ThermalPrinterDevice.fromJson)
        .where((ThermalPrinterDevice printer) => printer.macAddress.isNotEmpty)
        .toList(growable: false);
  }

  Future<ThermalPrinterConfig?> getSavedPrinter() {
    return _storageService.getPreferredThermalPrinter();
  }

  Future<void> savePreferredPrinter(ThermalPrinterConfig printer) {
    return _storageService.savePreferredThermalPrinter(printer);
  }

  Future<void> savePreferredPrintFormat(String? printFormat) {
    return _storageService.savePreferredThermalPrintFormat(printFormat);
  }

  Future<String?> getPreferredPrintFormat() {
    return _storageService.getPreferredThermalPrintFormat();
  }

  Future<bool> pairPrinter(String macAddress) async {
    final String normalizedAddress = macAddress.trim();
    if (normalizedAddress.isEmpty) {
      return false;
    }

    final String? readyError = await ensureBluetoothReady(forDiscovery: true);
    if (readyError != null) {
      return false;
    }

    if (!Platform.isAndroid) {
      return true;
    }

    try {
      final bool? paired = await _bluetoothDiscoveryChannel.invokeMethod<bool>(
        'pairDevice',
        <String, dynamic>{'address': normalizedAddress},
      );
      return paired ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<String?> printServerPdfReceipt({
    required Uint8List pdfBytes,
    required ThermalPrinterConfig printer,
  }) async {
    return printPdfReceipt(pdfBytes: pdfBytes, printer: printer);
  }

  Future<String?> warmConnection({
    required ThermalPrinterConfig printer,
  }) async {
    final String? readyError =
        await (_readyChecker?.call(forDiscovery: false) ??
            ensureBluetoothReady());
    if (readyError != null) {
      return readyError;
    }

    try {
      _cancelWarmDisconnect();
      bool isConnected = await _connectionStatus();
      if (isConnected && _connectedPrinterAddress == printer.macAddress) {
        _scheduleWarmDisconnect();
        return null;
      }
      if (isConnected) {
        await _disconnect();
        _connectedPrinterAddress = null;
        isConnected = false;
      }
      if (!isConnected) {
        final bool connected = await _connect(printer.macAddress);
        if (!connected) {
          return 'Unable to connect to ${printer.displayName}.';
        }
        _connectedPrinterAddress = printer.macAddress;
      }
      _scheduleWarmDisconnect();
      return null;
    } catch (_) {
      await _disconnect();
      _connectedPrinterAddress = null;
      return 'Unable to connect to ${printer.displayName}.';
    }
  }

  Future<String?> printEscPosBytes({
    required List<int> bytes,
    required ThermalPrinterConfig printer,
  }) async {
    final String? readyError =
        await (_readyChecker?.call(forDiscovery: false) ??
            ensureBluetoothReady());
    if (readyError != null) {
      return readyError;
    }
    if (bytes.isEmpty) {
      return 'Unable to prepare the receipt.';
    }
    return _sendEscPosBytes(bytes: bytes, printer: printer);
  }

  Future<String?> printPdfReceipt({
    required Uint8List pdfBytes,
    required ThermalPrinterConfig printer,
  }) async {
    final String? readyError =
        await (_readyChecker?.call(forDiscovery: false) ??
            ensureBluetoothReady());
    if (readyError != null) {
      return readyError;
    }

    final List<int> bytes = await _receiptBytesBuilder(
      pdfBytes: pdfBytes,
      paperSize: printer.paperSize,
      preferCompatibilityMode: true,
    );
    if (bytes.isEmpty) {
      return 'Unable to prepare the receipt.';
    }

    return _sendEscPosBytes(bytes: bytes, printer: printer);
  }

  Future<String?> printImageReceipt({
    required Uint8List imageBytes,
    required ThermalPrinterConfig printer,
  }) async {
    final String? readyError =
        await (_readyChecker?.call(forDiscovery: false) ??
            ensureBluetoothReady());
    if (readyError != null) {
      return readyError;
    }

    final List<int> bytes = await _imageReceiptBytesBuilder(
      imageBytes: imageBytes,
      paperSize: printer.paperSize,
      preferCompatibilityMode: true,
    );
    if (bytes.isEmpty) {
      return 'Unable to prepare the receipt.';
    }

    return _sendEscPosBytes(bytes: bytes, printer: printer);
  }

  Future<String?> _sendEscPosBytes({
    required List<int> bytes,
    required ThermalPrinterConfig printer,
  }) async {
    try {
      _cancelWarmDisconnect();
      bool isConnected = await _connectionStatus();
      if (isConnected && _connectedPrinterAddress != printer.macAddress) {
        await _disconnect();
        _connectedPrinterAddress = null;
        isConnected = false;
      }

      if (!isConnected || _connectedPrinterAddress != printer.macAddress) {
        final bool connected = await _connect(printer.macAddress);
        if (!connected) {
          return 'Unable to connect to ${printer.displayName}.';
        }
        _connectedPrinterAddress = printer.macAddress;
      }

      final bool printed = await _writeBytes(bytes);
      if (!printed) {
        await _disconnect();
        _connectedPrinterAddress = null;
        return 'Receipt was not sent to the printer.';
      }

      await savePreferredPrinter(printer);
      _scheduleWarmDisconnect();
      return null;
    } catch (_) {
      await _disconnect();
      _connectedPrinterAddress = null;
      return 'Unable to print the receipt.';
    }
  }

  void _cancelWarmDisconnect() {
    _warmDisconnectTimer?.cancel();
    _warmDisconnectTimer = null;
  }

  void _scheduleWarmDisconnect() {
    _cancelWarmDisconnect();
    _warmDisconnectTimer = Timer(_warmDisconnectDuration, () async {
      try {
        await _disconnect();
      } catch (_) {
        // Ignore disconnect cleanup failures.
      } finally {
        _connectedPrinterAddress = null;
      }
    });
  }
}
