import '../../../../core/error/failure.dart';

class PopCatalogItem {
  const PopCatalogItem({
    required this.id,
    required this.label,
    required this.itemCode,
    required this.stockUom,
    this.barcode,
    this.itemGroup = '',
    this.image,
    this.currency,
    this.suggestedRate,
    this.hasBatchNo = false,
    this.createNewBatch = false,
    this.hasSerialNo = false,
    this.hasExpiryDate = false,
  });

  final String id;
  final String label;
  final String itemCode;
  final String stockUom;
  final String? barcode;
  final String itemGroup;
  final String? image;
  final String? currency;
  final double? suggestedRate;
  final bool hasBatchNo;
  final bool createNewBatch;
  final bool hasSerialNo;
  final bool hasExpiryDate;

  String get displayName {
    final String rawLabel = label.trim();
    final String code = itemCode.trim();
    String working = rawLabel;
    if (code.isNotEmpty &&
        working.toLowerCase().startsWith(code.toLowerCase())) {
      working = working.substring(code.length).trimLeft();
      working = working.replaceFirst(RegExp(r'^[-,:]\s*'), '');
    }
    final List<String> segments = working
        .split(',')
        .map((String value) => value.trim())
        .where((String value) => value.isNotEmpty)
        .toList(growable: false);
    if (segments.isNotEmpty) {
      return segments.first;
    }
    if (working.trim().isNotEmpty) {
      return working.trim();
    }
    if (code.isNotEmpty) {
      return code;
    }
    return rawLabel;
  }

  String get displayItemGroup {
    final String explicitGroup = itemGroup.trim();
    if (explicitGroup.isNotEmpty) {
      return explicitGroup;
    }
    final List<String> segments = label
        .split(',')
        .map((String value) => value.trim())
        .where((String value) => value.isNotEmpty)
        .toList(growable: false);
    if (segments.length < 2) {
      return '';
    }
    final String last = segments.last;
    if (last.toLowerCase() == displayName.toLowerCase() ||
        last.toLowerCase() == itemCode.trim().toLowerCase()) {
      return '';
    }
    return last;
  }

  PopCatalogItem copyWith({
    String? id,
    String? label,
    String? itemCode,
    String? stockUom,
    String? barcode,
    String? itemGroup,
    String? image,
    String? currency,
    double? suggestedRate,
    bool? hasBatchNo,
    bool? createNewBatch,
    bool? hasSerialNo,
    bool? hasExpiryDate,
  }) {
    return PopCatalogItem(
      id: id ?? this.id,
      label: label ?? this.label,
      itemCode: itemCode ?? this.itemCode,
      stockUom: stockUom ?? this.stockUom,
      barcode: barcode ?? this.barcode,
      itemGroup: itemGroup ?? this.itemGroup,
      image: image ?? this.image,
      currency: currency ?? this.currency,
      suggestedRate: suggestedRate ?? this.suggestedRate,
      hasBatchNo: hasBatchNo ?? this.hasBatchNo,
      createNewBatch: createNewBatch ?? this.createNewBatch,
      hasSerialNo: hasSerialNo ?? this.hasSerialNo,
      hasExpiryDate: hasExpiryDate ?? this.hasExpiryDate,
    );
  }
}

class PopCartDraft {
  const PopCartDraft({
    required this.uom,
    required this.conversionFactor,
    required this.batchNo,
    required this.serialNo,
    required this.expiryDate,
    required this.qty,
    required this.rate,
  });

  final String uom;
  final double conversionFactor;
  final String batchNo;
  final String serialNo;
  final String expiryDate;
  final double qty;
  final double rate;
}

class PopCartEntry {
  const PopCartEntry({
    required this.id,
    required this.item,
    required this.uom,
    required this.conversionFactor,
    required this.batchNo,
    required this.serialNo,
    required this.expiryDate,
    required this.qty,
    required this.rate,
  });

  final String id;
  final PopCatalogItem item;
  final String uom;
  final double conversionFactor;
  final String batchNo;
  final String serialNo;
  final String expiryDate;
  final double qty;
  final double rate;

  double get total => qty * rate;

  factory PopCartEntry.fromDraft(PopCatalogItem item, PopCartDraft draft) {
    return PopCartEntry(
      id: '${item.id}-${DateTime.now().microsecondsSinceEpoch}',
      item: item,
      uom: draft.uom.trim(),
      conversionFactor: draft.conversionFactor,
      batchNo: draft.batchNo.trim(),
      serialNo: draft.serialNo.trim(),
      expiryDate: draft.expiryDate.trim(),
      qty: draft.qty,
      rate: draft.rate,
    );
  }

  PopCartEntry copyWith({
    String? id,
    PopCatalogItem? item,
    String? uom,
    double? conversionFactor,
    String? batchNo,
    String? serialNo,
    String? expiryDate,
    double? qty,
    double? rate,
  }) {
    return PopCartEntry(
      id: id ?? this.id,
      item: item ?? this.item,
      uom: uom ?? this.uom,
      conversionFactor: conversionFactor ?? this.conversionFactor,
      batchNo: batchNo ?? this.batchNo,
      serialNo: serialNo ?? this.serialNo,
      expiryDate: expiryDate ?? this.expiryDate,
      qty: qty ?? this.qty,
      rate: rate ?? this.rate,
    );
  }

