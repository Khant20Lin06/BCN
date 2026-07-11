import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:erpnext_mobile/core/utils/app_date_format.dart';
import 'package:erpnext_mobile/features/items/domain/entities/item_transaction_meta.dart';
import 'package:erpnext_mobile/features/items/domain/entities/item_uom_row.dart';
import 'package:erpnext_mobile/features/pop/data/datasources/pop_local_ds.dart';
import 'package:erpnext_mobile/features/pop/domain/entities/pop_models.dart';
import 'package:erpnext_mobile/features/pop/presentation/controllers/pop_cart_controller.dart';
import 'package:erpnext_mobile/features/pop/presentation/controllers/pop_checkout_draft_controller.dart';
import 'package:erpnext_mobile/features/pop/presentation/widgets/pop_add_to_cart_sheet.dart';
import 'package:erpnext_mobile/features/purchase_invoices/presentation/controllers/purchase_invoices_controller.dart';

class _MockPurchaseInvoicesController extends Mock
    implements PurchaseInvoicesController {}

class _FakePopLocalDataSource extends Fake implements PopLocalDataSource {}

void main() {
  late _MockPurchaseInvoicesController purchaseInvoicesController;
  late PopCheckoutDraftController checkoutDraftController;

  PopCartController buildCartController() {
    return PopCartController(
      localDataSource: _FakePopLocalDataSource(),
      checkoutDraftController: checkoutDraftController,
      userKey: '',
    );
  }

  Widget buildSheet(
    PopCartController cartController, {
    PopCatalogItem item = const PopCatalogItem(
      id: 'ITEM-001',
      label: 'Wireless mouse',
      itemCode: 'IT-677',
      stockUom: 'Unit',
    ),
  }) {
    return ProviderScope(
      overrides: <Override>[
        purchaseInvoicesControllerProvider.overrideWith(
          (Ref ref) => purchaseInvoicesController,
        ),
        popCartControllerProvider.overrideWith((Ref ref) => cartController),
        popCheckoutDraftProvider.overrideWith(
          (Ref ref) => checkoutDraftController,
        ),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: PopAddToCartSheet(item: item),
        ),
      ),
    );
  }

  setUp(() async {
    AppDateFormat.updateDisplayFormat('dd-mm-yyyy');
    purchaseInvoicesController = _MockPurchaseInvoicesController();
    checkoutDraftController = PopCheckoutDraftController(
      localDataSource: _FakePopLocalDataSource(),
      userKey: '',
    );
    await checkoutDraftController.saveUserInfo(
      supplier: 'Asia Co., Ltd.',
      company: 'BCN Trading',
      warehouse: 'Stores - BT',
      postingDate: '2026-04-03',
      dueDate: '2026-04-03',
      currency: 'MMK',
    );

    when(
      () => purchaseInvoicesController.fetchItemTransactionMeta('IT-677'),
    ).thenAnswer(
      (_) async => const ItemTransactionMeta(
        itemCode: 'IT-677',
        uomRows: <ItemUomRow>[
          ItemUomRow(uom: 'Unit', conversionFactor: 1),
        ],
        hasBatchNo: true,
        createNewBatch: true,
        hasSerialNo: false,
        hasExpiryDate: true,
      ),
    );
    when(
      () => purchaseInvoicesController.fetchSuggestedRate('IT-677'),
    ).thenAnswer((_) async => 3500);
    when(
      () => purchaseInvoicesController.fetchItemRateMap(
        itemCodes: any(named: 'itemCodes'),
        postingDate: any(named: 'postingDate'),
      ),
    ).thenAnswer(
      (_) async => <String, Map<String, double>>{
        'IT-677': <String, double>{'unit': 3500},
      },
    );
  });

  tearDown(() {
    AppDateFormat.reset();
  });

  testWidgets(
    'hides batch and expiry fields even when item is batch tracked',
    (WidgetTester tester) async {
      final PopCartController cartController = buildCartController();

      await tester.pumpWidget(
        buildSheet(
          cartController,
          item: const PopCatalogItem(
            id: 'ITEM-001',
            label: 'Wireless mouse',
            itemCode: 'IT-677',
            stockUom: 'Unit',
            hasBatchNo: true,
            createNewBatch: true,
            hasExpiryDate: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Batch *'), findsNothing);
      expect(find.text('Expiry Date'), findsNothing);
    },
  );

  testWidgets(
    'hides batch expiry and serial fields when item is not tracked',
    (WidgetTester tester) async {
      final PopCartController cartController = buildCartController();
      when(
        () => purchaseInvoicesController.fetchItemTransactionMeta('IT-677'),
      ).thenAnswer(
        (_) async => const ItemTransactionMeta(
          itemCode: 'IT-677',
          uomRows: <ItemUomRow>[
            ItemUomRow(uom: 'Unit', conversionFactor: 1),
          ],
          hasBatchNo: false,
          createNewBatch: false,
          hasSerialNo: false,
          hasExpiryDate: false,
        ),
      );

      await tester.pumpWidget(buildSheet(cartController));
      await tester.pumpAndSettle();

      expect(find.text('Batch *'), findsNothing);
      expect(find.text('Expiry Date'), findsNothing);
      expect(find.text('Serial *'), findsNothing);
    },
  );

  testWidgets(
    'keeps serial field visible for serial tracked items',
    (WidgetTester tester) async {
      final PopCartController cartController = buildCartController();
      when(
        () => purchaseInvoicesController.fetchItemTransactionMeta('IT-677'),
      ).thenAnswer(
        (_) async => const ItemTransactionMeta(
          itemCode: 'IT-677',
          uomRows: <ItemUomRow>[
            ItemUomRow(uom: 'Unit', conversionFactor: 1),
          ],
          hasBatchNo: false,
          createNewBatch: false,
          hasSerialNo: true,
          hasExpiryDate: false,
        ),
      );

      await tester.pumpWidget(buildSheet(cartController));
      await tester.pumpAndSettle();

      expect(find.text('Batch *'), findsNothing);
      expect(find.text('Expiry Date'), findsNothing);
      expect(find.text('Serial *'), findsOneWidget);
    },
  );

  testWidgets('qty plus and minus buttons update total', (
    WidgetTester tester,
  ) async {
    final PopCartController cartController = buildCartController();

    await tester.pumpWidget(buildSheet(cartController));
    await tester.pumpAndSettle();

    expect(find.text('3,500.00'), findsWidgets);

    await tester.tap(
      find.byKey(
        const ValueKey<String>('pop-add-to-cart-qty-increment'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('7,000.00'), findsOneWidget);

    await tester.tap(
      find.byKey(
        const ValueKey<String>('pop-add-to-cart-qty-decrement'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('3,500.00'), findsWidgets);
  });

  testWidgets('qty value stays centered between minus and plus buttons', (
    WidgetTester tester,
  ) async {
    final PopCartController cartController = buildCartController();

    await tester.pumpWidget(buildSheet(cartController));
    await tester.pumpAndSettle();

    final Finder qtyField = find
        .ancestor(
          of: find.byKey(
            const ValueKey<String>('pop-add-to-cart-qty-increment'),
          ),
          matching: find.byType(TextFormField),
        )
        .first;
    final EditableText qtyEditable = tester.widget<EditableText>(
      find.descendant(
        of: qtyField,
        matching: find.byType(EditableText),
      ),
    );

    expect(qtyEditable.textAlign, TextAlign.center);
  });

  Future<void> selectUom(
    WidgetTester tester, {
    required String currentUom,
    required int uomCount,
    required String nextUom,
  }) async {
    final Finder uomField = find.byKey(
      ValueKey<String>('pop-uom-ITEM-001-$currentUom-$uomCount'),
    );
    await tester.ensureVisible(uomField);
    await tester.tap(uomField);
    await tester.pumpAndSettle();
    await tester.tap(find.text(nextUom).last);
    await tester.pumpAndSettle();
  }

  testWidgets('changing UOM uses an explicit item price for that UOM', (
    WidgetTester tester,
  ) async {
    final PopCartController cartController = buildCartController();
    when(
      () => purchaseInvoicesController.fetchItemTransactionMeta('IT-677'),
    ).thenAnswer(
      (_) async => const ItemTransactionMeta(
        itemCode: 'IT-677',
        uomRows: <ItemUomRow>[
          ItemUomRow(uom: 'Unit', conversionFactor: 1),
          ItemUomRow(uom: 'Box', conversionFactor: 12),
        ],
        hasBatchNo: false,
        createNewBatch: false,
        hasSerialNo: false,
        hasExpiryDate: false,
      ),
    );
    when(
      () => purchaseInvoicesController.fetchItemRateMap(
        itemCodes: any(named: 'itemCodes'),
        postingDate: any(named: 'postingDate'),
      ),
    ).thenAnswer(
      (_) async => <String, Map<String, double>>{
        'IT-677': <String, double>{'unit': 3500, 'box': 40000},
      },
    );

    await tester.pumpWidget(buildSheet(cartController));
    await tester.pumpAndSettle();

    await selectUom(
      tester,
      currentUom: 'Unit',
      uomCount: 2,
      nextUom: 'Box',
    );

    expect(find.text('40,000.00'), findsWidgets);
  });

  testWidgets(
    'changing UOM derives the price from conversion factor when only base UOM rate exists',
    (WidgetTester tester) async {
      final PopCartController cartController = buildCartController();
      when(
        () => purchaseInvoicesController.fetchItemTransactionMeta('IT-677'),
      ).thenAnswer(
        (_) async => const ItemTransactionMeta(
          itemCode: 'IT-677',
          uomRows: <ItemUomRow>[
            ItemUomRow(uom: 'Unit', conversionFactor: 1),
            ItemUomRow(uom: 'Box', conversionFactor: 12),
          ],
          hasBatchNo: false,
          createNewBatch: false,
          hasSerialNo: false,
          hasExpiryDate: false,
        ),
      );
      when(
        () => purchaseInvoicesController.fetchItemRateMap(
          itemCodes: any(named: 'itemCodes'),
          postingDate: any(named: 'postingDate'),
        ),
      ).thenAnswer(
        (_) async => <String, Map<String, double>>{
          'IT-677': <String, double>{'unit': 3500},
        },
      );

      await tester.pumpWidget(buildSheet(cartController));
      await tester.pumpAndSettle();

      await selectUom(
        tester,
        currentUom: 'Unit',
        uomCount: 2,
        nextUom: 'Box',
      );

      expect(find.text('42,000.00'), findsWidgets);
    },
  );
}
