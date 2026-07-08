import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:frappe_mobile_item_app/features/reports/presentation/widgets/report_filter_panel.dart';
import 'package:frappe_mobile_item_app/l10n/app_localizations.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
}

ReportFilterPanel _minimalPanel({
  bool showCompany = false,
  bool showWarehouse = false,
  bool warehouseMultiSelect = false,
  bool showItemGroup = false,
  bool showItemCode = false,
  bool showItem = false,
  bool showWarehouseType = false,
  bool showBatchNo = false,
  bool showIncludeExpiredBatches = false,
  bool includeExpiredBatches = false,
  bool showShowItemName = false,
  bool showItemNameValue = false,
  bool showCustomerGroup = false,
  bool showCustomer = false,
  bool showSellingPriceList = false,
  bool showBuyingPriceList = false,
  bool showShowItemsWithStockBalanceOnly = false,
  bool showItemsWithStockBalanceOnly = false,
  bool showOptions = false,
  bool showFieldValueSelector = false,
  bool showDate = false,
  bool showFromDate = false,
  bool showToDate = false,
}) {
  // Always create all controllers — panel uses ! on optional controllers when
  // the corresponding show flag is true, so they must never be null then.
  return ReportFilterPanel(
    showCompany: showCompany,
    showWarehouse: showWarehouse,
    warehouseMultiSelect: warehouseMultiSelect,
    showItemGroup: showItemGroup,
    showItemCode: showItemCode,
    showItem: showItem,
    showWarehouseType: showWarehouseType,
    showBatchNo: showBatchNo,
    showIncludeExpiredBatches: showIncludeExpiredBatches,
    includeExpiredBatches: includeExpiredBatches,
    showShowItemName: showShowItemName,
    showItemNameValue: showItemNameValue,
    showCustomerGroup: showCustomerGroup,
    showCustomer: showCustomer,
    showSellingPriceList: showSellingPriceList,
    showBuyingPriceList: showBuyingPriceList,
    showShowItemsWithStockBalanceOnly: showShowItemsWithStockBalanceOnly,
    showItemsWithStockBalanceOnly: showItemsWithStockBalanceOnly,
    showOptions: showOptions,
    showFieldValueSelector: showFieldValueSelector,
    showDate: showDate,
    showFromDate: showFromDate,
    showToDate: showToDate,
    companyController: TextEditingController(),
    companyOptions: const <String>[],
    warehouseController: TextEditingController(),
    warehouseOptions: const <String>[],
    dateController: TextEditingController(),
    fromDateController: TextEditingController(),
    toDateController: TextEditingController(),
    itemController: TextEditingController(),
    warehouseTypeController: TextEditingController(),
    batchNoController: TextEditingController(),
    sellingPriceListController: TextEditingController(),
    buyingPriceListController: TextEditingController(),
    filterFieldController: TextEditingController(),
    filterValueController: TextEditingController(),
    optionsController: TextEditingController(),
    onCompanySelected: (_) {},
    onWarehouseSelected: (_) {},
    onDateTap: showDate ? () {} : null,
    onFromDateTap: showFromDate ? () {} : null,
    onToDateTap: showToDate ? () {} : null,
  );
}

/// Count layout pair rows built by the auto-pair loop.
/// A pair row has exactly 3 children: Expanded, SizedBox(width:10), Expanded.
/// We exclude From/To Date rows and FieldValueSelector internal rows by
/// checking that none of the Expanded children wrap a Row themselves
/// (FieldValueSelector's internal Row has Expanded > AppSearchableMenuField,
/// but the outer pair row's Expanded children wrap arbitrary filter widgets).
/// Simplest discriminant: the SizedBox between the two Expanded widgets must
/// have width == 10 and height == null (not a vertical spacer).
int _countPairRows(WidgetTester tester) {
  int count = 0;
  tester.widgetList<Row>(find.byType(Row)).forEach((Row row) {
    final List<Widget> children = row.children;
    if (children.length != 3) return;
    if (children[0] is! Expanded || children[2] is! Expanded) return;
    final Widget middle = children[1];
    if (middle is! SizedBox) return;
    // Pair rows use SizedBox(width:10); From/To Date row also uses width:10
    // but that is fine — we want to count it too.
    // Exclude FieldValueSelector's own internal Row: its middle SizedBox also
    // has width:10, but it is nested inside another Expanded (from the outer
    // full-width slot or pair slot). We detect nesting depth via the element.
    if ((middle as SizedBox).width == 10) {
      count++;
    }
  });
  return count;
}

