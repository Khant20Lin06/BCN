import 'package:flutter_test/flutter_test.dart';

import 'package:frappe_mobile_item_app/features/reports/data/datasources/available_batch_report_remote_ds.dart';
import 'package:frappe_mobile_item_app/features/reports/domain/entities/frappe_report_filter_seed.dart';

void main() {
  group('AvailableBatchReportRemoteDataSource.normalizeCheckboxValue', () {
    test('true returns 1', () {
      expect(
        AvailableBatchReportRemoteDataSource.normalizeCheckboxValueForTesting(true),
        equals(1),
      );
    });

    test('false returns 0', () {
      expect(
        AvailableBatchReportRemoteDataSource.normalizeCheckboxValueForTesting(false),
        equals(0),
      );
    });

    test('1 (int) returns 1', () {
      expect(
        AvailableBatchReportRemoteDataSource.normalizeCheckboxValueForTesting(1),
        equals(1),
      );
    });

    test('0 (int) returns 0', () {
      expect(
        AvailableBatchReportRemoteDataSource.normalizeCheckboxValueForTesting(0),
        equals(0),
      );
    });

    test('"1" string returns 1', () {
      expect(
        AvailableBatchReportRemoteDataSource.normalizeCheckboxValueForTesting('1'),
        equals(1),
      );
    });

    test('"true" string returns 1', () {
      expect(
        AvailableBatchReportRemoteDataSource.normalizeCheckboxValueForTesting('true'),
        equals(1),
      );
    });

    test('"yes" string returns 1', () {
      expect(
        AvailableBatchReportRemoteDataSource.normalizeCheckboxValueForTesting('yes'),
        equals(1),
      );
    });

    test('"0" string returns 0', () {
      expect(
        AvailableBatchReportRemoteDataSource.normalizeCheckboxValueForTesting('0'),
        equals(0),
      );
    });

    test('null returns 0', () {
      expect(
        AvailableBatchReportRemoteDataSource.normalizeCheckboxValueForTesting(null),
        equals(0),
      );
    });

    test('empty string returns 0', () {
      expect(
        AvailableBatchReportRemoteDataSource.normalizeCheckboxValueForTesting(''),
        equals(0),
      );
    });
  });

  group('AvailableBatchReportRemoteDataSource.shouldSendFilterValue', () {
    test('null returns false', () {
      expect(
        AvailableBatchReportRemoteDataSource.shouldSendFilterValueForTesting(null),
        isFalse,
      );
    });

    test('empty string returns false', () {
      expect(
        AvailableBatchReportRemoteDataSource.shouldSendFilterValueForTesting(''),
        isFalse,
      );
    });

    test('whitespace-only string returns false', () {
      expect(
        AvailableBatchReportRemoteDataSource.shouldSendFilterValueForTesting('   '),
        isFalse,
      );
    });

    test('non-empty string returns true', () {
      expect(
        AvailableBatchReportRemoteDataSource.shouldSendFilterValueForTesting('Warehouse A'),
        isTrue,
      );
    });

    test('false (bool) returns false', () {
      expect(
        AvailableBatchReportRemoteDataSource.shouldSendFilterValueForTesting(false),
        isFalse,
      );
    });

    test('true (bool) returns true', () {
      expect(
        AvailableBatchReportRemoteDataSource.shouldSendFilterValueForTesting(true),
        isTrue,
      );
    });

    test('0 (num) returns false', () {
      expect(
        AvailableBatchReportRemoteDataSource.shouldSendFilterValueForTesting(0),
        isFalse,
      );
    });

    test('1 (num) returns true', () {
      expect(
        AvailableBatchReportRemoteDataSource.shouldSendFilterValueForTesting(1),
        isTrue,
      );
    });

    test('non-null object returns true', () {
      expect(
        AvailableBatchReportRemoteDataSource.shouldSendFilterValueForTesting(<String>[]),
        isTrue,
      );
    });
  });

  group('FrappeReportFilterSeed — Available Batch show flags', () {
    test('seed with all 8 filters enabled has correct show flags', () {
      const FrappeReportFilterSeed seed = FrappeReportFilterSeed(
        companyOptions: <String>['Acme'],
        showCompany: true,
        showDate: true,
        showItem: true,
        showWarehouse: true,
        showWarehouseType: true,
        showBatchNo: true,
        showIncludeExpiredBatches: true,
        showShowItemName: true,
      );

      expect(seed.showCompany, isTrue);
      expect(seed.showDate, isTrue);
      expect(seed.showItem, isTrue);
      expect(seed.showWarehouse, isTrue);
      expect(seed.showWarehouseType, isTrue);
      expect(seed.showBatchNo, isTrue);
      expect(seed.showIncludeExpiredBatches, isTrue);
      expect(seed.showShowItemName, isTrue);
    });

    test('default checkbox values are false', () {
      const FrappeReportFilterSeed seed = FrappeReportFilterSeed(
        companyOptions: <String>[],
      );
      expect(seed.defaultIncludeExpiredBatches, isFalse);
      expect(seed.defaultShowItemName, isFalse);
    });

    test('remembered include_expired_batches=true is reflected in seed default', () {
      const FrappeReportFilterSeed seed = FrappeReportFilterSeed(
        companyOptions: <String>[],
        defaultIncludeExpiredBatches: true,
        defaultShowItemName: true,
      );
      expect(seed.defaultIncludeExpiredBatches, isTrue);
      expect(seed.defaultShowItemName, isTrue);
    });

    test('seed option lists are populated correctly', () {
      const FrappeReportFilterSeed seed = FrappeReportFilterSeed(
        companyOptions: <String>['Acme', 'Global'],
        itemOptions: <String>['ITEM-001', 'ITEM-002'],
        warehouseOptions: <String>['WH-Main', 'WH-Store'],
        warehouseTypeOptions: <String>['Transit', 'Stores'],
        batchNoOptions: <String>['BATCH-001'],
      );

      expect(seed.companyOptions, equals(<String>['Acme', 'Global']));
      expect(seed.itemOptions, equals(<String>['ITEM-001', 'ITEM-002']));
      expect(seed.warehouseOptions, equals(<String>['WH-Main', 'WH-Store']));
      expect(seed.warehouseTypeOptions, equals(<String>['Transit', 'Stores']));
      expect(seed.batchNoOptions, equals(<String>['BATCH-001']));
    });

    test('seed default item/warehouse/warehouseType/batchNo are nullable', () {
      const FrappeReportFilterSeed seed = FrappeReportFilterSeed(
        companyOptions: <String>[],
        defaultItem: 'ITEM-001',
        defaultWarehouse: 'WH-Main',
        defaultWarehouseType: 'Stores',
        defaultBatchNo: 'BATCH-A',
      );
      expect(seed.defaultItem, equals('ITEM-001'));
      expect(seed.defaultWarehouse, equals('WH-Main'));
      expect(seed.defaultWarehouseType, equals('Stores'));
      expect(seed.defaultBatchNo, equals('BATCH-A'));
    });

    test('seed with no options has empty lists by default', () {
      const FrappeReportFilterSeed seed = FrappeReportFilterSeed(
        companyOptions: <String>[],
      );
      expect(seed.itemOptions, isEmpty);
      expect(seed.warehouseOptions, isEmpty);
      expect(seed.warehouseTypeOptions, isEmpty);
      expect(seed.batchNoOptions, isEmpty);
    });
  });
}
