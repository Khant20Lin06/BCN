import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/local_database.dart';
import '../../../items/domain/entities/item_entity.dart';
import '../../../items/domain/value_objects/item_query.dart';
import '../../domain/entities/pos_cart_models.dart';

final posLocalDataSourceProvider = Provider<PosLocalDataSource>((Ref ref) {
  return PosLocalDataSource(database: ref.watch(localDatabaseProvider));
});

class PosLocalDataSource {
  const PosLocalDataSource({required LocalDatabase database})
    : _database = database;

  final LocalDatabase _database;

  Future<List<ItemEntity>> loadCachedPosCatalogPage({
    required ItemQuery query,
    String? priceList,
    String? warehouse,
  }) async {
    if (query.offset != 0 || query.limit <= 0) {
      return const <ItemEntity>[];
    }
    final List<PosCatalogCacheEntry> rows = await _database.getPosCatalogCache(
      cacheKeyValue: _catalogCacheKey(
        query: query,
        priceList: priceList,
        warehouse: warehouse,
      ),
      limit: query.limit,
    );
    return rows.map(_mapCatalogCacheRow).toList(growable: false);
  }

  Future<void> saveCachedPosCatalogPage({
    required ItemQuery query,
    required List<ItemEntity> items,
    String? priceList,
    String? warehouse,
  }) async {
    if (query.offset != 0) {
      return;
    }
    final String cacheKey = _catalogCacheKey(
      query: query,
      priceList: priceList,
      warehouse: warehouse,
    );
    final DateTime now = DateTime.now();
    final List<PosCatalogCacheEntriesCompanion> rows = items
        .take(query.limit)
        .toList(growable: false)
        .asMap()
        .entries
        .map((MapEntry<int, ItemEntity> entry) {
          final ItemEntity item = entry.value;
          return PosCatalogCacheEntriesCompanion.insert(
            id: '$cacheKey::${entry.key}::${item.id}',
            cacheKey: cacheKey,
            sortOrder: entry.key,
            itemId: item.id,
            itemCode: Value<String?>(_nullIfBlank(item.itemCode)),
            itemName: item.itemName,
            itemGroup: item.itemGroup,
            stockUom: item.stockUom,
            barcode: Value<String?>(_nullIfBlank(item.barcode)),
            image: Value<String?>(_nullIfBlank(item.image)),
            description: Value<String?>(_nullIfBlank(item.description)),
            stockQty: Value<double?>(item.stockQty),
            openingStock: Value<double?>(item.openingStock),
            disabled: Value<bool>(item.disabled),
            hasVariants: Value<bool>(item.hasVariants),
            maintainStock: Value<bool>(item.maintainStock),
            hasBatchNo: Value<bool>(item.hasBatchNo),
            createNewBatch: Value<bool>(item.createNewBatch),
            hasSerialNo: Value<bool>(item.hasSerialNo),
            hasExpiryDate: Value<bool>(item.hasExpiryDate),
            valuationRate: Value<double?>(item.valuationRate),
            standardRate: Value<double?>(item.standardRate),
            currency: Value<String?>(_nullIfBlank(item.currency)),
            modified: Value<DateTime?>(item.modified),
            updatedAt: Value<DateTime>(now),
          );
        })
        .toList(growable: false);
    await _database.replacePosCatalogCache(
      cacheKeyValue: cacheKey,
      entries: rows,
    );
  }

  Future<List<PosCartEntry>> loadOpenCartEntries({
    required String userKey,
  }) async {
    final String normalizedUserKey = userKey.trim();
    if (normalizedUserKey.isEmpty) {
      return const <PosCartEntry>[];
    }
    final List<PosCartLine> rows = await _database.getPosCartLines(
      _cartIdForUser(normalizedUserKey),
    );
    return rows.map(_mapLine).toList(growable: false);
  }

  Future<PosCheckoutDraft> loadOpenCartDraft({required String userKey}) async {
    final String normalizedUserKey = userKey.trim();
    if (normalizedUserKey.isEmpty) {
      return PosCheckoutDraft.initial();
    }
    final PosCart? row = await _database.getPosCartById(
      _cartIdForUser(normalizedUserKey),
    );
    if (row == null) {
      return PosCheckoutDraft.initial();
    }
    final PosCheckoutStatus status = _parseStatus(row.status);
    final bool isReturnOpen = status == PosCheckoutStatus.returnOpen;
    return PosCheckoutDraft(
      customer: row.customer ?? '',
      warehouse: row.warehouse ?? '',
      priceList: row.priceList ?? '',
      campaign: row.campaign ?? '',
      email: row.email ?? '',
      phoneNumber: row.phoneNumber ?? '',
      date: row.postingDate ?? PosCheckoutDraft.initial().date,
      paymentMode: row.paymentMode ?? '',
      taxAmount: row.taxAmount ?? 0,
      status: status,
      returnAgainstInvoiceId: isReturnOpen ? row.serverInvoiceId ?? '' : '',
      serverInvoiceId: isReturnOpen ? '' : row.serverInvoiceId ?? '',
    );
  }

