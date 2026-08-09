import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

part 'local_database.g.dart';

@TableIndex(name: 'idx_cached_items_code', columns: {#itemCode})
@TableIndex(name: 'idx_cached_items_group', columns: {#itemGroup})
@TableIndex(name: 'idx_cached_items_disabled', columns: {#disabled})
class CachedItems extends Table {
  TextColumn get id => text()();

  TextColumn get itemCode => text().nullable()();

  TextColumn get itemName => text()();

  TextColumn get itemGroup => text()();

  TextColumn get stockUom => text()();

  TextColumn get description => text().nullable()();

  BoolColumn get disabled => boolean().withDefault(const Constant(false))();

  BoolColumn get hasVariants => boolean().withDefault(const Constant(false))();

  RealColumn get valuationRate => real().nullable()();

  DateTimeColumn get modified => dateTime().nullable()();

  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@TableIndex(name: 'idx_pos_carts_user', columns: {#userId})
class PosCarts extends Table {
  TextColumn get id => text()();

  TextColumn get userId => text()();

  TextColumn get company => text().nullable()();

  TextColumn get customer => text().nullable()();

  TextColumn get warehouse => text().nullable()();

  TextColumn get postingDate => text().nullable()();

  TextColumn get currency => text().nullable()();

  TextColumn get priceList => text().nullable()();

  TextColumn get campaign => text().nullable()();

  TextColumn get email => text().nullable()();

  TextColumn get phoneNumber => text().nullable()();

  TextColumn get paymentMode => text().nullable()();

  RealColumn get taxAmount => real().nullable()();

  TextColumn get status => text().withDefault(const Constant('open'))();

  TextColumn get serverInvoiceId => text().nullable()();

  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

class PosCartLines extends Table {
  TextColumn get id => text()();

  TextColumn get cartId => text()();

  TextColumn get itemId => text()();

  TextColumn get itemCode => text().nullable()();

  TextColumn get itemName => text()();

  TextColumn get itemGroup => text()();

  TextColumn get stockUom => text()();

  TextColumn get image => text().nullable()();

  TextColumn get currency => text().nullable()();

  BoolColumn get hasBatchNo => boolean().withDefault(const Constant(false))();

  BoolColumn get hasSerialNo => boolean().withDefault(const Constant(false))();

  RealColumn get standardRate => real().nullable()();

  TextColumn get uom => text()();

  RealColumn get conversionFactor => real().withDefault(const Constant(1))();

  TextColumn get batchNo => text().nullable()();

  TextColumn get serialNo => text().nullable()();

  TextColumn get expiryDate => text().nullable()();

  RealColumn get qty => real()();

  RealColumn get rate => real()();

  RealColumn get amount => real()();

  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

class PopCarts extends Table {
  TextColumn get id => text()();

  TextColumn get userId => text()();

  TextColumn get supplier => text().nullable()();

  TextColumn get company => text().nullable()();

  TextColumn get warehouse => text().nullable()();

  TextColumn get postingDate => text().nullable()();

  TextColumn get dueDate => text().nullable()();

  TextColumn get currency => text().nullable()();

  BoolColumn get isPaid => boolean().withDefault(const Constant(false))();

  TextColumn get paymentMode => text().nullable()();

  TextColumn get cashBankAccount => text().nullable()();

  RealColumn get paidAmount => real().nullable()();

  TextColumn get status => text().withDefault(const Constant('open'))();

  TextColumn get serverInvoiceId => text().nullable()();

  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

class PopCartLines extends Table {
  TextColumn get id => text()();

  TextColumn get cartId => text()();

  TextColumn get itemId => text()();

  TextColumn get itemCode => text().nullable()();

  TextColumn get itemName => text()();

  TextColumn get stockUom => text()();

  TextColumn get barcode => text().nullable()();

  TextColumn get image => text().nullable()();

  TextColumn get currency => text().nullable()();

  TextColumn get uom => text()();

  RealColumn get conversionFactor => real().withDefault(const Constant(1))();

  TextColumn get batchNo => text().nullable()();

  TextColumn get serialNo => text().nullable()();

  TextColumn get expiryDate => text().nullable()();

  RealColumn get qty => real()();

  RealColumn get rate => real()();

  RealColumn get amount => real()();

  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@TableIndex(name: 'idx_catalog_cache_key', columns: {#cacheKey})
@TableIndex(
  name: 'idx_catalog_cache_key_sort',
  columns: {#cacheKey, #sortOrder},
)
class PosCatalogCacheEntries extends Table {
  TextColumn get id => text()();

  TextColumn get cacheKey => text()();

  IntColumn get sortOrder => integer()();

  TextColumn get itemId => text()();

  TextColumn get itemCode => text().nullable()();

  TextColumn get itemName => text()();

  TextColumn get itemGroup => text()();

  TextColumn get stockUom => text()();

  TextColumn get barcode => text().nullable()();

  TextColumn get image => text().nullable()();

  TextColumn get description => text().nullable()();

  RealColumn get stockQty => real().nullable()();

  RealColumn get openingStock => real().nullable()();

  BoolColumn get disabled => boolean().withDefault(const Constant(false))();

  BoolColumn get hasVariants => boolean().withDefault(const Constant(false))();

  BoolColumn get maintainStock =>
      boolean().withDefault(const Constant(false))();

  BoolColumn get hasBatchNo => boolean().withDefault(const Constant(false))();

  BoolColumn get createNewBatch =>
      boolean().withDefault(const Constant(false))();

  BoolColumn get hasSerialNo => boolean().withDefault(const Constant(false))();

  BoolColumn get hasExpiryDate =>
      boolean().withDefault(const Constant(false))();

  RealColumn get valuationRate => real().nullable()();

  RealColumn get standardRate => real().nullable()();

  TextColumn get currency => text().nullable()();

  DateTimeColumn get modified => dateTime().nullable()();

  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DriftDatabase(
  tables: <Type>[
    CachedItems,
    PosCarts,
    PosCartLines,
    PopCarts,
    PopCartLines,
    PosCatalogCacheEntries,
  ],
)
class LocalDatabase extends _$LocalDatabase {
  LocalDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'frappe_mobile_item_app_db'));

  @override
  int get schemaVersion => 9;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator migrator) async {
      await migrator.createAll();
    },
    onUpgrade: (Migrator migrator, int from, int to) async {
      if (from < 2) {
        await migrator.createTable(posCarts);
        await migrator.createTable(posCartLines);
      }
      if (from < 3) {
        await migrator.addColumn(
          posCartLines,
          posCartLines.conversionFactor as GeneratedColumn<Object>,
        );
      }
      if (from < 4) {
        await migrator.addColumn(
          posCartLines,
          posCartLines.expiryDate as GeneratedColumn<Object>,
        );
      }
      if (from < 5) {
        await migrator.createTable(posCatalogCacheEntries);
      }
      if (from < 6) {
        await migrator.addColumn(
          posCarts,
          posCarts.email as GeneratedColumn<Object>,
        );
        await migrator.addColumn(
          posCarts,
          posCarts.phoneNumber as GeneratedColumn<Object>,
        );
      }
      if (from < 7) {
        await migrator.createTable(popCarts);
        await migrator.createTable(popCartLines);
      }
      if (from < 8) {
        // Add indexes for query-hot columns.  SQLite CREATE INDEX IF NOT EXISTS
        // is idempotent so this is safe to run on any device reaching v8.
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_cached_items_code '
          'ON cached_items(item_code)',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_cached_items_group '
          'ON cached_items(item_group)',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_cached_items_disabled '
          'ON cached_items(disabled)',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_pos_carts_user '
          'ON pos_carts(user_id)',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_catalog_cache_key '
          'ON pos_catalog_cache_entries(cache_key)',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_catalog_cache_key_sort '
          'ON pos_catalog_cache_entries(cache_key, sort_order)',
        );
      }
      if (from >= 2 && from < 9) {
        await migrator.addColumn(
          posCarts,
          posCarts.campaign as GeneratedColumn<Object>,
        );
      }
    },
  );

  Future<void> upsertItems(List<CachedItemsCompanion> items) async {
    await batch((Batch batch) {
      batch.insertAllOnConflictUpdate(cachedItems, items);
    });
  }

  Future<void> upsertItem(CachedItemsCompanion item) async {
    await into(cachedItems).insertOnConflictUpdate(item);
  }

  Future<CachedItem?> getItemById(String id) {
    return (select(
      cachedItems,
    )..where((CachedItems tbl) => tbl.id.equals(id))).getSingleOrNull();
  }

  Future<void> deleteById(String id) async {
    await (delete(
      cachedItems,
    )..where((CachedItems tbl) => tbl.id.equals(id))).go();
  }

  Future<void> clearItems() async {
    await delete(cachedItems).go();
  }

  Future<List<CachedItem>> getItems({
    required int limit,
    required int offset,
    String? search,
    String? itemGroup,
    bool? disabled,
  }) async {
    final SimpleSelectStatement<$CachedItemsTable, CachedItem> query =
        select(cachedItems)
          ..orderBy(<OrderingTerm Function($CachedItemsTable)>[
            (CachedItems tbl) => OrderingTerm.desc(tbl.modified),
          ])
          ..limit(limit, offset: offset);

    if (itemGroup != null && itemGroup.trim().isNotEmpty) {
      query.where((CachedItems tbl) => tbl.itemGroup.equals(itemGroup));
    }

    if (disabled != null) {
      query.where((CachedItems tbl) => tbl.disabled.equals(disabled));
    }

    if (search != null && search.trim().isNotEmpty) {
      final String pattern = '%$search%';
      query.where(
        (CachedItems tbl) =>
            tbl.itemName.like(pattern) | tbl.itemCode.like(pattern),
      );
    }

    return query.get();
  }

  Future<void> upsertPosCart(PosCartsCompanion cart) async {
    await into(posCarts).insertOnConflictUpdate(cart);
  }

  Future<PosCart?> getPosCartById(String cartId) {
    return (select(
      posCarts,
    )..where((PosCarts tbl) => tbl.id.equals(cartId))).getSingleOrNull();
  }

  Future<void> upsertPosCartLine(PosCartLinesCompanion line) async {
    await into(posCartLines).insertOnConflictUpdate(line);
  }

  Future<List<PosCartLine>> getPosCartLines(String cartId) {
    return (select(posCartLines)
          ..where((PosCartLines tbl) => tbl.cartId.equals(cartId))
          ..orderBy(<OrderingTerm Function($PosCartLinesTable)>[
            (PosCartLines tbl) => OrderingTerm.desc(tbl.updatedAt),
          ]))
        .get();
  }

  Future<void> deletePosCartLine(String lineId) async {
    await (delete(
      posCartLines,
    )..where((PosCartLines tbl) => tbl.id.equals(lineId))).go();
  }

  Future<void> clearPosCart(String cartId) async {
    await transaction(() async {
      await (delete(
        posCartLines,
      )..where((PosCartLines tbl) => tbl.cartId.equals(cartId))).go();
      await (delete(
        posCarts,
      )..where((PosCarts tbl) => tbl.id.equals(cartId))).go();
    });
  }

  Future<void> clearPosCarts() async {
    await transaction(() async {
      await delete(posCartLines).go();
      await delete(posCarts).go();
    });
  }

  Future<void> upsertPopCart(PopCartsCompanion cart) async {
    await into(popCarts).insertOnConflictUpdate(cart);
  }

  Future<PopCart?> getPopCartById(String cartId) {
    return (select(
      popCarts,
    )..where((PopCarts tbl) => tbl.id.equals(cartId))).getSingleOrNull();
  }

  Future<void> upsertPopCartLine(PopCartLinesCompanion line) async {
    await into(popCartLines).insertOnConflictUpdate(line);
  }

  Future<List<PopCartLine>> getPopCartLines(String cartId) {
    return (select(popCartLines)
          ..where((PopCartLines tbl) => tbl.cartId.equals(cartId))
          ..orderBy(<OrderingTerm Function($PopCartLinesTable)>[
            (PopCartLines tbl) => OrderingTerm.desc(tbl.updatedAt),
          ]))
        .get();
  }

  Future<void> deletePopCartLine(String lineId) async {
    await (delete(
      popCartLines,
    )..where((PopCartLines tbl) => tbl.id.equals(lineId))).go();
  }

  Future<void> clearPopCart(String cartId) async {
    await transaction(() async {
      await (delete(
        popCartLines,
      )..where((PopCartLines tbl) => tbl.cartId.equals(cartId))).go();
      await (delete(
        popCarts,
      )..where((PopCarts tbl) => tbl.id.equals(cartId))).go();
    });
  }

  Future<void> clearPopCarts() async {
    await transaction(() async {
      await delete(popCartLines).go();
      await delete(popCarts).go();
    });
  }

  Future<void> replacePosCatalogCache({
    required String cacheKeyValue,
    required List<PosCatalogCacheEntriesCompanion> entries,
  }) async {
    await transaction(() async {
      await (delete(posCatalogCacheEntries)..where(
            (PosCatalogCacheEntries tbl) => tbl.cacheKey.equals(cacheKeyValue),
          ))
          .go();
      if (entries.isEmpty) {
        return;
      }
      await batch((Batch batch) {
        batch.insertAll(posCatalogCacheEntries, entries);
      });
    });
  }

  Future<List<PosCatalogCacheEntry>> getPosCatalogCache({
    required String cacheKeyValue,
    required int limit,
  }) {
    return (select(posCatalogCacheEntries)
          ..where(
            (PosCatalogCacheEntries tbl) => tbl.cacheKey.equals(cacheKeyValue),
          )
          ..orderBy(<OrderingTerm Function($PosCatalogCacheEntriesTable)>[
            (PosCatalogCacheEntries tbl) => OrderingTerm.asc(tbl.sortOrder),
          ])
          ..limit(limit))
        .get();
  }
}

final localDatabaseProvider = Provider<LocalDatabase>((ref) {
  final LocalDatabase db = LocalDatabase();
  ref.onDispose(db.close);
  return db;
});
