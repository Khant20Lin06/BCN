import 'thermal_printer_config.dart';
import 'wifi_printer_config.dart';

class WifiPrinterDevice {
  const WifiPrinterDevice({
    required this.name,
    required this.ipAddress,
    this.port = 9100,
  });

  final String name;
  final String ipAddress;
  final int port;

  String get displayName {
    final String n = name.trim();
    return n.isNotEmpty ? n : '$ipAddress:$port';
  }

  WifiPrinterConfig toConfig({
    ThermalPrinterPaperSize paperSize = ThermalPrinterPaperSize.mm80,
  }) {
    return WifiPrinterConfig(
      name: name,
      ipAddress: ipAddress,
      port: port,
      paperSize: paperSize,
    );
  }
}
