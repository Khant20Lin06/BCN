import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:frappe_mobile_item_app/app/theme/app_theme.dart';
import 'package:frappe_mobile_item_app/features/auth/presentation/widgets/auth_screen_shell.dart';
import 'package:frappe_mobile_item_app/l10n/app_localizations.dart';

void main() {
  testWidgets('AuthPillInput shows clear icon on hover and clears filled text', (
    WidgetTester tester,
  ) async {
    final TextEditingController controller = TextEditingController(
      text: 'cashier@example.com',
    );

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.light(),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              child: AuthPillInput(
                controller: controller,
                hintText: 'Email Address',
                prefixIcon: Icons.mail_outline_rounded,
              ),
            ),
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
    await mouse.moveTo(tester.getCenter(find.byType(TextFormField)));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Clear'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear'));
    await tester.pumpAndSettle();

    expect(controller.text, isEmpty);
  });
}
