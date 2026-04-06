import 'package:flutter_test/flutter_test.dart';

import 'package:frappe_mobile_item_app/core/storage/local_database.dart';
import 'package:frappe_mobile_item_app/features/pop/data/datasources/pop_local_ds.dart';
import 'package:frappe_mobile_item_app/features/pop/domain/entities/pop_models.dart';
import 'package:frappe_mobile_item_app/features/pop/presentation/controllers/pop_cart_controller.dart';
import 'package:frappe_mobile_item_app/features/pop/presentation/controllers/pop_checkout_draft_controller.dart';

import '../../../../test_helpers/pos_test_fixtures.dart';

const String testPopUserKey = 'buyer@example.com';

void main() {
  late LocalDatabase database;
  late PopLocalDataSource dataSource;
  late PopCheckoutDraftController checkoutDraftController;
  late PopCartController cartController;

  Future<void> createControllers({String userKey = testPopUserKey}) async {
    checkoutDraftController = PopCheckoutDraftController(
      localDataSource: dataSource,
      userKey: userKey,
    );
    cartController = PopCartController(
      localDataSource: dataSource,
      checkoutDraftController: checkoutDraftController,
      userKey: userKey,
    );
    await checkoutDraftController.hydrated;
    await cartController.hydrated;
  }

  setUp(() {
    database = createTestLocalDatabase();
    dataSource = PopLocalDataSource(database: database);
  });

  tearDown(() async {
    cartController.dispose();
    checkoutDraftController.dispose();
    await database.close();
  });

  group('PopCartController', () {
    test('removeEntry deletes the targeted line and keeps the rest', () async {
      await createControllers();
      await cartController.addFromDraft(
        buildPopCatalogItem(id: 'ITEM-001', itemCode: 'ITEM-001'),
        buildPopCartDraft(batchNo: 'BATCH-001'),
      );
      await cartController.addFromDraft(
        buildPopCatalogItem(id: 'ITEM-002', itemCode: 'ITEM-002'),
        buildPopCartDraft(batchNo: 'BATCH-002'),
      );

      final String entryIdToRemove = cartController.state.first.id;
      final String entryIdToKeep = cartController.state.last.id;

      await cartController.removeEntry(entryIdToRemove);

      expect(cartController.state, hasLength(1));
      expect(cartController.state.single.id, entryIdToKeep);

      final List<PopCartEntry> persisted = await dataSource.loadOpenCartEntries(
        userKey: testPopUserKey,
      );
      expect(persisted, hasLength(1));
      expect(persisted.single.id, entryIdToKeep);
    });
  });
}

PopCatalogItem buildPopCatalogItem({
  String id = 'ITEM-001',
  String label = 'Green Tea',
  String itemCode = 'ITEM-001',
  String stockUom = 'Unit',
  String? currency = 'MMK',
}) {
  return PopCatalogItem(
    id: id,
    label: label,
    itemCode: itemCode,
    stockUom: stockUom,
    currency: currency,
    suggestedRate: 3500,
  );
}

PopCartDraft buildPopCartDraft({
  String uom = 'Unit',
  double conversionFactor = 1,
  String batchNo = '',
  String serialNo = '',
  String expiryDate = '',
  double qty = 1,
  double rate = 3500,
}) {
  return PopCartDraft(
    uom: uom,
    conversionFactor: conversionFactor,
    batchNo: batchNo,
    serialNo: serialNo,
    expiryDate: expiryDate,
    qty: qty,
    rate: rate,
  );
}
