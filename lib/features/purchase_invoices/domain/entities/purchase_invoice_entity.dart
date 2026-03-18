class PurchaseInvoiceEntity {
  const PurchaseInvoiceEntity({
    required this.id,
    required this.supplier,
    required this.company,
    required this.currency,
    required this.warehouse,
    required this.updateStock,
    required this.status,
    required this.docStatus,
    this.amendedFrom = '',
    this.postingDate,
    this.dueDate,
    required this.grandTotal,
    this.items = const <PurchaseInvoiceLineEntity>[],
    this.creation,
    this.modified,
  });

  final String id;
  final String supplier;
  final String company;
  final String currency;
  final String warehouse;
  final bool updateStock;
  final String status;
  final int docStatus;
  final String amendedFrom;
  final DateTime? postingDate;
  final DateTime? dueDate;
  final double grandTotal;
  final List<PurchaseInvoiceLineEntity> items;
  final DateTime? creation;
  final DateTime? modified;

  bool get isDraft => docStatus == 0;
  bool get isSubmitted => docStatus == 1;
  bool get isCancelled => docStatus == 2;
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

class PurchaseInvoiceLineEntity {
  const PurchaseInvoiceLineEntity({
    required this.itemCode,
    required this.qty,
    this.rate,
    this.warehouse,
  });

  final String itemCode;
  final double qty;
  final double? rate;
  final String? warehouse;
}
