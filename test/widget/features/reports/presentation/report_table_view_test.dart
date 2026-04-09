import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:frappe_mobile_item_app/app/theme/app_theme.dart';
import 'package:frappe_mobile_item_app/features/reports/domain/entities/frappe_report_result.dart';
import 'package:frappe_mobile_item_app/features/reports/presentation/widgets/report_table_view.dart';

void main() {
  Widget buildHarness(Widget child) {
    return MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: SizedBox(height: 320, child: child)),
    );
  }

  testWidgets('renders headers, rows, and footer content', (WidgetTester tester) async {
    const List<FrappeReportColumn> columns = <FrappeReportColumn>[
      FrappeReportColumn(label: 'Item', fieldname: 'item_code'),
      FrappeReportColumn(label: 'Balance Qty', fieldname: 'balance_qty'),
      FrappeReportColumn(label: 'Price', fieldname: 'price_list_rate'),
    ];

    final List<List<dynamic>> rows = <List<dynamic>>[
      <dynamic>['ITEM-001', 95, 2200],
      <dynamic>['ITEM-002', 12, 1750],
    ];

    await tester.pumpWidget(
      buildHarness(
        ReportTableView(
          columns: columns,
          rows: rows,
          formatValue: (dynamic value) => value?.toString() ?? '-',
          footer: const Padding(
            padding: EdgeInsets.all(12),
            child: Text('Loading more...'),
          ),
        ),
      ),
    );

    expect(find.text('Item'), findsOneWidget);
    expect(find.text('Balance Qty'), findsOneWidget);
    expect(find.text('Price'), findsOneWidget);
    expect(find.text('ITEM-001'), findsOneWidget);
    expect(find.text('ITEM-002'), findsOneWidget);
    expect(find.text('Loading more...'), findsOneWidget);
  });

  testWidgets('supports narrow screens without overflow exceptions', (WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const List<FrappeReportColumn> columns = <FrappeReportColumn>[
      FrappeReportColumn(label: 'Very Long Header One', fieldname: 'a'),
      FrappeReportColumn(label: 'Very Long Header Two', fieldname: 'b'),
      FrappeReportColumn(label: 'Very Long Header Three', fieldname: 'c'),
      FrappeReportColumn(label: 'Very Long Header Four', fieldname: 'd'),
    ];

    final List<List<dynamic>> rows = <List<dynamic>>[
      <dynamic>['Alpha', 5, 17500, '2026-03-28'],
    ];

    await tester.pumpWidget(
      buildHarness(
        ReportTableView(
          columns: columns,
          rows: rows,
          formatValue: (dynamic value) => value?.toString() ?? '-',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Alpha'), findsOneWidget);
  });

  testWidgets('uses column-aware cell formatter when provided', (
    WidgetTester tester,
  ) async {
    const List<FrappeReportColumn> columns = <FrappeReportColumn>[
      FrappeReportColumn(
        label: 'Posting Date',
        fieldname: 'posting_date',
        fieldtype: 'Date',
      ),
    ];

    final List<List<dynamic>> rows = <List<dynamic>>[
      <dynamic>['2026-04-09'],
    ];

    await tester.pumpWidget(
      buildHarness(
        ReportTableView(
          columns: columns,
          rows: rows,
          formatValue: (dynamic value) => 'raw:${value ?? '-'}',
          formatCell: (FrappeReportColumn column, dynamic value) =>
              'cell:${value ?? '-'}',
        ),
      ),
    );

    expect(find.text('cell:2026-04-09'), findsOneWidget);
    expect(find.text('raw:2026-04-09'), findsNothing);
  });
}