  Future<void> upsertOpenCartEntry({
    required String userKey,
    required PosCartEntry entry,
  }) async {
    final String normalizedUserKey = userKey.trim();
    if (normalizedUserKey.isEmpty) {
      return;
    }
    final String cartId = _cartIdForUser(normalizedUserKey);
    // Pricing-rule metadata is transient and recalculated after hydration.
    // Persisting a discounted rate would apply the same discount again.
    final double persistedRate = entry.basePrice;
    await _database.upsertPosCart(
      PosCartsCompanion.insert(
        id: cartId,
        userId: normalizedUserKey,
        updatedAt: Value<DateTime>(DateTime.now()),
      ),
    );
    await _database.upsertPosCartLine(
      PosCartLinesCompanion.insert(
        id: entry.id,
        cartId: cartId,
        itemId: entry.item.id,
        itemName: entry.item.itemName,
        itemGroup: entry.item.itemGroup,
        stockUom: entry.item.stockUom,
        uom: entry.uom.trim(),
        conversionFactor: Value<double>(entry.conversionFactor),
        qty: entry.qty,
        rate: persistedRate,
        amount: entry.qty * persistedRate,
        itemCode: Value<String?>(_nullIfBlank(entry.item.itemCode)),
        image: Value<String?>(_nullIfBlank(entry.item.image)),
        currency: Value<String?>(_nullIfBlank(entry.item.currency)),
        hasBatchNo: Value<bool>(entry.item.hasBatchNo),
        hasSerialNo: Value<bool>(entry.item.hasSerialNo),
        standardRate: Value<double?>(entry.item.standardRate),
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
    await _database.deletePosCartLine(entryId);
  }

  Future<void> clearOpenCart({required String userKey}) async {
    final String normalizedUserKey = userKey.trim();
    if (normalizedUserKey.isEmpty) {
      return;
    }
    await _database.clearPosCart(_cartIdForUser(normalizedUserKey));
  }

  Future<void> saveCheckoutInfo({
    required String userKey,
    required PosCheckoutDraft draft,
  }) async {
    final String normalizedUserKey = userKey.trim();
    if (normalizedUserKey.isEmpty) {
      return;
    }
    await _database.upsertPosCart(
      PosCartsCompanion.insert(
        id: _cartIdForUser(normalizedUserKey),
        userId: normalizedUserKey,
        customer: Value<String?>(_nullIfBlank(draft.customer)),
        warehouse: Value<String?>(_nullIfBlank(draft.warehouse)),
        priceList: Value<String?>(_nullIfBlank(draft.priceList)),
        campaign: Value<String?>(_nullIfBlank(draft.campaign)),
        email: Value<String?>(_nullIfBlank(draft.email)),
        phoneNumber: Value<String?>(_nullIfBlank(draft.phoneNumber)),
        postingDate: Value<String?>(_nullIfBlank(draft.date)),
        status: Value<String>(_statusToStorage(draft.status)),
        serverInvoiceId: Value<String?>(
          _nullIfBlank(_storedServerInvoiceId(draft)),
        ),
        updatedAt: Value<DateTime>(DateTime.now()),
      ),
    );
  }

  Future<void> savePaymentDraft({
    required String userKey,
    required PosCheckoutDraft draft,
  }) async {
    final String normalizedUserKey = userKey.trim();
    if (normalizedUserKey.isEmpty) {
      return;
    }
    await _database.upsertPosCart(
      PosCartsCompanion.insert(
        id: _cartIdForUser(normalizedUserKey),
        userId: normalizedUserKey,
        paymentMode: Value<String?>(_nullIfBlank(draft.paymentMode)),
        taxAmount: Value<double?>(draft.taxAmount),
        status: Value<String>(_statusToStorage(draft.status)),
        serverInvoiceId: Value<String?>(
          _nullIfBlank(_storedServerInvoiceId(draft)),
        ),
        updatedAt: Value<DateTime>(DateTime.now()),
      ),
    );
  }

  Future<void> saveSubmissionState({
    required String userKey,
    required PosCheckoutDraft draft,
  }) async {
    final String normalizedUserKey = userKey.trim();
    if (normalizedUserKey.isEmpty) {
      return;
    }
    await _database.upsertPosCart(
      PosCartsCompanion.insert(
        id: _cartIdForUser(normalizedUserKey),
        userId: normalizedUserKey,
        status: Value<String>(_statusToStorage(draft.status)),
        serverInvoiceId: Value<String?>(
          _nullIfBlank(_storedServerInvoiceId(draft)),
        ),
        updatedAt: Value<DateTime>(DateTime.now()),
      ),
    );
  }

  PosCartEntry _mapLine(PosCartLine row) {
    return PosCartEntry(
      id: row.id,
      item: ItemEntity(
        id: row.itemId,
        itemCode: row.itemCode,
        itemName: row.itemName,
        itemGroup: row.itemGroup,
        stockUom: row.stockUom,
        image: row.image,
        description: null,
        stockQty: null,
        openingStock: null,
        disabled: false,
        hasVariants: false,
        maintainStock: true,
        hasBatchNo: row.hasBatchNo,
        hasSerialNo: row.hasSerialNo,
        valuationRate: null,
        standardRate: row.standardRate,
        currency: row.currency,
        modified: null,
      ),
      uom: row.uom,
      conversionFactor: row.conversionFactor,
      batchNo: row.batchNo ?? '',
      serialNo: row.serialNo ?? '',
      expiryDate: row.expiryDate ?? '',
      qty: row.qty,
      price: row.rate,
      stockWarning: null,
    );
  }

  ItemEntity _mapCatalogCacheRow(PosCatalogCacheEntry row) {
    return ItemEntity(
      id: row.itemId,
      itemCode: row.itemCode,
      itemName: row.itemName,
      itemGroup: row.itemGroup,
      stockUom: row.stockUom,
      barcode: row.barcode,
      image: row.image,
      description: row.description,
      stockQty: row.stockQty,
      openingStock: row.openingStock,
      disabled: row.disabled,
      hasVariants: row.hasVariants,
      maintainStock: row.maintainStock,
      hasBatchNo: row.hasBatchNo,
      createNewBatch: row.createNewBatch,
      hasSerialNo: row.hasSerialNo,
      hasExpiryDate: row.hasExpiryDate,
      valuationRate: row.valuationRate,
      standardRate: row.standardRate,
      currency: row.currency,
      modified: row.modified,
    );
  }

  String _cartIdForUser(String userKey) {
    return 'open::${userKey.trim().toLowerCase()}';
  }

  String _catalogCacheKey({
    required ItemQuery query,
    String? priceList,
    String? warehouse,
  }) {
    String encode(String? value) =>
        Uri.encodeQueryComponent((value ?? '').trim());
    return <String>[
      'pos_catalog',
      'v=2',
      'priceList=${encode(priceList)}',
      'warehouse=${encode(warehouse)}',
      'search=${encode(query.search)}',
      'itemGroup=${encode(query.itemGroup)}',
      'disabled=${query.disabled?.toString() ?? ''}',
      'sort=${query.sortField.name}',
      'ascending=${query.sortAscending}',
      'limit=${query.limit}',
    ].join('|');
  }

  PosCheckoutStatus _parseStatus(String value) {
    switch (value.trim().toLowerCase()) {
      case 'return_open':
        return PosCheckoutStatus.returnOpen;
      case 'created_not_submitted':
        return PosCheckoutStatus.createdNotSubmitted;
      case 'submit_failed':
        return PosCheckoutStatus.submitFailed;
      default:
        return PosCheckoutStatus.open;
    }
  }

  String _statusToStorage(PosCheckoutStatus value) {
    switch (value) {
      case PosCheckoutStatus.returnOpen:
        return 'return_open';
      case PosCheckoutStatus.createdNotSubmitted:
        return 'created_not_submitted';
      case PosCheckoutStatus.submitFailed:
        return 'submit_failed';
      case PosCheckoutStatus.open:
        return 'open';
    }
  }

  String _storedServerInvoiceId(PosCheckoutDraft draft) {
    if (draft.status == PosCheckoutStatus.returnOpen) {
      return draft.returnAgainstInvoiceId.trim();
    }
    return draft.serverInvoiceId.trim();
  }

  String? _nullIfBlank(String? value) {
    final String normalized = (value ?? '').trim();
    return normalized.isEmpty ? null : normalized;
  }
}
