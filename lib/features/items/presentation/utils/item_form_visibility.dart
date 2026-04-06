bool shouldShowOpeningStockField({
  required bool maintainStock,
  required bool hasBatchNo,
  required bool hasSerialNo,
  required bool hasExpiryDate,
}) {
  if (!maintainStock) {
    return false;
  }
  return !hasBatchNo && !hasSerialNo && !hasExpiryDate;
}
