class SalesInvoiceEntity {
  const SalesInvoiceEntity({
    required this.id,
    required this.docstatus,
    required this.customer,
    this.postingDate,
    required this.currency,
    required this.priceList,
    required this.sourceWarehouse,
    required this.isPos,
    required this.paymentMode,
    required this.paymentAmount,
    required this.grandTotal,
    required this.status,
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
  final bool isPos;
  final String paymentMode;
  final double? paymentAmount;
  final double grandTotal;
  final String status;
  final List<SalesInvoiceLineEntity> items;
  final DateTime? creation;
  final DateTime? modified;

  bool get isDraft => docstatus == 0;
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
