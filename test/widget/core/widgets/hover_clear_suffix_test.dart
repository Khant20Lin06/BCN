import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:frappe_mobile_item_app/core/widgets/hover_clear_suffix.dart';

void main() {
  testWidgets(
    'text fields show clear icon when populated and clear immediately',
    (WidgetTester tester) async {
      final TextEditingController controller = TextEditingController(
        text: 'Walk In',
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppHoverClearTextField(
              controller: controller,
            ),
          ),
        ),
      );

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
    },
  );

  testWidgets(
    'numeric form fields default to right alignment',
    (WidgetTester tester) async {
      final TextEditingController controller = TextEditingController(
        text: '1234.56',
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppHoverClearTextFormField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
          ),
        ),
      );

      final EditableText field = tester.widget<EditableText>(
        find.byType(EditableText).first,
      );
      expect(field.textAlign, TextAlign.right);
    },
  );

  testWidgets(
    'explicit text alignment is preserved for numeric form fields',
    (WidgetTester tester) async {
      final TextEditingController controller = TextEditingController(text: '7');
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppHoverClearTextFormField(
              controller: controller,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );

      final EditableText field = tester.widget<EditableText>(
        find.byType(EditableText).first,
      );
      expect(field.textAlign, TextAlign.center);
    },
  );
}
