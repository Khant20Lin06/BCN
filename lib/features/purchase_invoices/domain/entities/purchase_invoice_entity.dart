class PurchaseInvoiceEntity {
  const PurchaseInvoiceEntity({
    required this.id,
    required this.supplier,
    required this.company,
    required this.currency,
    required this.warehouse,
    required this.updateStock,
    required this.isPaid,
    required this.paymentMode,
    required this.cashBankAccount,
    required this.paymentAmount,
    this.outstandingAmount,
    required this.status,
    required this.docStatus,
    required this.isReturn,
    this.returnAgainst = '',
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
  final bool isPaid;
  final String paymentMode;
  final String cashBankAccount;
  final double? paymentAmount;
  final double? outstandingAmount;
  final String status;
  final int docStatus;
  final bool isReturn;
  final String returnAgainst;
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
  bool get hasDebitNoteIssued =>
      status.trim().toLowerCase().contains('debit note issued');
  bool get canCreateReturn => isSubmitted && !isReturn && !hasDebitNoteIssued;
  double get resolvedOutstandingAmount {
    final double? explicitOutstanding = outstandingAmount;
    if (explicitOutstanding != null) {
      return explicitOutstanding < 0 ? 0 : explicitOutstanding;
    }
    if (isPaid) {
      return 0;
    }
    final double inferredOutstanding = grandTotal - (paymentAmount ?? 0);
    return inferredOutstanding > 0 ? inferredOutstanding : 0;
  }

  bool get canPayNow {
    if (!isSubmitted || isReturn) {
      return false;
    }
    final String normalizedStatus = statusLabel.toLowerCase();
    final bool paymentPendingStatus =
        normalizedStatus.contains('overdue') ||
        normalizedStatus.contains('unpaid') ||
        normalizedStatus.contains('outstanding') ||
        normalizedStatus.contains('partly paid') ||
        normalizedStatus.contains('partially paid');
    return resolvedOutstandingAmount > 0 && (paymentPendingStatus || !isPaid);
  }

  String get statusLabel {
    final String normalized = status.trim();
    if (normalized.isNotEmpty) {
      return normalized;
    }
    if (isCancelled) {
      return 'Cancelled';
    }
    if (isSubmitted && isPaid) {
      return 'Paid';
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
    this.uom = '',
    this.conversionFactor = 1,
    this.batchNo = '',
    this.serialNo = '',
    this.expiryDate,
  });

  final String itemCode;
  final double qty;
  final double? rate;
  final String? warehouse;
  final String uom;
  final double conversionFactor;
  final String batchNo;
  final String serialNo;
  final DateTime? expiryDate;
}
