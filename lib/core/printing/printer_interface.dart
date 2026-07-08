enum PrinterInterface {
  bluetooth,
  usb,
  wifi;

  String get label {
    switch (this) {
      case PrinterInterface.bluetooth:
        return 'Bluetooth';
      case PrinterInterface.usb:
        return 'USB';
      case PrinterInterface.wifi:
        return 'Wi-Fi';
    }
  }

  static PrinterInterface fromJson(dynamic value) {
    final String normalized = (value is String ? value : '').trim().toLowerCase();
    if (normalized == PrinterInterface.usb.name) {
      return PrinterInterface.usb;
    }
    if (normalized == PrinterInterface.wifi.name) {
      return PrinterInterface.wifi;
    }
    return PrinterInterface.bluetooth;
  }
}
