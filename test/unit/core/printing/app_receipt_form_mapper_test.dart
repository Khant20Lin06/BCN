import 'package:flutter_test/flutter_test.dart';

import 'package:frappe_mobile_item_app/core/printing/app_receipt_form_input.dart';
import 'package:frappe_mobile_item_app/core/printing/app_receipt_form_mapper.dart';

void main() {
  group('AppReceiptFormMapper', () {
    test('maps form input into a normalized receipt document', () {
      const AppReceiptFormInput input = AppReceiptFormInput(
        title: '  BCN Trading  ',
        subtitle: '  POS Receipt  ',
        metadata: <AppReceiptFormMetaInput>[
          AppReceiptFormMetaInput(label: ' Invoice ', value: ' INV-001 '),
          AppReceiptFormMetaInput(label: ' ', value: 'ignored'),
        ],
        items: <AppReceiptFormItemInput>[
          AppReceiptFormItemInput(
            title: '  Cola  ',
            quantityLabel: '  Qty 1  ',
            amountLabel: '  MMK 1,500  ',
            subtitle: '  Cold drink  ',
            detailLines: <String>['  Bottle  ', ' ', '  Shelf A  '],
          ),
          AppReceiptFormItemInput(
            title: '',
            quantityLabel: 'Qty 1',
            amountLabel: 'MMK 100',
          ),
        ],
        totals: <AppReceiptFormTotalInput>[
          AppReceiptFormTotalInput(label: ' Total ', value: ' MMK 1,500 '),
          AppReceiptFormTotalInput(label: '', value: 'ignored'),
        ],
        footerLines: <String>['  Thank you  ', ' ', '  Visit again  '],
      );

      const AppReceiptFormMapper mapper = AppReceiptFormMapper();
      final receipt = mapper.map(input);

      expect(receipt.title, 'BCN Trading');
      expect(receipt.subtitle, 'POS Receipt');
      expect(receipt.metadata, hasLength(1));
      expect(receipt.metadata.first.label, 'Invoice');
      expect(receipt.metadata.first.value, 'INV-001');
      expect(receipt.items, hasLength(1));
      expect(receipt.items.first.title, 'Cola');
      expect(receipt.items.first.quantityLabel, 'Qty 1');
      expect(receipt.items.first.amountLabel, 'MMK 1,500');
      expect(receipt.items.first.subtitle, 'Cold drink');
      expect(receipt.items.first.detailLines, <String>['Bottle', 'Shelf A']);
      expect(receipt.totals, hasLength(1));
      expect(receipt.totals.first.label, 'Total');
      expect(receipt.totals.first.value, 'MMK 1,500');
      expect(receipt.footerLines, <String>['Thank you', 'Visit again']);
    });

    test('keeps emphasize flag on total rows', () {
      const AppReceiptFormInput input = AppReceiptFormInput(
        title: 'Receipt',
        totals: <AppReceiptFormTotalInput>[
          AppReceiptFormTotalInput(
            label: 'Grand Total',
            value: 'MMK 5,000',
            emphasize: true,
          ),
        ],
      );

      const AppReceiptFormMapper mapper = AppReceiptFormMapper();
      final receipt = mapper.map(input);

      expect(receipt.totals.single.emphasize, isTrue);
    });
  });
}
