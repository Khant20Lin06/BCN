import '../../../items/domain/entities/item_entity.dart';

class PosCartDraft {
  const PosCartDraft({
    required this.uom,
    required this.conversionFactor,
    required this.batchNo,
    required this.serialNo,
    required this.expiryDate,
    required this.qty,
    required this.price,
  });

  final String uom;
  final double conversionFactor;
  final String batchNo;
  final String serialNo;
  final String expiryDate;
  final double qty;
  final double price;
}

class PosCartEntry {
  const PosCartEntry({
    required this.id,
    required this.item,
    required this.uom,
    required this.conversionFactor,
    required this.batchNo,
    required this.serialNo,
    required this.expiryDate,
    required this.qty,
    required this.price,
    this.originalPrice,
    this.discountPercentage,
    this.revalidationWarning,
    this.stockWarning,
  });

  static const Object _unset = Object();

  final String id;
  final ItemEntity item;
  final String uom;
  final double conversionFactor;
  final String batchNo;
  final String serialNo;
  final String expiryDate;
  final double qty;
  final double price;
  // Set when pricing rule applied — original list price before discount.
  final double? originalPrice;
  // Discount percentage from pricing rule (0–100).
  final double? discountPercentage;
  final String? revalidationWarning;
  final String? stockWarning;

  bool get hasDiscount =>
      discountPercentage != null &&
      discountPercentage! > 0 &&
      originalPrice != null &&
      originalPrice! > price;

  double get basePrice => hasDiscount ? originalPrice! : price;

  double get total => qty * price;

  factory PosCartEntry.fromDraft(ItemEntity item, PosCartDraft draft) {
    return PosCartEntry(
      id: '${item.id}-${DateTime.now().microsecondsSinceEpoch}',
      item: item,
      uom: draft.uom.trim(),
      conversionFactor: draft.conversionFactor,
      batchNo: draft.batchNo.trim(),
      serialNo: draft.serialNo.trim(),
      expiryDate: draft.expiryDate.trim(),
      qty: draft.qty,
      price: draft.price,
      revalidationWarning: null,
      stockWarning: null,
    );
  }

  PosCartEntry copyWith({
    String? id,
    ItemEntity? item,
    String? uom,
    double? conversionFactor,
    String? batchNo,
    String? serialNo,
    String? expiryDate,
    double? qty,
    double? price,
    Object? originalPrice = _unset,
    Object? discountPercentage = _unset,
    Object? revalidationWarning = _unset,
    Object? stockWarning = _unset,
  }) {
    return PosCartEntry(
      id: id ?? this.id,
      item: item ?? this.item,
      uom: uom ?? this.uom,
      conversionFactor: conversionFactor ?? this.conversionFactor,
      batchNo: batchNo ?? this.batchNo,
      serialNo: serialNo ?? this.serialNo,
      expiryDate: expiryDate ?? this.expiryDate,
      qty: qty ?? this.qty,
      price: price ?? this.price,
      originalPrice: identical(originalPrice, _unset)
          ? this.originalPrice
          : (originalPrice as num?)?.toDouble(),
      discountPercentage: identical(discountPercentage, _unset)
          ? this.discountPercentage
          : (discountPercentage as num?)?.toDouble(),
      revalidationWarning: identical(revalidationWarning, _unset)
          ? this.revalidationWarning
          : revalidationWarning as String?,
      stockWarning: identical(stockWarning, _unset)
          ? this.stockWarning
          : stockWarning as String?,
    );
  }

  PosCartEntry clearRevalidationWarning() {
    return copyWith(revalidationWarning: null);
  }

  PosCartEntry clearStockWarning() {
    return copyWith(stockWarning: null);
  }

  bool matchesDraft(ItemEntity candidateItem, PosCartDraft draft) {
    return item.id == candidateItem.id &&
        uom.trim().toLowerCase() == draft.uom.trim().toLowerCase() &&
        batchNo.trim().toLowerCase() == draft.batchNo.trim().toLowerCase() &&
        _normalizeSerial(serialNo) == _normalizeSerial(draft.serialNo) &&
        expiryDate.trim().toLowerCase() ==
            draft.expiryDate.trim().toLowerCase() &&
        (basePrice - draft.price).abs() < 0.0001;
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

class PosCheckoutDraft {
  const PosCheckoutDraft({
    required this.customer,
    required this.warehouse,
    required this.priceList,
    this.campaign = '',
    required this.email,
    required this.phoneNumber,
    required this.date,
    required this.paymentMode,
    required this.taxAmount,
    required this.status,
    required this.returnAgainstInvoiceId,
    required this.serverInvoiceId,
  });

  factory PosCheckoutDraft.initial() {
    final DateTime now = DateTime.now();
    final String year = now.year.toString().padLeft(4, '0');
    final String month = now.month.toString().padLeft(2, '0');
    final String day = now.day.toString().padLeft(2, '0');
    return PosCheckoutDraft(
      customer: '',
      warehouse: '',
      priceList: '',
      campaign: '',
      email: '',
      phoneNumber: '',
      date: '$year-$month-$day',
      paymentMode: '',
      taxAmount: 0,
      status: PosCheckoutStatus.open,
      returnAgainstInvoiceId: '',
      serverInvoiceId: '',
    );
  }

  final String customer;
  final String warehouse;
  final String priceList;
  final String campaign;
  final String email;
  final String phoneNumber;
  final String date;
  final String paymentMode;
  final double taxAmount;
  final PosCheckoutStatus status;
  final String returnAgainstInvoiceId;
  final String serverInvoiceId;

  bool get isReturnMode =>
      status == PosCheckoutStatus.returnOpen &&
      returnAgainstInvoiceId.trim().isNotEmpty;

  bool get hasPendingSubmit =>
      (status == PosCheckoutStatus.createdNotSubmitted ||
          status == PosCheckoutStatus.submitFailed) &&
      serverInvoiceId.trim().isNotEmpty;

  PosCheckoutDraft copyWith({
    String? customer,
    String? warehouse,
    String? priceList,
    String? campaign,
    String? email,
    String? phoneNumber,
    String? date,
    String? paymentMode,
    double? taxAmount,
    PosCheckoutStatus? status,
    String? returnAgainstInvoiceId,
    String? serverInvoiceId,
  }) {
    return PosCheckoutDraft(
      customer: customer ?? this.customer,
      warehouse: warehouse ?? this.warehouse,
      priceList: priceList ?? this.priceList,
      campaign: campaign ?? this.campaign,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      date: date ?? this.date,
      paymentMode: paymentMode ?? this.paymentMode,
      taxAmount: taxAmount ?? this.taxAmount,
      status: status ?? this.status,
      returnAgainstInvoiceId:
          returnAgainstInvoiceId ?? this.returnAgainstInvoiceId,
      serverInvoiceId: serverInvoiceId ?? this.serverInvoiceId,
    );
  }
}

enum PosCheckoutStatus { open, returnOpen, createdNotSubmitted, submitFailed }
