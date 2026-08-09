import 'package:flutter_test/flutter_test.dart';

import 'package:erpnext_mobile/core/storage/local_database.dart';
import 'package:erpnext_mobile/features/pos/data/datasources/pos_local_ds.dart';
import 'package:erpnext_mobile/features/pos/domain/entities/pos_cart_models.dart';
import 'package:erpnext_mobile/features/pos/presentation/controllers/pos_cart_controller.dart';
import 'package:erpnext_mobile/features/pos/presentation/controllers/pos_checkout_draft_controller.dart';

import '../../../../test_helpers/pos_test_fixtures.dart';

void main() {
  late LocalDatabase database;
  late PosLocalDataSource dataSource;
  late PosCheckoutDraftController checkoutDraftController;
  late PosCartController cartController;

  Future<void> createControllers({String userKey = testPosUserKey}) async {
    checkoutDraftController = PosCheckoutDraftController(
      localDataSource: dataSource,
      userKey: userKey,
    );
    cartController = PosCartController(
      localDataSource: dataSource,
      checkoutDraftController: checkoutDraftController,
      userKey: userKey,
    );
    await checkoutDraftController.hydrated;
    await cartController.hydrated;
  }

  setUp(() {
    database = createTestLocalDatabase();
    dataSource = PosLocalDataSource(database: database);
  });

  tearDown(() async {
    cartController.dispose();
    checkoutDraftController.dispose();
    await database.close();
  });

  group('PosCartController', () {
    test('hydrates persisted cart entries on startup', () async {
      await dataSource.upsertOpenCartEntry(
        userKey: testPosUserKey,
        entry: buildPosCartEntry(id: 'seed-line'),
      );

      await createControllers();

      expect(cartController.state, hasLength(1));
      expect(cartController.state.single.id, 'seed-line');
    });

    test('addFromDraft creates a new line and persists it', () async {
      await createControllers();

      await cartController.addFromDraft(
        buildTestItem(),
        buildPosCartDraft(qty: 2),
      );

      expect(cartController.state, hasLength(1));
      expect(cartController.state.single.qty, 2);

      final List<PosCartEntry> persisted = await dataSource.loadOpenCartEntries(
        userKey: testPosUserKey,
      );
      expect(persisted, hasLength(1));
      expect(persisted.single.qty, 2);
      expect(persisted.single.price, 3500);
    });

    test(
      'addFromDraft merges qty when the draft matches an existing line',
      () async {
        await createControllers();

        await cartController.addFromDraft(
          buildTestItem(),
          buildPosCartDraft(qty: 2),
        );
        await cartController.addFromDraft(
          buildTestItem(),
          buildPosCartDraft(qty: 3),
        );

        expect(cartController.state, hasLength(1));
        expect(cartController.state.single.qty, 5);

        final List<PosCartEntry> persisted = await dataSource
            .loadOpenCartEntries(userKey: testPosUserKey);
        expect(persisted, hasLength(1));
        expect(persisted.single.qty, 5);
      },
    );

    test(
      'addFromDraft merges a base-rate draft into its discounted line',
      () async {
        await createControllers();
        await cartController.addFromDraft(
          buildTestItem(),
          buildPosCartDraft(qty: 2, price: 3500),
        );
        final PosCartEntry discounted = cartController.state.single.copyWith(
          price: 3430,
          originalPrice: 3500,
          discountPercentage: 2,
        );
        await cartController.replaceEntries(<PosCartEntry>[discounted]);

        await cartController.addFromDraft(
          buildTestItem(),
          buildPosCartDraft(qty: 3, price: 3500),
        );

        expect(cartController.state, hasLength(1));
        expect(cartController.state.single.qty, 5);
        expect(cartController.state.single.price, 3430);
        expect(cartController.state.single.originalPrice, 3500);

        final List<PosCartEntry> persisted = await dataSource
            .loadOpenCartEntries(userKey: testPosUserKey);
        expect(persisted, hasLength(1));
        expect(persisted.single.qty, 5);
        expect(persisted.single.price, 3500);
      },
    );

    test(
      'addFromDraft keeps separate lines when batch, serial, expiry, or price differ',
      () async {
        await createControllers();
        final item = buildTestItem(hasSerialNo: true);

        await cartController.addFromDraft(item, buildPosCartDraft());
        await cartController.addFromDraft(
          item,
          buildPosCartDraft(batchNo: 'BATCH-002'),
        );
        await cartController.addFromDraft(
          item,
          buildPosCartDraft(serialNo: 'SERIAL-001'),
        );
        await cartController.addFromDraft(
          item,
          buildPosCartDraft(expiryDate: '2029-01-01'),
        );
        await cartController.addFromDraft(item, buildPosCartDraft(price: 4200));

        expect(cartController.state, hasLength(5));
      },
    );

    test('changeQty updates persisted qty on positive delta', () async {
      await createControllers();
      await cartController.addFromDraft(
        buildTestItem(),
        buildPosCartDraft(qty: 1),
      );

      final String entryId = cartController.state.single.id;
      await cartController.changeQty(entryId, 2);

      expect(cartController.state.single.qty, 3);

      final List<PosCartEntry> persisted = await dataSource.loadOpenCartEntries(
        userKey: testPosUserKey,
      );
      expect(persisted.single.qty, 3);
    });

    test(
      'changeQty deletes the line when quantity reaches zero or below',
      () async {
        await createControllers();
        await cartController.addFromDraft(
          buildTestItem(),
          buildPosCartDraft(qty: 1),
        );

        final String entryId = cartController.state.single.id;
        await cartController.changeQty(entryId, -1);

        expect(cartController.state, isEmpty);
        expect(
          await dataSource.loadOpenCartEntries(userKey: testPosUserKey),
          isEmpty,
        );
      },
    );

    test('clear removes both in-memory state and persisted lines', () async {
      await createControllers();
      await cartController.addFromDraft(
        buildTestItem(),
        buildPosCartDraft(qty: 2),
      );

      await cartController.clear();

      expect(cartController.state, isEmpty);
      expect(
        await dataSource.loadOpenCartEntries(userKey: testPosUserKey),
        isEmpty,
      );
    });

    test('removeEntry deletes the targeted line and keeps the rest', () async {
      await createControllers();
      await cartController.addFromDraft(
        buildTestItem(id: 'ITEM-001'),
        buildPosCartDraft(batchNo: 'BATCH-001'),
      );
      await cartController.addFromDraft(
        buildTestItem(id: 'ITEM-002', itemCode: 'ITEM-002'),
        buildPosCartDraft(batchNo: 'BATCH-002'),
      );

      final String entryIdToRemove = cartController.state.first.id;
      final String entryIdToKeep = cartController.state.last.id;

      await cartController.removeEntry(entryIdToRemove);

      expect(cartController.state, hasLength(1));
      expect(cartController.state.single.id, entryIdToKeep);

      final List<PosCartEntry> persisted = await dataSource.loadOpenCartEntries(
        userKey: testPosUserKey,
      );
      expect(persisted, hasLength(1));
      expect(persisted.single.id, entryIdToKeep);
    });

    test(
      'cart mutations reset pending submit state through checkout draft controller',
      () async {
        await createControllers();
        await checkoutDraftController.markSubmitFailed('ACC-SINV-2026-0001');

        expect(
          checkoutDraftController.state.status,
          PosCheckoutStatus.submitFailed,
        );
        expect(
          checkoutDraftController.state.serverInvoiceId,
          'ACC-SINV-2026-0001',
        );

        await cartController.addFromDraft(
          buildTestItem(),
          buildPosCartDraft(qty: 1),
        );

        expect(checkoutDraftController.state.status, PosCheckoutStatus.open);
        expect(checkoutDraftController.state.serverInvoiceId, isEmpty);

        await checkoutDraftController.markCreatedNotSubmitted(
          'ACC-SINV-2026-0002',
        );
        await cartController.changeQty(cartController.state.single.id, 1);

        expect(checkoutDraftController.state.status, PosCheckoutStatus.open);
        expect(checkoutDraftController.state.serverInvoiceId, isEmpty);
      },
    );

    test(
      'cart mutations preserve return mode metadata while return cart is open',
      () async {
        await createControllers();
        await checkoutDraftController.beginReturnMode(
          returnAgainstInvoiceId: 'ACC-SINV-2026-0042',
          customer: 'Walk In',
          warehouse: 'Stores - BT',
          priceList: 'Standard Selling',
          date: '2026-04-07',
        );
        await cartController.addFromDraft(
          buildTestItem(hasBatchNo: false),
          buildPosCartDraft(batchNo: '', expiryDate: ''),
        );

        expect(
          checkoutDraftController.state.status,
          PosCheckoutStatus.returnOpen,
        );
        expect(
          checkoutDraftController.state.returnAgainstInvoiceId,
          'ACC-SINV-2026-0042',
        );

        await cartController.changeQty(cartController.state.single.id, 1);

        expect(
          checkoutDraftController.state.status,
          PosCheckoutStatus.returnOpen,
        );
        expect(
          checkoutDraftController.state.returnAgainstInvoiceId,
          'ACC-SINV-2026-0042',
        );

        final PosCheckoutDraft persisted = await dataSource.loadOpenCartDraft(
          userKey: testPosUserKey,
        );
        expect(persisted.status, PosCheckoutStatus.returnOpen);
        expect(persisted.returnAgainstInvoiceId, 'ACC-SINV-2026-0042');
      },
    );
  });
}
