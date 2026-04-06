class ItemBatchOption {
  const ItemBatchOption({
    required this.batchNo,
    this.expiryDate,
  });

  final String batchNo;
  final DateTime? expiryDate;
}
