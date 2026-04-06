import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_thermal_printer/flutter_thermal_printer.dart';
import 'package:flutter_thermal_printer/utils/printer.dart';
import 'package:mocktail/mocktail.dart';

import 'package:frappe_mobile_item_app/core/printing/usb_printer_config.dart';
import 'package:frappe_mobile_item_app/core/printing/usb_receipt_service.dart';
import 'package:frappe_mobile_item_app/core/storage/secure_storage_service.dart';

class _MockSecureStorageService extends Mock implements SecureStorageService {}

class _MockFlutterThermalPrinter extends Mock implements FlutterThermalPrinter {}

class _FakePrinter extends Fake implements Printer {}

class _FakeUsbPrinterConfig extends Fake implements UsbPrinterConfig {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockSecureStorageService storageService;
  late _MockFlutterThermalPrinter printerManager;

  const UsbPrinterConfig printer = UsbPrinterConfig(
    name: 'USB POS',
    vendorId: '1234',
    productId: '5678',
    address: 'USB001',
  );

  setUpAll(() {
    registerFallbackValue(_FakePrinter());
    registerFallbackValue(_FakeUsbPrinterConfig());
    registerFallbackValue(<int>[]);
  });

  setUp(() {
    storageService = _MockSecureStorageService();
    printerManager = _MockFlutterThermalPrinter();
  });

  UsbReceiptService buildService({
    required bool Function() isAndroid,
    required bool Function() isSupportedPlatform,
    required Future<bool> Function(Printer device) isConnected,
    required Future<bool> Function(Printer device) connect,
  }) {
    when(
      () => printerManager.connect(
        any(),
        connectionStabilizationDelay: any(named: 'connectionStabilizationDelay'),
      ),
    ).thenAnswer((Invocation invocation) {
      final Printer device = invocation.positionalArguments.first as Printer;
      return connect(device);
    });
    when(
      () => printerManager.printData(
        any(),
        any(),
        longData: any(named: 'longData'),
        chunkSize: any(named: 'chunkSize'),
      ),
    ).thenAnswer((_) async {});
    when(() => storageService.savePreferredUsbPrinter(printer)).thenAnswer((_) async {});

    return UsbReceiptService(
      storageService,
      printerManager: printerManager,
      receiptBytesBuilder: ({
        required Uint8List pdfBytes,
        required paperSize,
      }) async => <int>[1, 2, 3],
      isPrinterConnected: isConnected,
      isAndroid: isAndroid,
      isSupportedPlatform: isSupportedPlatform,
      delay: (_) async {},
    );
  }

  group('UsbReceiptService', () {
    test('prints on Android even when connect returns false but permission becomes available', () async {
      int connectionChecks = 0;
      final UsbReceiptService service = buildService(
        isAndroid: () => true,
        isSupportedPlatform: () => true,
        isConnected: (_) async {
          connectionChecks += 1;
          return connectionChecks >= 2;
        },
        connect: (_) async => false,
      );

      final String? error = await service.printPdfReceipt(
        pdfBytes: Uint8List.fromList(<int>[1, 2, 3]),
        printer: printer,
      );

      expect(error, isNull);
      verify(
        () => printerManager.connect(
          any(),
          connectionStabilizationDelay: any(named: 'connectionStabilizationDelay'),
        ),
      ).called(1);
      verify(
        () => printerManager.printData(
          any(),
          any(),
          longData: true,
          chunkSize: any(named: 'chunkSize'),
        ),
      ).called(1);
      verify(() => storageService.savePreferredUsbPrinter(printer)).called(1);
    });

    test('asks Android users to allow USB access and retry when permission is still missing', () async {
      final UsbReceiptService service = buildService(
        isAndroid: () => true,
        isSupportedPlatform: () => true,
        isConnected: (_) async => false,
        connect: (_) async => false,
      );

      final String? error = await service.printPdfReceipt(
        pdfBytes: Uint8List.fromList(<int>[1, 2, 3]),
        printer: printer,
      );

      expect(error, 'Allow USB access for USB POS, then tap Print again.');
      verify(
        () => printerManager.connect(
          any(),
          connectionStabilizationDelay: any(named: 'connectionStabilizationDelay'),
        ),
      ).called(1);
      verifyNever(
        () => printerManager.printData(
          any(),
          any(),
          longData: any(named: 'longData'),
          chunkSize: any(named: 'chunkSize'),
        ),
      );
      verifyNever(() => storageService.savePreferredUsbPrinter(any()));
    });

    test('returns connect error on non-Android platforms when the printer never becomes ready', () async {
      final UsbReceiptService service = buildService(
        isAndroid: () => false,
        isSupportedPlatform: () => true,
        isConnected: (_) async => false,
        connect: (_) async => false,
      );

      final String? error = await service.printPdfReceipt(
        pdfBytes: Uint8List.fromList(<int>[1, 2, 3]),
        printer: printer,
      );

      expect(error, 'Unable to connect to USB POS.');
      verify(
        () => printerManager.connect(
          any(),
          connectionStabilizationDelay: any(named: 'connectionStabilizationDelay'),
        ),
      ).called(1);
      verifyNever(
        () => printerManager.printData(
          any(),
          any(),
          longData: any(named: 'longData'),
          chunkSize: any(named: 'chunkSize'),
        ),
      );
    });
  });
}
