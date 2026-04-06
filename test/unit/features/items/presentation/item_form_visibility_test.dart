import 'package:flutter_test/flutter_test.dart';
import 'package:frappe_mobile_item_app/features/items/presentation/utils/item_form_visibility.dart';

void main() {
  group('shouldShowOpeningStockField', () {
    test('shows opening stock only when maintain stock is enabled without tracking', () {
      expect(
        shouldShowOpeningStockField(
          maintainStock: true,
          hasBatchNo: false,
          hasSerialNo: false,
          hasExpiryDate: false,
        ),
        isTrue,
      );
    });

    test('hides opening stock when batch tracking is enabled', () {
      expect(
        shouldShowOpeningStockField(
          maintainStock: true,
          hasBatchNo: true,
          hasSerialNo: false,
          hasExpiryDate: false,
        ),
        isFalse,
      );
    });

    test('hides opening stock when serial tracking is enabled', () {
      expect(
        shouldShowOpeningStockField(
          maintainStock: true,
          hasBatchNo: false,
          hasSerialNo: true,
          hasExpiryDate: false,
        ),
        isFalse,
      );
    });

    test('hides opening stock when expiry tracking is enabled', () {
      expect(
        shouldShowOpeningStockField(
          maintainStock: true,
          hasBatchNo: false,
          hasSerialNo: false,
          hasExpiryDate: true,
        ),
        isFalse,
      );
    });

    test('hides opening stock when maintain stock is disabled', () {
      expect(
        shouldShowOpeningStockField(
          maintainStock: false,
          hasBatchNo: false,
          hasSerialNo: false,
          hasExpiryDate: false,
        ),
        isFalse,
      );
    });
  });
}
