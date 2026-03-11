class SupplierEntity {
  const SupplierEntity({
    required this.id,
    required this.supplierName,
    required this.supplierGroup,
    required this.disabled,
    this.creation,
    this.modified,
  });

  final String id;
  final String supplierName;
  final String supplierGroup;
  final bool disabled;
  final DateTime? creation;
  final DateTime? modified;

  String get displayName {
    final String normalizedName = supplierName.trim();
    if (normalizedName.isNotEmpty) {
      return normalizedName;
    }
    return id;
  }

  String get statusLabel => disabled ? 'Disabled' : 'Enabled';
}
