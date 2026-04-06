import 'thermal_printer_config.dart';
import 'usb_printer_config.dart';

class UsbPrinterDevice {
  const UsbPrinterDevice({
    required this.name,
    required this.vendorId,
    required this.productId,
    this.address = '',
  });

  final String name;
  final String vendorId;
  final String productId;
  final String address;

  String get displayName {
    final String normalizedName = name.trim();
    if (normalizedName.isNotEmpty) {
      return normalizedName;
    }
    return 'USB Printer ${vendorId.trim().isEmpty ? '-' : vendorId.trim()}:${productId.trim().isEmpty ? '-' : productId.trim()}';
  }

  UsbPrinterConfig toConfig({
    ThermalPrinterPaperSize paperSize = ThermalPrinterPaperSize.mm58,
  }) {
    return UsbPrinterConfig(
      name: name,
      vendorId: vendorId,
      productId: productId,
      address: address,
      paperSize: paperSize,
    );
  }
}
