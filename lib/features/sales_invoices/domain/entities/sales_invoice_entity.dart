class SalesInvoiceEntity {
  const SalesInvoiceEntity({
    required this.id,
    required this.docstatus,
    required this.customer,
    this.customerName = '',
    this.company = '',
    this.postingDate,
    this.dueDate,
    required this.currency,
    required this.priceList,
    required this.sourceWarehouse,
    required this.updateStock,
    required this.isPos,
    required this.paymentMode,
    this.cashBankAccount = '',
    required this.paymentAmount,
    this.outstandingAmount,
    required this.grandTotal,
    required this.status,
    required this.isReturn,
    this.returnAgainst = '',
    this.amendedFrom = '',
    this.items = const <SalesInvoiceLineEntity>[],
    this.creation,
    this.modified,
  });

  final String id;
  final int docstatus;
  final String customer;
  final String customerName;
  final String company;
  final DateTime? postingDate;
  final DateTime? dueDate;
  final String currency;
  final String priceList;
  final String sourceWarehouse;
  final bool updateStock;
  final bool isPos;
  final String paymentMode;
  final String cashBankAccount;
  final double? paymentAmount;
  final double? outstandingAmount;
  final double grandTotal;
  final String status;
  final bool isReturn;
  final String returnAgainst;
  final String amendedFrom;
  final List<SalesInvoiceLineEntity> items;
  final DateTime? creation;
  final DateTime? modified;

  bool get isDraft => docstatus == 0;
  bool get isSubmitted => docstatus == 1;
  bool get isCancelled => docstatus == 2;
  double get resolvedOutstandingAmount {
    final double? explicitOutstanding = outstandingAmount;
    if (explicitOutstanding != null) {
      return explicitOutstanding < 0 ? 0 : explicitOutstanding;
    }
    final double inferredOutstanding = grandTotal - (paymentAmount ?? 0);
    return inferredOutstanding > 0 ? inferredOutstanding : 0;
  }
  bool get canDeleteDirectly => isDraft || isCancelled;
  bool get hasCreditNoteIssued =>
      status.trim().toLowerCase().contains('credit note issued');
  bool get canCreateReturn => isSubmitted && !isReturn && !hasCreditNoteIssued;
  bool get canPayNow =>
      isSubmitted && !isReturn && resolvedOutstandingAmount > 0;
}

class SalesInvoiceLineEntity {
  const SalesInvoiceLineEntity({
    required this.itemCode,
    this.itemName = '',
    required this.qty,
    this.rate,
    this.warehouse = '',
    this.uom = '',
    this.conversionFactor = 1,
    this.batchNo = '',
    this.serialNo = '',
    this.expiryDate,
  });

  final String itemCode;
  final String itemName;
  final double qty;
  final double? rate;
  final String warehouse;
  final String uom;
  final double conversionFactor;
  final String batchNo;
  final String serialNo;
  final DateTime? expiryDate;
}
