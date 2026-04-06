part of 'sales_invoice_form_page.dart';

class _SalesInvoiceItemOptionsLoadResult {
  const _SalesInvoiceItemOptionsLoadResult(this.options, this.errorMessage);

  final List<SalesInvoiceItemOption> options;
  final String? errorMessage;
}

class _SalesInvoiceLineDraft {
  _SalesInvoiceLineDraft({
    String? itemCode,
    String? itemLabel,
    String qty = '1',
    String rate = '',
    String warehouse = '',
    String batchNo = '',
    String serialNo = '',
    String expiryDate = '',
    String? uom,
    double conversionFactor = 1,
    bool hasBatchNo = false,
    bool hasSerialNo = false,
    bool hasExpiryDate = false,
    List<ItemUomRow> uomRows = const <ItemUomRow>[],
    List<ItemBatchOption> batchOptions = const <ItemBatchOption>[],
  }) : itemCodeController = TextEditingController(text: itemCode ?? ''),
       qtyController = TextEditingController(text: qty),
       rateController = TextEditingController(text: rate),
       batchNoController = TextEditingController(text: batchNo),
       serialNoController = TextEditingController(text: serialNo),
       expiryDateController = TextEditingController(text: expiryDate),
       selectedItemCode = (itemCode ?? '').trim().isEmpty
           ? null
           : (itemCode ?? '').trim(),
       selectedItemLabel = (itemLabel ?? '').trim().isEmpty
           ? ((itemCode ?? '').trim().isEmpty ? null : (itemCode ?? '').trim())
           : (itemLabel ?? '').trim(),
       warehouse = warehouse.trim(),
       selectedUom = (uom ?? '').trim().isEmpty ? null : uom!.trim(),
       conversionFactor = conversionFactor > 0 ? conversionFactor : 1,
       hasBatchNo = hasBatchNo || batchNo.trim().isNotEmpty,
       hasSerialNo = hasSerialNo || serialNo.trim().isNotEmpty,
       hasExpiryDate = hasExpiryDate || expiryDate.trim().isNotEmpty,
       uomRows = List<ItemUomRow>.from(uomRows, growable: false),
       batchOptions = List<ItemBatchOption>.from(batchOptions, growable: false);

  final TextEditingController itemCodeController;
  final TextEditingController qtyController;
  final TextEditingController rateController;
  final TextEditingController batchNoController;
  final TextEditingController serialNoController;
  final TextEditingController expiryDateController;
  String? selectedItemCode;
  String? selectedItemLabel;
  String warehouse;
  String? selectedUom;
  double conversionFactor;
  bool hasBatchNo;
  bool hasSerialNo;
  bool hasExpiryDate;
  List<ItemUomRow> uomRows;
  List<ItemBatchOption> batchOptions;
  bool batchOptionsLoading = false;
  int batchOptionsRequestId = 0;

  void dispose() {
    itemCodeController.dispose();
    qtyController.dispose();
    rateController.dispose();
    batchNoController.dispose();
    serialNoController.dispose();
    expiryDateController.dispose();
  }
}
