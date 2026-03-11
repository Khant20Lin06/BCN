class BrandEntity {
  const BrandEntity({
    required this.id,
    required this.brandName,
    required this.description,
    this.creation,
    this.modified,
  });

  final String id;
  final String brandName;
  final String description;
  final DateTime? creation;
  final DateTime? modified;

  String get displayName {
    final String normalizedName = brandName.trim();
    if (normalizedName.isNotEmpty) {
      return normalizedName;
    }
    return id;
  }
}
