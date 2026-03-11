class PosProfileEntity {
  const PosProfileEntity({
    required this.id,
    required this.company,
    required this.warehouse,
    required this.priceList,
    required this.currency,
    required this.customer,
    required this.modeOfPayment,
    required this.writeOffAccount,
    required this.writeOffCostCenter,
    required this.writeOffLimit,
    required this.disabled,
    this.creation,
    this.modified,
  });

  final String id;
  final String company;
  final String warehouse;
  final String priceList;
  final String currency;
  final String customer;
  final String modeOfPayment;
  final String writeOffAccount;
  final String writeOffCostCenter;
  final double writeOffLimit;
  final bool disabled;
  final DateTime? creation;
  final DateTime? modified;

  String get displayName {
    final String normalizedId = id.trim();
    if (normalizedId.isNotEmpty) {
      return normalizedId;
    }
    return 'POS Profile';
  }

  String get statusLabel => disabled ? 'Disabled' : 'Enabled';
}
