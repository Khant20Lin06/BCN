import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:frappe_mobile_item_app/features/items/presentation/widgets/search_field.dart';

void main() {
  testWidgets('SearchField shows clear icon when populated and clears text', (
    WidgetTester tester,
  ) async {
    final TextEditingController controller = TextEditingController(
      text: 'paracard',
    );
    final List<String> changes = <String>[];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              child: SearchField(
                controller: controller,
                onChanged: changes.add,
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byTooltip('Clear'), findsNothing);

    final TestGesture mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.byType(TextField)));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Clear'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear'));
    await tester.pumpAndSettle();

    expect(controller.text, isEmpty);
    expect(changes, contains(''));
  });
}
