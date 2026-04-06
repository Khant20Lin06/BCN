import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frappe_mobile_item_app/core/widgets/app_form_components.dart';

void main() {
  group('App form components clear affordance', () {
    testWidgets(
      'AppSearchableMenuField shows clear icon when populated and clears value',
      (WidgetTester tester) async {
        final TextEditingController controller =
            TextEditingController(text: 'Customer A');
        String? selectedValue = 'Customer A';

        await tester.pumpWidget(
          _buildHarness(
            child: AppSearchableMenuField(
              controller: controller,
              hintText: 'Customer',
              options: const <String>['Customer A', 'Customer B'],
              onSelected: (String? value) {
                selectedValue = value;
              },
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.byTooltip('Clear'), findsOneWidget);

        await tester.tap(find.byTooltip('Clear'));
        await tester.pumpAndSettle();

        expect(controller.text, isEmpty);
        expect(selectedValue, isNull);
      },
    );

    testWidgets(
      'AppSearchableValueField shows clear icon when populated and clears value',
      (WidgetTester tester) async {
        String? selectedValue = 'cust-1';

        await tester.pumpWidget(
          _buildHarness(
            child: StatefulBuilder(
              builder: (BuildContext context, void Function(VoidCallback) setState) {
                return AppSearchableValueField(
                  value: selectedValue,
                  displayText: selectedValue == null ? '' : 'Customer A',
                  hintText: 'Customer',
                  entries: const <AppMenuEntry>[
                    AppMenuEntry(value: 'cust-1', label: 'Customer A'),
                    AppMenuEntry(value: 'cust-2', label: 'Customer B'),
                  ],
                  onSelected: (String? value) {
                    setState(() {
                      selectedValue = value;
                    });
                  },
                );
              },
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.byTooltip('Clear'), findsOneWidget);

        await tester.tap(find.byTooltip('Clear'));
        await tester.pumpAndSettle();

        expect(selectedValue, isNull);
        expect(find.text('Customer A'), findsNothing);
      },
    );

    testWidgets(
      'AppRemoteSearchValueField shows clear icon when populated and clears value',
      (WidgetTester tester) async {
        AppMenuEntry? selected = const AppMenuEntry(
          value: 'cust-1',
          label: 'Customer A',
        );

        await tester.pumpWidget(
          _buildHarness(
            child: StatefulBuilder(
              builder: (BuildContext context, void Function(VoidCallback) setState) {
                return AppRemoteSearchValueField(
                  value: selected?.value,
                  displayText: selected?.label ?? '',
                  hintText: 'Customer',
                  search: (_) async => const <AppMenuEntry>[
                    AppMenuEntry(value: 'cust-1', label: 'Customer A'),
                  ],
                  onSelected: (AppMenuEntry? value) {
                    setState(() {
                      selected = value;
                    });
                  },
                );
              },
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.byTooltip('Clear'), findsOneWidget);

        await tester.tap(find.byTooltip('Clear'));
        await tester.pumpAndSettle();

        expect(selected, isNull);
        expect(find.text('Customer'), findsWidgets);
      },
    );
  });
}

Widget _buildHarness({required Widget child}) {
  return MaterialApp(
    theme: ThemeData(useMaterial3: true),
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: 320,
          child: Material(
            child: child,
          ),
        ),
      ),
    ),
  );
}
