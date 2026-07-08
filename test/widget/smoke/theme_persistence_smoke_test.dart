import 'package:flutter/material.dart';
import 'package:frappe_mobile_item_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:frappe_mobile_item_app/app/theme/theme_customization.dart';
import 'package:frappe_mobile_item_app/app/theme/theme_customization_controller.dart';
import 'package:frappe_mobile_item_app/core/feedback/app_message_overlay.dart';
import 'package:frappe_mobile_item_app/core/storage/secure_storage_service.dart';
import 'package:frappe_mobile_item_app/features/shell/presentation/pages/theme_customization_page.dart';

class _MemorySecureStorageService extends SecureStorageService {
  _MemorySecureStorageService() : super(const FlutterSecureStorage());

  ThemeCustomization? _themeCustomization;

  @override
  Future<void> saveThemeCustomization(ThemeCustomization customization) async {
    _themeCustomization = customization;
  }

  @override
  Future<ThemeCustomization?> getThemeCustomization() async => _themeCustomization;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MemorySecureStorageService storageService;

  setUp(() {
    storageService = _MemorySecureStorageService();
  });

  testWidgets('theme selection persists after app-style restart', (
    WidgetTester tester,
  ) async {
    ProviderContainer firstContainer = ProviderContainer(
      overrides: <Override>[
        secureStorageServiceProvider.overrideWithValue(storageService),
      ],
    );
    addTearDown(firstContainer.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: firstContainer,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Stack(
              children: <Widget>[
                ThemeCustomizationPage(),
                AppMessageOverlay(),
              ],
            ),
          ),
        ),
      ),
    );

    await _pumpUntilVisible(tester, find.text('Theme'));

    await firstContainer
        .read(themeCustomizationControllerProvider.notifier)
        .selectColor(ThemeColorSection.button, '#214E88');
    await tester.pumpAndSettle();

    expect(
      firstContainer.read(themeCustomizationControllerProvider).buttonHex,
      '#214E88',
    );

    final ThemeCustomization? persisted = await storageService
        .getThemeCustomization();
    expect(persisted?.buttonHex, '#214E88');

    final ProviderContainer secondContainer = ProviderContainer(
      overrides: <Override>[
        secureStorageServiceProvider.overrideWithValue(storageService),
      ],
    );
    addTearDown(secondContainer.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: secondContainer,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Stack(
              children: <Widget>[
                ThemeCustomizationPage(),
                AppMessageOverlay(),
              ],
            ),
          ),
        ),
      ),
    );

    await _pumpUntilVisible(tester, find.text('Theme'));
    await tester.pumpAndSettle();

    expect(
      secondContainer.read(themeCustomizationControllerProvider).buttonHex,
      '#214E88',
    );
  });
}

Future<void> _pumpUntilVisible(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 10),
}) async {
  final DateTime deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) {
      return;
    }
  }
  fail('Timed out waiting for ${finder.describeMatch(Plurality.many)}.');
}
