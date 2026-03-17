class SalesInvoiceEntity {
  const SalesInvoiceEntity({
    required this.id,
    required this.docstatus,
    required this.customer,
    this.postingDate,
    required this.currency,
    required this.priceList,
    required this.sourceWarehouse,
    required this.updateStock,
    required this.isPos,
    required this.paymentMode,
    required this.paymentAmount,
    required this.grandTotal,
    required this.status,
    this.amendedFrom = '',
    this.items = const <SalesInvoiceLineEntity>[],
    this.creation,
    this.modified,
  });

  final String id;
  final int docstatus;
  final String customer;
  final DateTime? postingDate;
  final String currency;
  final String priceList;
  final String sourceWarehouse;
  final bool updateStock;
  final bool isPos;
  final String paymentMode;
  final double? paymentAmount;
  final double grandTotal;
  final String status;
  final String amendedFrom;
  final List<SalesInvoiceLineEntity> items;
  final DateTime? creation;
  final DateTime? modified;

  bool get isDraft => docstatus == 0;
  bool get isSubmitted => docstatus == 1;
  bool get isCancelled => docstatus == 2;
  bool get canDeleteDirectly => isDraft || isCancelled;
}

class SalesInvoiceLineEntity {
  const SalesInvoiceLineEntity({
    required this.itemCode,
    required this.qty,
    this.rate,
  });

  final String itemCode;
  final double qty;
  final double? rate;
}