  bool matchesDraft(PopCatalogItem candidateItem, PopCartDraft draft) {
    return item.id == candidateItem.id &&
        uom.trim().toLowerCase() == draft.uom.trim().toLowerCase() &&
        batchNo.trim().toLowerCase() == draft.batchNo.trim().toLowerCase() &&
        _normalizeSerial(serialNo) == _normalizeSerial(draft.serialNo) &&
        expiryDate.trim().toLowerCase() ==
            draft.expiryDate.trim().toLowerCase() &&
        (rate - draft.rate).abs() < 0.0001;
  }

  static String _normalizeSerial(String value) {
    return value
        .split('\n')
        .map((String row) => row.trim())
        .where((String row) => row.isNotEmpty)
        .join('\n')
        .toLowerCase();
  }
}

enum PopCheckoutStatus {
  open,
  createdNotSubmitted,
  submitFailed,
}

class PopCheckoutDraft {
  const PopCheckoutDraft({
    required this.supplier,
    required this.company,
    required this.warehouse,
    required this.postingDate,
    required this.dueDate,
    required this.currency,
    required this.isPaid,
    required this.paymentMode,
    required this.cashBankAccount,
    required this.paidAmount,
    required this.status,
    required this.serverInvoiceId,
  });

  factory PopCheckoutDraft.initial() {
    final DateTime now = DateTime.now();
    final String year = now.year.toString().padLeft(4, '0');
    final String month = now.month.toString().padLeft(2, '0');
    final String day = now.day.toString().padLeft(2, '0');
    final String today = '$year-$month-$day';
    return PopCheckoutDraft(
      supplier: '',
      company: '',
      warehouse: '',
      postingDate: today,
      dueDate: today,
      currency: '',
      isPaid: false,
      paymentMode: '',
      cashBankAccount: '',
      paidAmount: 0,
      status: PopCheckoutStatus.open,
      serverInvoiceId: '',
    );
  }

  final String supplier;
  final String company;
  final String warehouse;
  final String postingDate;
  final String dueDate;
  final String currency;
  final bool isPaid;
  final String paymentMode;
  final String cashBankAccount;
  final double paidAmount;
  final PopCheckoutStatus status;
  final String serverInvoiceId;

  bool get hasPendingSubmit =>
      (status == PopCheckoutStatus.createdNotSubmitted ||
          status == PopCheckoutStatus.submitFailed) &&
      serverInvoiceId.trim().isNotEmpty;

  PopCheckoutDraft copyWith({
    String? supplier,
    String? company,
    String? warehouse,
    String? postingDate,
    String? dueDate,
    String? currency,
    bool? isPaid,
    String? paymentMode,
    String? cashBankAccount,
    double? paidAmount,
    PopCheckoutStatus? status,
    String? serverInvoiceId,
  }) {
    return PopCheckoutDraft(
      supplier: supplier ?? this.supplier,
      company: company ?? this.company,
      warehouse: warehouse ?? this.warehouse,
      postingDate: postingDate ?? this.postingDate,
      dueDate: dueDate ?? this.dueDate,
      currency: currency ?? this.currency,
      isPaid: isPaid ?? this.isPaid,
      paymentMode: paymentMode ?? this.paymentMode,
      cashBankAccount: cashBankAccount ?? this.cashBankAccount,
      paidAmount: paidAmount ?? this.paidAmount,
      status: status ?? this.status,
      serverInvoiceId: serverInvoiceId ?? this.serverInvoiceId,
    );
  }
}

enum PopCheckoutFlowResultType {
  success,
  validationError,
  failure,
  draftCreatedPendingSubmit,
}

class PopCheckoutFlowResult {
  const PopCheckoutFlowResult._({
    required this.type,
    this.invoiceId = '',
    this.message,
    this.failure,
  });

  const PopCheckoutFlowResult.success(String invoiceId)
    : this._(type: PopCheckoutFlowResultType.success, invoiceId: invoiceId);

  const PopCheckoutFlowResult.validationError(String message)
    : this._(
        type: PopCheckoutFlowResultType.validationError,
        message: message,
      );

  const PopCheckoutFlowResult.failure(Failure failure)
    : this._(type: PopCheckoutFlowResultType.failure, failure: failure);

  const PopCheckoutFlowResult.draftCreatedPendingSubmit({
    required String invoiceId,
    required String message,
  }) : this._(
         type: PopCheckoutFlowResultType.draftCreatedPendingSubmit,
         invoiceId: invoiceId,
         message: message,
       );

  final PopCheckoutFlowResultType type;
  final String invoiceId;
  final String? message;
  final Failure? failure;

  bool get isSuccess => type == PopCheckoutFlowResultType.success;
}
