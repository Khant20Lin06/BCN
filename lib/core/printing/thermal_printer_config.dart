enum ThermalPrinterPaperSize {
  mm58,
  mm80;

  String get label {
    switch (this) {
      case ThermalPrinterPaperSize.mm58:
        return '58 mm';
      case ThermalPrinterPaperSize.mm80:
        return '80 mm';
    }
  }

  String get profileTitle {
    switch (this) {
      case ThermalPrinterPaperSize.mm58:
        return '58 mm Compact';
      case ThermalPrinterPaperSize.mm80:
        return '80 mm Wide';
    }
  }

  String get profileBadge {
    switch (this) {
      case ThermalPrinterPaperSize.mm58:
        return 'Portable printer';
      case ThermalPrinterPaperSize.mm80:
        return 'Counter printer';
    }
  }

  String get helperText {
    switch (this) {
      case ThermalPrinterPaperSize.mm58:
        return 'Best for compact handheld printers. Text is tighter, so use this only for true 58 mm paper.';
      case ThermalPrinterPaperSize.mm80:
        return 'Best for clearer text and wider layouts. Choose this whenever the printer uses 80 mm paper.';
    }
  }

  String get layoutSummary {
    switch (this) {
      case ThermalPrinterPaperSize.mm58:
        return 'Uses a tighter receipt layout, compact spacing, and stronger scaling so content still fits narrow paper.';
      case ThermalPrinterPaperSize.mm80:
        return 'Uses a wider layout, more breathing room between columns, and a less compressed render profile.';
    }
  }

  int get printablePixelWidth {
    switch (this) {
      case ThermalPrinterPaperSize.mm58:
        return 384;
      case ThermalPrinterPaperSize.mm80:
        return 576;
    }
  }

  int get maxRasterSliceHeight {
    switch (this) {
      case ThermalPrinterPaperSize.mm58:
        return 720;
      case ThermalPrinterPaperSize.mm80:
        return 960;
    }
  }

  double get rasterVerticalScale {
    switch (this) {
      case ThermalPrinterPaperSize.mm58:
        return 1.13;
      case ThermalPrinterPaperSize.mm80:
        return 1.08;
    }
  }

  int get rasterBinaryThreshold {
    switch (this) {
      case ThermalPrinterPaperSize.mm58:
        return 192;
      case ThermalPrinterPaperSize.mm80:
        return 198;
    }
  }

  Map<String, dynamic> toJson() => <String, dynamic>{'value': name};

  static ThermalPrinterPaperSize fromJson(dynamic value) {
    final String normalized = (value is String ? value : '').trim().toLowerCase();
    if (normalized == ThermalPrinterPaperSize.mm80.name) {
      return ThermalPrinterPaperSize.mm80;
    }
    return ThermalPrinterPaperSize.mm58;
  }
}

class ThermalPrinterConfig {
  const ThermalPrinterConfig({
    required this.name,
    required this.macAddress,
    this.paperSize = ThermalPrinterPaperSize.mm58,
  });

  final String name;
  final String macAddress;
  final ThermalPrinterPaperSize paperSize;

  String get displayName => name.trim().isEmpty ? macAddress : name.trim();

  Map<String, dynamic> toJson() => <String, dynamic>{
    'name': name,
    'macAddress': macAddress,
    'paperSize': paperSize.name,
  };

  factory ThermalPrinterConfig.fromJson(Map<String, dynamic> json) {
    return ThermalPrinterConfig(
      name: (json['name'] as String? ?? '').trim(),
      macAddress: (json['macAddress'] as String? ?? '').trim(),
      paperSize: ThermalPrinterPaperSize.fromJson(json['paperSize']),
    );
  }
}
