import 'thermal_printer_config.dart';

class UsbPrinterConfig {
  const UsbPrinterConfig({
    required this.name,
    required this.vendorId,
    required this.productId,
    this.address = '',
    this.paperSize = ThermalPrinterPaperSize.mm58,
  });

  final String name;
  final String vendorId;
  final String productId;
  final String address;
  final ThermalPrinterPaperSize paperSize;

  String get vendorProductKey {
    final String vid = vendorId.trim();
    final String pid = productId.trim();
    return '${vid.isEmpty ? '-' : vid}:${pid.isEmpty ? '-' : pid}';
  }

  String get displayName {
    final String normalizedName = name.trim();
    if (normalizedName.isNotEmpty) {
      return normalizedName;
    }
    if (vendorProductKey != '-:-') {
      return 'USB Printer $vendorProductKey';
    }
    return 'USB Printer';
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'name': name,
    'vendorId': vendorId,
    'productId': productId,
    'address': address,
    'paperSize': paperSize.name,
  };

  factory UsbPrinterConfig.fromJson(Map<String, dynamic> json) {
    return UsbPrinterConfig(
      name: (json['name'] as String? ?? '').trim(),
      vendorId: (json['vendorId'] as String? ?? '').trim(),
      productId: (json['productId'] as String? ?? '').trim(),
      address: (json['address'] as String? ?? '').trim(),
      paperSize: ThermalPrinterPaperSize.fromJson(json['paperSize']),
    );
  }
}
