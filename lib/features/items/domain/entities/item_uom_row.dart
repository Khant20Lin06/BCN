class ItemUomRow {
  const ItemUomRow({
    required this.uom,
    required this.conversionFactor,
  });

  final String uom;
  final double conversionFactor;

  ItemUomRow copyWith({
    String? uom,
    double? conversionFactor,
  }) {
    return ItemUomRow(
      uom: uom ?? this.uom,
      conversionFactor: conversionFactor ?? this.conversionFactor,
    );
  }
}
