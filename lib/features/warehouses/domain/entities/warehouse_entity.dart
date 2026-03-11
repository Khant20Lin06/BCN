class WarehouseEntity {
  const WarehouseEntity({
    required this.id,
    required this.warehouseName,
    required this.company,
    required this.parentWarehouse,
    required this.isGroup,
    required this.disabled,
    this.creation,
    this.modified,
  });

  final String id;
  final String warehouseName;
  final String company;
  final String parentWarehouse;
  final bool isGroup;
  final bool disabled;
  final DateTime? creation;
  final DateTime? modified;

  String get displayName {
    final String normalizedName = warehouseName.trim();
    if (normalizedName.isNotEmpty) {
      return normalizedName;
    }
    return id;
  }

  String get typeLabel => isGroup ? 'Group' : 'Leaf';

  String get statusLabel => disabled ? 'Disabled' : 'Enabled';
}
