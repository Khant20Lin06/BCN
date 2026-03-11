class ModeOfPaymentEntity {
  const ModeOfPaymentEntity({
    required this.id,
    required this.modeOfPayment,
    required this.type,
    required this.enabled,
    this.creation,
    this.modified,
  });

  final String id;
  final String modeOfPayment;
  final String type;
  final bool enabled;
  final DateTime? creation;
  final DateTime? modified;

  String get displayName {
    final String normalized = modeOfPayment.trim();
    if (normalized.isNotEmpty) {
      return normalized;
    }
    final String fallback = id.trim();
    if (fallback.isNotEmpty) {
      return fallback;
    }
    return 'Mode of Payment';
  }

  String get statusLabel => enabled ? 'Enabled' : 'Disabled';
}
