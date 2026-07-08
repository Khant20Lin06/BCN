import 'package:flutter_test/flutter_test.dart';

import 'package:frappe_mobile_item_app/features/reports/presentation/pages/frappe_report_page.dart';

void main() {
  group('FrappeReportPage.filterFieldToApiKey', () {
    // BCN Sales Summary V2 script uses filters.group_by for all field values
    // (item_code, item_group, brand, customer, customer_group), so every known
    // field maps to the same 'group_by' API key.
    test('"Item Code" maps to group_by', () {
      expect(
        FrappeReportPage.filterFieldToApiKey('Item Code'),
        equals('group_by'),
      );
    });

    test('"Item Group" maps to group_by', () {
      expect(
        FrappeReportPage.filterFieldToApiKey('Item Group'),
        equals('group_by'),
      );
    });

    test('"Brand" maps to group_by', () {
      expect(
        FrappeReportPage.filterFieldToApiKey('Brand'),
        equals('group_by'),
      );
    });

    test('"Customer" maps to group_by', () {
      expect(
        FrappeReportPage.filterFieldToApiKey('Customer'),
        equals('group_by'),
      );
    });

    test('"Customer Group" maps to group_by', () {
      expect(
        FrappeReportPage.filterFieldToApiKey('Customer Group'),
        equals('group_by'),
      );
    });

    test('unknown field returns null', () {
      expect(
        FrappeReportPage.filterFieldToApiKey('Unknown'),
        isNull,
      );
    });

    test('empty string returns null', () {
      expect(
        FrappeReportPage.filterFieldToApiKey(''),
        isNull,
      );
    });

    test('lowercase "item code" does not match (case-sensitive)', () {
      expect(
        FrappeReportPage.filterFieldToApiKey('item code'),
        isNull,
      );
    });

    test('all five known fields map to group_by', () {
      final List<String?> keys = <String?>[
        FrappeReportPage.filterFieldToApiKey('Item Code'),
        FrappeReportPage.filterFieldToApiKey('Item Group'),
        FrappeReportPage.filterFieldToApiKey('Brand'),
        FrappeReportPage.filterFieldToApiKey('Customer'),
        FrappeReportPage.filterFieldToApiKey('Customer Group'),
      ];
      expect(
        keys.every((String? k) => k == 'group_by'),
        isTrue,
        reason: 'All V2 field values are passed to server as group_by',
      );
    });
  });
}
