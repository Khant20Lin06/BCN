enum PrinterInterface {
  bluetooth,
  usb;

  String get label {
    switch (this) {
      case PrinterInterface.bluetooth:
        return 'Bluetooth';
      case PrinterInterface.usb:
        return 'USB';
    }
  }

  static PrinterInterface fromJson(dynamic value) {
    final String normalized = (value is String ? value : '').trim().toLowerCase();
    if (normalized == PrinterInterface.usb.name) {
      return PrinterInterface.usb;
    }
    return PrinterInterface.bluetooth;
  }
}
