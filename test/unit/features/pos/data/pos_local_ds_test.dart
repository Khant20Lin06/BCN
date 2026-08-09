import 'package:flutter_test/flutter_test.dart';

import 'package:erpnext_mobile/core/storage/local_database.dart';
import 'package:erpnext_mobile/features/pos/data/datasources/pos_local_ds.dart';
import 'package:erpnext_mobile/features/pos/domain/entities/pos_cart_models.dart';

import '../../../../test_helpers/pos_test_fixtures.dart';

void main() {
  late LocalDatabase database;
  late PosLocalDataSource dataSource;

  setUp(() {
    database = createTestLocalDatabase();
    dataSource = PosLocalDataSource(database: database);
  });

  tearDown(() async {
    await database.close();
  });

  group('PosLocalDataSource', () {
    test('returns empty entries for blank and empty carts', () async {
      expect(await dataSource.loadOpenCartEntries(userKey: '   '), isEmpty);
      expect(
        await dataSource.loadOpenCartEntries(userKey: testPosUserKey),
        isEmpty,
      );
    });

    test(
      'upsert and load entries round-trip preserves cart line fields',
      () async {
        final entry = buildPosCartEntry(
          id: 'line-1',
          item: buildTestItem(
            id: 'ITEM-777',
            itemCode: 'IT-677',
            itemName: 'Wireless mouse',
            itemGroup: 'Products',
            stockUom: 'Nos',
            hasBatchNo: true,
            hasSerialNo: true,
            standardRate: 2200,
          ),
          uom: 'Card',
          conversionFactor: 12,
          batchNo: 'BATCH-001',
          serialNo: 'SERIAL-001',
          expiryDate: '2028-03-23',
          qty: 5,
          price: 3500,
        );

        await dataSource.upsertOpenCartEntry(
          userKey: '  Open::User  ',
          entry: entry,
        );

        final List<PosCartEntry> loaded = await dataSource.loadOpenCartEntries(
          userKey: 'open::user',
        );

        expect(loaded, hasLength(1));
        final PosCartEntry result = loaded.single;
        expect(result.id, 'line-1');
        expect(result.item.id, 'ITEM-777');
        expect(result.item.itemCode, 'IT-677');
        expect(result.item.itemName, 'Wireless mouse');
        expect(result.item.itemGroup, 'Products');
        expect(result.item.stockUom, 'Nos');
        expect(result.item.hasBatchNo, isTrue);
        expect(result.item.hasSerialNo, isTrue);
        expect(result.item.standardRate, 2200);
        expect(result.uom, 'Card');
        expect(result.conversionFactor, 12);
        expect(result.batchNo, 'BATCH-001');
        expect(result.serialNo, 'SERIAL-001');
        expect(result.expiryDate, '2028-03-23');
        expect(result.qty, 5);
        expect(result.price, 3500);
        expect(result.total, 17500);
      },
    );

    test(
      'persists a discounted line at its base rate to avoid compounding',
      () async {
        await dataSource.upsertOpenCartEntry(
          userKey: testPosUserKey,
          entry: buildPosCartEntry(
            qty: 14,
            price: 1518.3924,
            originalPrice: 1549.38,
            discountPercentage: 2,
          ),
        );

        final PosCartEntry loaded = (await dataSource.loadOpenCartEntries(
          userKey: testPosUserKey,
        )).single;

        expect(loaded.price, 1549.38);
        expect(loaded.originalPrice, isNull);
        expect(loaded.discountPercentage, isNull);
        expect(loaded.hasDiscount, isFalse);
      },
    );

    test(
      'checkout info, payment draft, and submission state merge into same cart row',
      () async {
        const String userKey = testPosUserKey;

        await dataSource.saveCheckoutInfo(
          userKey: userKey,
          draft: buildCheckoutDraft(
            customer: 'CUST-0001',
            warehouse: 'Stores - BT',
            priceList: 'Retail Selling',
            campaign: '  Way Retail  ',
            email: 'customer@example.com',
            phoneNumber: '09-123456789',
            date: '2026-03-28',
          ),
        );
        await dataSource.savePaymentDraft(
          userKey: userKey,
          draft: buildCheckoutDraft(
            customer: 'CUST-0001',
            warehouse: 'Stores - BT',
            date: '2026-03-28',
            paymentMode: 'Cash',
            taxAmount: 500,
          ),
        );
        await dataSource.saveSubmissionState(
          userKey: userKey,
          draft: buildCheckoutDraft(
            customer: 'CUST-0001',
            warehouse: 'Stores - BT',
            date: '2026-03-28',
            paymentMode: 'Cash',
            taxAmount: 500,
            status: PosCheckoutStatus.createdNotSubmitted,
            serverInvoiceId: 'ACC-SINV-2026-0001',
          ),
        );

        PosCheckoutDraft loaded = await dataSource.loadOpenCartDraft(
          userKey: userKey,
        );
        expect(loaded.customer, 'CUST-0001');
        expect(loaded.warehouse, 'Stores - BT');
        expect(loaded.priceList, 'Retail Selling');
        expect(loaded.campaign, 'Way Retail');
        expect(loaded.email, 'customer@example.com');
        expect(loaded.phoneNumber, '09-123456789');
        expect(loaded.date, '2026-03-28');
        expect(loaded.paymentMode, 'Cash');
        expect(loaded.taxAmount, 500);
        expect(loaded.status, PosCheckoutStatus.createdNotSubmitted);
        expect(loaded.serverInvoiceId, 'ACC-SINV-2026-0001');

        await dataSource.saveSubmissionState(
          userKey: userKey,
          draft: loaded.copyWith(status: PosCheckoutStatus.submitFailed),
        );

        loaded = await dataSource.loadOpenCartDraft(userKey: userKey);
        expect(loaded.customer, 'CUST-0001');
        expect(loaded.priceList, 'Retail Selling');
        expect(loaded.campaign, 'Way Retail');
        expect(loaded.paymentMode, 'Cash');
        expect(loaded.status, PosCheckoutStatus.submitFailed);

        await dataSource.saveSubmissionState(
          userKey: userKey,
          draft: loaded.copyWith(
            status: PosCheckoutStatus.open,
            serverInvoiceId: '',
          ),
        );

        loaded = await dataSource.loadOpenCartDraft(userKey: userKey);
        expect(loaded.customer, 'CUST-0001');
        expect(loaded.campaign, 'Way Retail');
        expect(loaded.email, 'customer@example.com');
        expect(loaded.paymentMode, 'Cash');
        expect(loaded.status, PosCheckoutStatus.open);
        expect(loaded.serverInvoiceId, isEmpty);
      },
    );

    test(
      'return_open submission state round-trip preserves return source invoice',
      () async {
        const String userKey = testPosUserKey;

        await dataSource.saveCheckoutInfo(
          userKey: userKey,
          draft: buildCheckoutDraft(
            customer: 'Walk In',
            warehouse: 'Stores - BT',
            returnAgainstInvoiceId: 'ACC-SINV-2026-0009',
            status: PosCheckoutStatus.returnOpen,
          ),
        );
        await dataSource.saveSubmissionState(
          userKey: userKey,
          draft: buildCheckoutDraft(
            customer: 'Walk In',
            warehouse: 'Stores - BT',
            returnAgainstInvoiceId: 'ACC-SINV-2026-0009',
            status: PosCheckoutStatus.returnOpen,
          ),
        );

        final PosCheckoutDraft loaded = await dataSource.loadOpenCartDraft(
          userKey: userKey,
        );
        expect(loaded.status, PosCheckoutStatus.returnOpen);
        expect(loaded.returnAgainstInvoiceId, 'ACC-SINV-2026-0009');
        expect(loaded.serverInvoiceId, isEmpty);
        expect(loaded.isReturnMode, isTrue);
      },
    );

    test('deleteOpenCartEntry removes only the targeted line', () async {
      await dataSource.upsertOpenCartEntry(
        userKey: testPosUserKey,
        entry: buildPosCartEntry(id: 'line-1'),
      );
      await dataSource.upsertOpenCartEntry(
        userKey: testPosUserKey,
        entry: buildPosCartEntry(
          id: 'line-2',
          item: buildTestItem(id: 'ITEM-002', itemCode: 'ITEM-002'),
          batchNo: 'BATCH-002',
        ),
      );

      await dataSource.deleteOpenCartEntry(
        userKey: testPosUserKey,
        entryId: 'line-1',
      );

      final List<PosCartEntry> loaded = await dataSource.loadOpenCartEntries(
        userKey: testPosUserKey,
      );
      expect(loaded, hasLength(1));
      expect(loaded.single.id, 'line-2');
    });

    test('clearOpenCart removes both cart header and cart lines', () async {
      await dataSource.upsertOpenCartEntry(
        userKey: testPosUserKey,
        entry: buildPosCartEntry(id: 'line-1'),
      );
      await dataSource.saveCheckoutInfo(
        userKey: testPosUserKey,
        draft: buildCheckoutDraft(customer: 'Walk In'),
      );

      await dataSource.clearOpenCart(userKey: testPosUserKey);

      expect(
        await dataSource.loadOpenCartEntries(userKey: testPosUserKey),
        isEmpty,
      );

      final PosCheckoutDraft draft = await dataSource.loadOpenCartDraft(
        userKey: testPosUserKey,
      );
      expect(draft.customer, isEmpty);
      expect(draft.warehouse, isEmpty);
      expect(draft.priceList, isEmpty);
      expect(draft.campaign, isEmpty);
      expect(draft.email, isEmpty);
      expect(draft.phoneNumber, isEmpty);
      expect(draft.paymentMode, isEmpty);
      expect(draft.status, PosCheckoutStatus.open);
      expect(draft.serverInvoiceId, isEmpty);
    });
  });
}
