import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import '../storage/secure_storage_service.dart';
import 'receipt_raster_bytes_builder.dart';
import 'thermal_printer_config.dart';
import 'thermal_printer_device.dart';

final thermalReceiptServiceProvider = Provider<ThermalReceiptService>((Ref ref) {
  return ThermalReceiptService(ref.read(secureStorageServiceProvider));
});

class ThermalReceiptService {
  const ThermalReceiptService(this._storageService);

  static const MethodChannel _bluetoothDiscoveryChannel = MethodChannel(
    'com.erpcore.frappe_mobile_item_app/bluetooth_discovery',
  );

  final SecureStorageService _storageService;

  Future<String?> ensureBluetoothReady({bool forDiscovery = false}) async {
    if (!(Platform.isAndroid || Platform.isIOS || Platform.isMacOS || Platform.isWindows)) {
      return 'Bluetooth receipt printing is not supported on this device.';
    }

    if (Platform.isAndroid) {
      final List<Permission> permissions = <Permission>[
        Permission.bluetoothConnect,
        Permission.bluetoothScan,
      ];
      if (forDiscovery && await _requiresLegacyLocationPermission()) {
        permissions.add(Permission.locationWhenInUse);
      }
      final Map<Permission, PermissionStatus> statuses =
          await permissions.request();
      final PermissionStatus connectStatus =
          statuses[Permission.bluetoothConnect] ??
          await Permission.bluetoothConnect.status;
      final PermissionStatus scanStatus =
          statuses[Permission.bluetoothScan] ??
          await Permission.bluetoothScan.status;
      if (!connectStatus.isGranted || !scanStatus.isGranted) {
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

    final bool bluetoothPermissionGranted =
        await PrintBluetoothThermal.isPermissionBluetoothGranted;
    if (!bluetoothPermissionGranted) {
      return 'Bluetooth permission is required to print receipts.';
    }

    final bool bluetoothEnabled = await PrintBluetoothThermal.bluetoothEnabled;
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
      final String rawVersion = await PrintBluetoothThermal.platformVersion;
      final Match? match = RegExp(r'(\\d+)').firstMatch(rawVersion);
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

  Future<String?> printPdfReceipt({
    required Uint8List pdfBytes,
    required ThermalPrinterConfig printer,
  }) async {
    final String? readyError = await ensureBluetoothReady();
    if (readyError != null) {
      return readyError;
    }

    final List<int> bytes = await buildEscPosReceiptBytesFromPdf(
      pdfBytes: pdfBytes,
      paperSize: printer.paperSize,
    );
    if (bytes.isEmpty) {
      return 'Unable to prepare the receipt.';
    }

    try {
      final bool isConnected = await PrintBluetoothThermal.connectionStatus;
      if (isConnected) {
        await PrintBluetoothThermal.disconnect;
      }

      final bool connected = await PrintBluetoothThermal.connect(
        macPrinterAddress: printer.macAddress,
      );
      if (!connected) {
        return 'Unable to connect to ${printer.displayName}.';
      }

      final bool printed = await PrintBluetoothThermal.writeBytes(bytes);
      await PrintBluetoothThermal.disconnect;
      if (!printed) {
        return 'Receipt was not sent to the printer.';
      }

      await savePreferredPrinter(printer);
      return null;
    } catch (_) {
      await PrintBluetoothThermal.disconnect;
      return 'Unable to print the receipt.';
    }
  }
}
