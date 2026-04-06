class BatchEntity {
  const BatchEntity({
    required this.id,
    required this.batchId,
    required this.item,
    this.manufacturingDate,
    this.expiryDate,
    this.creation,
    this.modified,
  });

  final String id;
  final String batchId;
  final String item;
  final DateTime? manufacturingDate;
  final DateTime? expiryDate;
  final DateTime? creation;
  final DateTime? modified;

  String get displayBatchId {
    final String normalizedBatchId = batchId.trim();
    if (normalizedBatchId.isNotEmpty) {
      return normalizedBatchId;
    }
    return id;
  }
}