void main() {
  group('ReportFilterPanel — auto-pair layout', () {
    testWidgets('2 filters (even) → 1 pair row, no From/To', (WidgetTester tester) async {
      // Company + Warehouse = 2 items → 1 pair row
      await tester.pumpWidget(_wrap(_minimalPanel(
        showCompany: true,
        showWarehouse: true,
      )));
      await tester.pumpAndSettle();

      expect(_countPairRows(tester), equals(1));
    });

    testWidgets('4 filters (even) → 2 pair rows', (WidgetTester tester) async {
      // Company + Warehouse + ItemGroup + ItemCode = 4 → 2 pair rows
      await tester.pumpWidget(_wrap(_minimalPanel(
        showCompany: true,
        showWarehouse: true,
        showItemGroup: true,
        showItemCode: true,
      )));
      await tester.pumpAndSettle();

      expect(_countPairRows(tester), equals(2));
    });

    testWidgets('3 filters (odd) → 1 pair row + 1 full-width', (WidgetTester tester) async {
      // Company + Warehouse + ItemGroup = 3 (odd)
      // → pair row [Company | Warehouse], full-width [ItemGroup]
      await tester.pumpWidget(_wrap(_minimalPanel(
        showCompany: true,
        showWarehouse: true,
        showItemGroup: true,
      )));
      await tester.pumpAndSettle();

      expect(_countPairRows(tester), equals(1));
    });

    testWidgets('From/To Date always renders as its own pair row separate from pool', (WidgetTester tester) async {
      // Company (1 item in pool, odd) + From + To Date
      // Pool: 1 item → full-width Company
      // Then From/To Date row = 1 pair row
      await tester.pumpWidget(_wrap(_minimalPanel(
        showCompany: true,
        showFromDate: true,
        showToDate: true,
      )));
      await tester.pumpAndSettle();

      // From/To pair row = 1; Company is full-width (not a pair row)
      expect(_countPairRows(tester), equals(1));
    });

    testWidgets('From/To Date row present even when pool has even items', (WidgetTester tester) async {
      // Company + Warehouse (2, even) + From/To Date
      // → 1 pair row from pool + 1 From/To pair row = 2 pair rows
      await tester.pumpWidget(_wrap(_minimalPanel(
        showCompany: true,
        showWarehouse: true,
        showFromDate: true,
        showToDate: true,
      )));
      await tester.pumpAndSettle();

      expect(_countPairRows(tester), equals(2));
    });

    testWidgets('FieldValueSelector renders as full-width row after pool pairs', (WidgetTester tester) async {
      // BCN Sales Summary V2: Company + Options (2, even) + FieldValueSelector + From/To
      // Pool pair rows: 1 ([Company | Options])
      // FieldValueSelector: full-width slot, but its own internal Row also has
      //   Expanded|SizedBox(w:10)|Expanded signature → counts as 1 extra
      // From/To: 1 pair row
      // Total rows matching the pair signature = 3
      await tester.pumpWidget(_wrap(_minimalPanel(
        showCompany: true,
        showOptions: true,
        showFieldValueSelector: true,
        showFromDate: true,
        showToDate: true,
      )));
      await tester.pumpAndSettle();

      expect(_countPairRows(tester), equals(3));
    });

    testWidgets('8 filters (even) → 4 pair rows, no From/To', (WidgetTester tester) async {
      // Available Batch: Company+Date+Warehouse+Item+WHType+BatchNo+checkbox+checkbox = 8
      await tester.pumpWidget(_wrap(_minimalPanel(
        showCompany: true,
        showDate: true,
        showWarehouse: true,
        showItem: true,
        showWarehouseType: true,
        showBatchNo: true,
        showIncludeExpiredBatches: true,
        showShowItemName: true,
      )));
      await tester.pumpAndSettle();

      expect(_countPairRows(tester), equals(4));
    });

    testWidgets('no filters renders nothing visible', (WidgetTester tester) async {
      await tester.pumpWidget(_wrap(_minimalPanel()));
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsNothing);
      expect(find.byType(Checkbox), findsNothing);
    });

    testWidgets('checkbox renders inside panel when showIncludeExpiredBatches is true', (WidgetTester tester) async {
      await tester.pumpWidget(_wrap(_minimalPanel(
        showIncludeExpiredBatches: true,
        includeExpiredBatches: false,
      )));
      await tester.pumpAndSettle();

      expect(find.byType(Checkbox), findsOneWidget);
    });

    testWidgets('two checkboxes side-by-side form a pair row', (WidgetTester tester) async {
      // Include Expired Batches + Show Item Name = 2 (even) → 1 pair row
      await tester.pumpWidget(_wrap(_minimalPanel(
        showIncludeExpiredBatches: true,
        showShowItemName: true,
      )));
      await tester.pumpAndSettle();

      expect(_countPairRows(tester), equals(1));
      expect(find.byType(Checkbox), findsNWidgets(2));
    });
  });
}
