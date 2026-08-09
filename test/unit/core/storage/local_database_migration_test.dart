import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:erpnext_mobile/core/storage/local_database.dart';

void main() {
  test(
    'v8 POS cart migration adds nullable campaign without losing data',
    () async {
      final LocalDatabase database = LocalDatabase(
        NativeDatabase.memory(
          setup: (rawDatabase) {
            rawDatabase.execute('''
            CREATE TABLE pos_carts (
              id TEXT NOT NULL PRIMARY KEY,
              user_id TEXT NOT NULL,
              company TEXT NULL,
              customer TEXT NULL,
              warehouse TEXT NULL,
              posting_date TEXT NULL,
              currency TEXT NULL,
              price_list TEXT NULL,
              email TEXT NULL,
              phone_number TEXT NULL,
              payment_mode TEXT NULL,
              tax_amount REAL NULL,
              status TEXT NOT NULL DEFAULT 'open',
              server_invoice_id TEXT NULL,
              updated_at INTEGER NOT NULL
            )
          ''');
            rawDatabase.execute(
              '''
              INSERT INTO pos_carts (
                id,
                user_id,
                customer,
                price_list,
                status,
                updated_at
              ) VALUES (?, ?, ?, ?, ?, ?)
            ''',
              <Object?>[
                'pos-cart::cashier@example.com',
                'cashier@example.com',
                'CUST-0001',
                'Way1 Price List',
                'open',
                0,
              ],
            );
            rawDatabase.userVersion = 8;
          },
        ),
      );
      addTearDown(database.close);

      final PosCart? migrated = await database.getPosCartById(
        'pos-cart::cashier@example.com',
      );

      expect(migrated, isNotNull);
      expect(migrated!.customer, 'CUST-0001');
      expect(migrated.priceList, 'Way1 Price List');
      expect(migrated.campaign, isNull);

      await database.customStatement(
        'UPDATE pos_carts SET campaign = ? WHERE id = ?',
        <Object?>['Way Retail', 'pos-cart::cashier@example.com'],
      );
      final PosCart? updated = await database.getPosCartById(
        'pos-cart::cashier@example.com',
      );
      expect(updated?.campaign, 'Way Retail');
    },
  );
}
