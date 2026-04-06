class ItemUomRowDto {
  const ItemUomRowDto({
    required this.uom,
    required this.conversionFactor,
  });

  final String uom;
  final double conversionFactor;

  factory ItemUomRowDto.fromJson(Map<String, dynamic> json) {
    final dynamic rawFactor = json['conversion_factor'];
    final double factor = rawFactor is num
        ? rawFactor.toDouble()
        : double.tryParse((rawFactor ?? '').toString().trim()) ?? 0;

    return ItemUomRowDto(
      uom: (json['uom'] as String? ?? '').trim(),
      conversionFactor: factor,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'uom': uom,
      'conversion_factor': conversionFactor,
    };
  }

  static List<ItemUomRowDto> listFromJson(dynamic raw) {
    if (raw is! List) {
      return const <ItemUomRowDto>[];
    }

    return raw
        .map((dynamic row) {
          if (row is Map<String, dynamic>) {
            return ItemUomRowDto.fromJson(row);
          }
          if (row is Map) {
            return ItemUomRowDto.fromJson(
              row.map(
                (dynamic key, dynamic value) =>
                    MapEntry<String, dynamic>(key.toString(), value),
              ),
            );
          }
          return null;
        })
        .whereType<ItemUomRowDto>()
        .toList(growable: false);
  }

  static List<Map<String, dynamic>> listToJson(List<ItemUomRowDto>? rows) {
    if (rows == null) {
      return const <Map<String, dynamic>>[];
    }
    return rows.map((ItemUomRowDto row) => row.toJson()).toList(
          growable: false,
        );
  }
}
