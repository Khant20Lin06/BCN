class ItemGroupEntity {
  const ItemGroupEntity({
    required this.id,
    required this.itemGroupName,
    required this.parentItemGroup,
    required this.isGroup,
    this.creation,
    this.modified,
  });

  final String id;
  final String itemGroupName;
  final String parentItemGroup;
  final bool isGroup;
  final DateTime? creation;
  final DateTime? modified;

  String get displayName {
    final String normalizedName = itemGroupName.trim();
    if (normalizedName.isNotEmpty) {
      return normalizedName;
    }
    return id;
  }

  String get typeLabel => isGroup ? 'Group' : 'Item';
}
