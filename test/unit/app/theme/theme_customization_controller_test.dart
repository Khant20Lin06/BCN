import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:frappe_mobile_item_app/app/theme/theme_customization.dart';
import 'package:frappe_mobile_item_app/app/theme/theme_customization_controller.dart';
import 'package:frappe_mobile_item_app/core/storage/secure_storage_service.dart';

class _MockSecureStorageService extends Mock implements SecureStorageService {}

class _FakeThemeCustomization extends Fake implements ThemeCustomization {}

void main() {
  late _MockSecureStorageService storage;

  setUpAll(() {
    registerFallbackValue(_FakeThemeCustomization());
  });

  setUp(() {
    storage = _MockSecureStorageService();
  });

  group('ThemeCustomizationController', () {
    test('loads saved customization on startup', () async {
      final ThemeCustomization saved = ThemeCustomization.defaults().copyWith(
        primaryHex: '#214E88',
      );
      when(() => storage.getThemeCustomization()).thenAnswer((_) async => saved);

      final ThemeCustomizationController controller = ThemeCustomizationController(storage);
      addTearDown(controller.dispose);

      await Future<void>.delayed(Duration.zero);

      expect(controller.state.primaryHex, '#214E88');
    });

    test('selectColor updates selected color, merges palette, and persists', () async {
      when(() => storage.getThemeCustomization()).thenAnswer((_) async => null);
      when(() => storage.saveThemeCustomization(any())).thenAnswer((_) async {});

      final ThemeCustomizationController controller = ThemeCustomizationController(storage);
      addTearDown(controller.dispose);

      await controller.selectColor(ThemeColorSection.primary, '#445566');

      expect(controller.state.primaryHex, '#445566');
      expect(
        controller.state.colorsFor(ThemeColorSection.primary),
        contains('#445566'),
      );
      verify(() => storage.saveThemeCustomization(any())).called(1);
    });

    test('removeCustomColor falls back when removing the selected non-default color', () async {
      when(() => storage.getThemeCustomization()).thenAnswer((_) async => null);
      when(() => storage.saveThemeCustomization(any())).thenAnswer((_) async {});

      final ThemeCustomizationController controller = ThemeCustomizationController(storage);
      addTearDown(controller.dispose);

      await controller.addCustomColor(ThemeColorSection.button, '#556677');
      expect(controller.state.buttonHex, '#556677');

      await controller.removeCustomColor(ThemeColorSection.button, '#556677');

      expect(
        controller.state.buttonHex,
        ThemeCustomization.defaults().buttonHex,
      );
    });

    test('invalid hex is ignored and does not persist', () async {
      when(() => storage.getThemeCustomization()).thenAnswer((_) async => null);

      final ThemeCustomizationController controller = ThemeCustomizationController(storage);
      addTearDown(controller.dispose);

      final String initialHex = controller.state.primaryHex;
      await controller.selectColor(ThemeColorSection.primary, 'not-a-hex');

      expect(controller.state.primaryHex, initialHex);
      verifyNever(() => storage.saveThemeCustomization(any()));
    });
  });
}
