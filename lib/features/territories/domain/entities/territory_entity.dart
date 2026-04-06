class TerritoryEntity {
  const TerritoryEntity({
    required this.id,
    required this.territoryName,
    required this.parentTerritory,
    required this.isGroup,
    this.creation,
    this.modified,
  });

  final String id;
  final String territoryName;
  final String parentTerritory;
  final bool isGroup;
  final DateTime? creation;
  final DateTime? modified;

  String get displayName {
    final String normalizedName = territoryName.trim();
    if (normalizedName.isNotEmpty) {
      return normalizedName;
    }
    return id;
  }

  String get typeLabel => isGroup ? 'Group' : 'Leaf';
}
