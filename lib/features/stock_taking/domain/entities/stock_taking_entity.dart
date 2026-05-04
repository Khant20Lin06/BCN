class StockTakingEntity {
  const StockTakingEntity({
    required this.id,
    required this.warehouse,
    required this.itemCode,
    required this.stockBalance,
    required this.groundQty,
    required this.docstatus,
    required this.status,
    this.transactionDate,
    this.transactionTime,
    this.creation,
    this.modified,
  });

  final String id;
  final String warehouse;
  final String itemCode;
  final double? stockBalance;
  final double? groundQty;
  final int docstatus;
  final String status;
  final DateTime? transactionDate;
  final String? transactionTime;
  final DateTime? creation;
  final DateTime? modified;

  bool get isDraft => docstatus == 0;
  bool get isSubmitted => docstatus == 1;
  bool get isCancelled => docstatus == 2;
}
