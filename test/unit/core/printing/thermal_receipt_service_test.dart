import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:frappe_mobile_item_app/core/printing/thermal_printer_config.dart';
import 'package:frappe_mobile_item_app/core/printing/thermal_receipt_service.dart';
import 'package:frappe_mobile_item_app/core/storage/secure_storage_service.dart';

class _MockSecureStorageService extends Mock implements SecureStorageService {}

class _FakeThermalPrinterConfig extends Fake implements ThermalPrinterConfig {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockSecureStorageService storageService;

  const ThermalPrinterConfig printer = ThermalPrinterConfig(
    name: 'BT POS',
    macAddress: '11:22:33:44',
  );

  setUpAll(() {
    registerFallbackValue(_FakeThermalPrinterConfig());
  });

  setUp(() {
    storageService = _MockSecureStorageService();
  });

  test(
    'printPdfReceipt uses compatibility raster mode for Bluetooth printers',
    () async {
      bool? capturedPreferCompatibilityMode;
      int disconnectCalls = 0;

      when(
        () => storageService.savePreferredThermalPrinter(printer),
      ).thenAnswer((_) async {});

      final ThermalReceiptService service = ThermalReceiptService(
        storageService,
        bluetoothDiscoveryChannel: const MethodChannel('test.bluetooth'),
        readyChecker: ({bool forDiscovery = false}) async => null,
        receiptBytesBuilder: ({
          required Uint8List pdfBytes,
          required ThermalPrinterPaperSize paperSize,
          bool preferCompatibilityMode = false,
        }) async {
          capturedPreferCompatibilityMode = preferCompatibilityMode;
          return <int>[1, 2, 3];
        },
        connectionStatus: () async => false,
        connect: (_) async => true,
        writeBytes: (_) async => true,
        warmDisconnectDuration: const Duration(minutes: 1),
        disconnect: () async {
          disconnectCalls += 1;
        },
      );

      final String? error = await service.printPdfReceipt(
        pdfBytes: Uint8List.fromList(<int>[1, 2, 3]),
        printer: printer,
      );

      expect(error, isNull);
      expect(capturedPreferCompatibilityMode, isTrue);
      expect(disconnectCalls, 0);
      verify(() => storageService.savePreferredThermalPrinter(printer)).called(1);
    },
  );

  test(
    'warmConnection connects once and printPdfReceipt reuses the warm printer connection',
    () async {
      int connectCalls = 0;
      int disconnectCalls = 0;
      bool isConnected = false;

      when(
        () => storageService.savePreferredThermalPrinter(printer),
      ).thenAnswer((_) async {});

      final ThermalReceiptService service = ThermalReceiptService(
        storageService,
        bluetoothDiscoveryChannel: const MethodChannel('test.bluetooth'),
        readyChecker: ({bool forDiscovery = false}) async => null,
        receiptBytesBuilder: ({
          required Uint8List pdfBytes,
          required ThermalPrinterPaperSize paperSize,
          bool preferCompatibilityMode = false,
        }) async => <int>[1, 2, 3],
        connectionStatus: () async => isConnected,
        connect: (_) async {
          connectCalls += 1;
          isConnected = true;
          return true;
        },
        writeBytes: (_) async => true,
        warmDisconnectDuration: const Duration(minutes: 1),
        disconnect: () async {
          disconnectCalls += 1;
          isConnected = false;
        },
      );

      final String? warmError = await service.warmConnection(printer: printer);
      final String? printError = await service.printPdfReceipt(
        pdfBytes: Uint8List.fromList(<int>[1, 2, 3]),
        printer: printer,
      );

      expect(warmError, isNull);
      expect(printError, isNull);
      expect(connectCalls, 1);
      expect(disconnectCalls, 0);
      verify(() => storageService.savePreferredThermalPrinter(printer)).called(1);
    },
  );
}
