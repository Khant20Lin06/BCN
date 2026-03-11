class PurchaseInvoiceEntity {
  const PurchaseInvoiceEntity({
    required this.id,
    required this.supplier,
    required this.company,
    required this.currency,
    required this.warehouse,
    required this.status,
    required this.docStatus,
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
  final String status;
  final int docStatus;
  final DateTime? postingDate;
  final DateTime? dueDate;
  final double grandTotal;
  final List<PurchaseInvoiceLineEntity> items;
  final DateTime? creation;
  final DateTime? modified;

  bool get isDraft => docStatus == 0;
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
