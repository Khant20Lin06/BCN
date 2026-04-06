import 'thermal_printer_config.dart';

class ThermalPrinterDevice {
  const ThermalPrinterDevice({
    required this.name,
    required this.macAddress,
    required this.isPaired,
  });

  final String name;
  final String macAddress;
  final bool isPaired;

  String get displayName => name.trim().isEmpty ? macAddress : name.trim();

  ThermalPrinterDevice copyWith({
    String? name,
    String? macAddress,
    bool? isPaired,
  }) {
    return ThermalPrinterDevice(
      name: name ?? this.name,
      macAddress: macAddress ?? this.macAddress,
      isPaired: isPaired ?? this.isPaired,
    );
  }

  ThermalPrinterConfig toConfig({
    ThermalPrinterPaperSize paperSize = ThermalPrinterPaperSize.mm58,
  }) {
    return ThermalPrinterConfig(
      name: name,
      macAddress: macAddress,
      paperSize: paperSize,
    );
  }

  factory ThermalPrinterDevice.fromJson(Map<dynamic, dynamic> json) {
    return ThermalPrinterDevice(
      name: (json['name'] as String? ?? '').trim(),
      macAddress: (json['address'] as String? ?? json['macAddress'] as String? ?? '').trim(),
      isPaired: json['isPaired'] as bool? ?? false,
    );
  }
}
