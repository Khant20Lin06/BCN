import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/local_database.dart';
import '../../domain/entities/pop_models.dart';

final popLocalDataSourceProvider = Provider<PopLocalDataSource>((Ref ref) {
  return PopLocalDataSource(database: ref.watch(localDatabaseProvider));
});

class PopLocalDataSource {
  const PopLocalDataSource({required LocalDatabase database})
    : _database = database;

  final LocalDatabase _database;

  Future<List<PopCartEntry>> loadOpenCartEntries({
    required String userKey,
  }) async {
    final String normalizedUserKey = userKey.trim();
    if (normalizedUserKey.isEmpty) {
      return const <PopCartEntry>[];
    }
    final List<PopCartLine> rows = await _database.getPopCartLines(
      _cartIdForUser(normalizedUserKey),
    );
    return rows.map(_mapLine).toList(growable: false);
  }

  Future<PopCheckoutDraft> loadOpenCartDraft({
    required String userKey,
  }) async {
    final String normalizedUserKey = userKey.trim();
    if (normalizedUserKey.isEmpty) {
      return PopCheckoutDraft.initial();
    }
    final PopCart? row = await _database.getPopCartById(
      _cartIdForUser(normalizedUserKey),
    );
    if (row == null) {
      return PopCheckoutDraft.initial();
    }
    return PopCheckoutDraft(
      supplier: row.supplier ?? '',
      company: row.company ?? '',
      warehouse: row.warehouse ?? '',
      postingDate: row.postingDate ?? PopCheckoutDraft.initial().postingDate,
      dueDate: row.dueDate ?? PopCheckoutDraft.initial().dueDate,
      currency: row.currency ?? '',
      isPaid: row.isPaid,
      paymentMode: row.paymentMode ?? '',
      cashBankAccount: row.cashBankAccount ?? '',
      paidAmount: row.paidAmount ?? 0,
      status: _parseStatus(row.status),
      serverInvoiceId: row.serverInvoiceId ?? '',
    );
  }

  Future<void> upsertOpenCartEntry({
    required String userKey,
    required PopCartEntry entry,
  }) async {
    final String normalizedUserKey = userKey.trim();
    if (normalizedUserKey.isEmpty) {
      return;
    }
    final String cartId = _cartIdForUser(normalizedUserKey);
    await _database.upsertPopCart(
      PopCartsCompanion.insert(
        id: cartId,
        userId: normalizedUserKey,
        updatedAt: Value<DateTime>(DateTime.now()),
      ),
    );
    await _database.upsertPopCartLine(
      PopCartLinesCompanion.insert(
        id: entry.id,
        cartId: cartId,
        itemId: entry.item.id,
        itemName: entry.item.label,
        stockUom: entry.item.stockUom,
        uom: entry.uom.trim(),
        conversionFactor: Value<double>(entry.conversionFactor),
        qty: entry.qty,
        rate: entry.rate,
        amount: entry.total,
        itemCode: Value<String?>(_nullIfBlank(entry.item.itemCode)),
        barcode: Value<String?>(_nullIfBlank(entry.item.barcode)),
        image: Value<String?>(_nullIfBlank(entry.item.image)),
        currency: Value<String?>(_nullIfBlank(entry.item.currency)),
        batchNo: Value<String?>(_nullIfBlank(entry.batchNo)),
        serialNo: Value<String?>(_nullIfBlank(entry.serialNo)),
        expiryDate: Value<String?>(_nullIfBlank(entry.expiryDate)),
        updatedAt: Value<DateTime>(DateTime.now()),
      ),
    );
  }

  Future<void> deleteOpenCartEntry({
    required String userKey,
    required String entryId,
  }) async {
    if (userKey.trim().isEmpty || entryId.trim().isEmpty) {
      return;
    }
    await _database.deletePopCartLine(entryId);
  }

  Future<void> clearOpenCart({required String userKey}) async {
    final String normalizedUserKey = userKey.trim();
    if (normalizedUserKey.isEmpty) {
      return;
    }
    await _database.clearPopCart(_cartIdForUser(normalizedUserKey));
  }

  Future<void> saveCheckoutInfo({
    required String userKey,
    required PopCheckoutDraft draft,
  }) async {
    final String normalizedUserKey = userKey.trim();
    if (normalizedUserKey.isEmpty) {
      return;
    }
    await _database.upsertPopCart(
      PopCartsCompanion.insert(
        id: _cartIdForUser(normalizedUserKey),
        userId: normalizedUserKey,
        supplier: Value<String?>(_nullIfBlank(draft.supplier)),
        company: Value<String?>(_nullIfBlank(draft.company)),
        warehouse: Value<String?>(_nullIfBlank(draft.warehouse)),
        postingDate: Value<String?>(_nullIfBlank(draft.postingDate)),
        dueDate: Value<String?>(_nullIfBlank(draft.dueDate)),
        currency: Value<String?>(_nullIfBlank(draft.currency)),
        isPaid: Value<bool>(draft.isPaid),
        paymentMode: Value<String?>(_nullIfBlank(draft.paymentMode)),
        cashBankAccount: Value<String?>(_nullIfBlank(draft.cashBankAccount)),
        paidAmount: Value<double?>(draft.paidAmount),
        updatedAt: Value<DateTime>(DateTime.now()),
      ),
    );
  }

  Future<void> saveSubmissionState({
    required String userKey,
    required PopCheckoutDraft draft,
  }) async {
    final String normalizedUserKey = userKey.trim();
    if (normalizedUserKey.isEmpty) {
      return;
    }
    await _database.upsertPopCart(
      PopCartsCompanion.insert(
        id: _cartIdForUser(normalizedUserKey),
        userId: normalizedUserKey,
        status: Value<String>(_statusToStorage(draft.status)),
        serverInvoiceId: Value<String?>(_nullIfBlank(draft.serverInvoiceId)),
        updatedAt: Value<DateTime>(DateTime.now()),
      ),
    );
  }

  PopCartEntry _mapLine(PopCartLine row) {
    return PopCartEntry(
      id: row.id,
      item: PopCatalogItem(
        id: row.itemId,
        label: row.itemName,
        itemCode: row.itemCode ?? row.itemId,
        stockUom: row.stockUom,
        barcode: row.barcode,
        image: row.image,
        currency: row.currency,
      ),
      uom: row.uom,
      conversionFactor: row.conversionFactor,
      batchNo: row.batchNo ?? '',
      serialNo: row.serialNo ?? '',
      expiryDate: row.expiryDate ?? '',
      qty: row.qty,
      rate: row.rate,
    );
  }

  String _cartIdForUser(String userKey) {
    return 'open::${userKey.trim().toLowerCase()}';
  }

  PopCheckoutStatus _parseStatus(String value) {
    switch (value.trim().toLowerCase()) {
      case 'created_not_submitted':
        return PopCheckoutStatus.createdNotSubmitted;
      case 'submit_failed':
        return PopCheckoutStatus.submitFailed;
      default:
        return PopCheckoutStatus.open;
    }
  }

  String _statusToStorage(PopCheckoutStatus value) {
    switch (value) {
      case PopCheckoutStatus.createdNotSubmitted:
        return 'created_not_submitted';
      case PopCheckoutStatus.submitFailed:
        return 'submit_failed';
      case PopCheckoutStatus.open:
        return 'open';
    }
  }

  String? _nullIfBlank(String? value) {
    final String normalized = (value ?? '').trim();
    return normalized.isEmpty ? null : normalized;
  }
}
