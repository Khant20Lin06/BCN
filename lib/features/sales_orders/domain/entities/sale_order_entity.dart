class SaleOrderEntity {
  const SaleOrderEntity({
    required this.id,
    required this.docstatus,
    required this.customer,
    this.customerName = '',
    this.company = '',
    this.transactionDate,
    this.deliveryDate,
    required this.currency,
    required this.priceList,
    required this.sourceWarehouse,
    required this.grandTotal,
    required this.status,
    this.creation,
    this.modified,
  });

  final String id;
  final int docstatus;
  final String customer;
  final String customerName;
  final String company;
  final DateTime? transactionDate;
  final DateTime? deliveryDate;
  final String currency;
  final String priceList;
  final String sourceWarehouse;
  final double grandTotal;
  final String status;
  final DateTime? creation;
  final DateTime? modified;

  bool get isDraft => docstatus == 0;
  bool get isSubmitted => docstatus == 1;
  bool get isCancelled => docstatus == 2;
  bool get canDeleteDirectly => isDraft || isCancelled;

  String get resolvedCustomerLabel {
    final String normalizedName = customerName.trim();
    if (normalizedName.isNotEmpty) {
      return normalizedName;
    }
    final String normalizedCustomer = customer.trim();
    return normalizedCustomer.isEmpty ? '-' : normalizedCustomer;
  }
}
