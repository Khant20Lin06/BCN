class ExpenseEntryEntity {
  const ExpenseEntryEntity({
    required this.id,
    required this.status,
    required this.entryDate,
    required this.docstatus,
  });

  final String id;
  final String status;
  final String entryDate;
  final int docstatus;

  bool get isDraft => docstatus == 0;
  bool get isSubmitted => docstatus == 1;
  bool get isCancelled => docstatus == 2;
  bool get canDeleteDirectly => isDraft || isCancelled;

  String get statusLabel {
    final String normalized = status.trim();
    if (normalized.isNotEmpty) {
      return normalized;
    }
    if (isCancelled) {
      return 'Cancelled';
    }
    if (isSubmitted) {
      return 'Submitted';
    }
    return 'Draft';
  }
}
