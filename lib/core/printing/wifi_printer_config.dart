import 'thermal_printer_config.dart';

class WifiPrinterConfig {
  const WifiPrinterConfig({
    required this.name,
    required this.ipAddress,
    this.port = 9100,
    this.paperSize = ThermalPrinterPaperSize.mm80,
  });

  final String name;
  final String ipAddress;
  final int port;
  final ThermalPrinterPaperSize paperSize;

  String get displayName {
    final String n = name.trim();
    return n.isNotEmpty ? n : '$ipAddress:$port';
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'name': name,
    'ipAddress': ipAddress,
    'port': port,
    'paperSize': paperSize.name,
  };

  factory WifiPrinterConfig.fromJson(Map<String, dynamic> json) {
    return WifiPrinterConfig(
      name: (json['name'] as String? ?? '').trim(),
      ipAddress: (json['ipAddress'] as String? ?? '').trim(),
      port: (json['port'] as int?) ?? 9100,
      paperSize: ThermalPrinterPaperSize.fromJson(json['paperSize']),
    );
  }
}
