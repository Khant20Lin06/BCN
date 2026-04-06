import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:frappe_mobile_item_app/core/utils/app_date_format.dart';
import 'package:frappe_mobile_item_app/features/items/domain/entities/item_transaction_meta.dart';
import 'package:frappe_mobile_item_app/features/items/domain/entities/item_batch_option.dart';
import 'package:frappe_mobile_item_app/features/items/domain/entities/item_uom_row.dart';
import 'package:frappe_mobile_item_app/features/pop/data/datasources/pop_local_ds.dart';
import 'package:frappe_mobile_item_app/features/pop/domain/entities/pop_models.dart';
import 'package:frappe_mobile_item_app/features/pop/presentation/controllers/pop_cart_controller.dart';
import 'package:frappe_mobile_item_app/features/pop/presentation/controllers/pop_checkout_draft_controller.dart';
import 'package:frappe_mobile_item_app/features/pop/presentation/widgets/pop_add_to_cart_sheet.dart';
import 'package:frappe_mobile_item_app/features/purchase_invoices/presentation/controllers/purchase_invoices_controller.dart';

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
          body: PopAddToCartSheet(
            item: item,
          ),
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
        hasExpiryDate: false,
      ),
    );
    when(
      () => purchaseInvoicesController.fetchSuggestedRate('IT-677'),
    ).thenAnswer((_) async => 3500);
    when(
      () => purchaseInvoicesController.fetchValidBatchOptions(
        itemCode: 'IT-677',
        itemId: 'ITEM-001',
        warehouse: 'Stores - BT',
        postingDate: '2026-04-03',
        qty: any(named: 'qty'),
      ),
    ).thenAnswer((_) async => const <ItemBatchOption>[]);
  });

  tearDown(() {
    AppDateFormat.reset();
  });

  testWidgets(
    'shows batch and expiry fields immediately when enriched item flags are already known',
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
      await tester.pump();

      expect(find.text('Batch *'), findsOneWidget);
      expect(find.text('Expiry Date'), findsOneWidget);
    },
  );

  testWidgets(
    'still shows batch and expiry fields when item meta flags are missing',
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

      expect(find.text('Batch *'), findsOneWidget);
      expect(find.text('Expiry Date'), findsOneWidget);
      expect(
        find.text(
          'This item is not configured for batch tracking on the server, so New Batch is unavailable.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'auto-fills a new batch number when no batch options exist and item is set to create new batch',
    (WidgetTester tester) async {
      final PopCartController cartController = buildCartController();

      await tester.pumpWidget(buildSheet(cartController));
      await tester.pumpAndSettle();

      final Iterable<TextFormField> batchFields = tester
          .widgetList<TextFormField>(find.byType(TextFormField))
          .where(
            (TextFormField field) =>
                (field.controller?.text ?? '').startsWith('BATCH-IT-677-'),
          );

      expect(batchFields, isNotEmpty);
      expect(
        batchFields.first.controller?.text ?? '',
        startsWith('BATCH-IT-677-'),
      );
      expect(
        find.text(
          'No existing batch found. A new batch will be created automatically.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'shows old batch and new batch options when cart already contains a created batch',
    (WidgetTester tester) async {
      final PopCartController cartController = buildCartController();
      await cartController.hydrated;
      await cartController.replaceEntries(
        const <PopCartEntry>[
          PopCartEntry(
            id: 'ENTRY-1',
            item: PopCatalogItem(
              id: 'ITEM-001',
              label: 'Wireless mouse',
              itemCode: 'IT-677',
              stockUom: 'Unit',
            ),
            uom: 'Unit',
            conversionFactor: 1,
            batchNo: 'BATCH-IT-677-20260403120000',
            serialNo: '',
            expiryDate: '2026-05-01',
            qty: 1,
            rate: 3500,
          ),
        ],
      );

      await tester.pumpWidget(buildSheet(cartController));
      await tester.pumpAndSettle();

      expect(
        find.text('Choose an old batch or create a new batch.'),
        findsOneWidget,
      );
      expect(find.text('Batch *'), findsOneWidget);
      expect(
        find.textContaining('Old Batch - BATCH-IT-677-20260403120000'),
        findsWidgets,
      );
    },
  );

  testWidgets(
    'still auto-creates a batch when batch lookup fails',
    (WidgetTester tester) async {
      final PopCartController cartController = buildCartController();
      when(
        () => purchaseInvoicesController.fetchValidBatchOptions(
          itemCode: 'IT-677',
          itemId: 'ITEM-001',
          warehouse: 'Stores - BT',
          postingDate: '2026-04-03',
          qty: any(named: 'qty'),
        ),
      ).thenThrow(Exception('lookup failed'));

      await tester.pumpWidget(buildSheet(cartController));
      await tester.pumpAndSettle();

      final Iterable<TextFormField> batchFields = tester
          .widgetList<TextFormField>(find.byType(TextFormField))
          .where(
            (TextFormField field) =>
                (field.controller?.text ?? '').startsWith('BATCH-IT-677-'),
          );

      expect(batchFields, isNotEmpty);
      expect(
        find.text(
          'No existing batch found. A new batch will be created automatically.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'shows expiry dates using the configured display format',
    (WidgetTester tester) async {
      final PopCartController cartController = buildCartController();
      when(
        () => purchaseInvoicesController.fetchValidBatchOptions(
          itemCode: 'IT-677',
          itemId: 'ITEM-001',
          warehouse: 'Stores - BT',
          postingDate: '2026-04-03',
          qty: any(named: 'qty'),
        ),
      ).thenAnswer(
        (_) async => <ItemBatchOption>[
          ItemBatchOption(
            batchNo: 'BATCH-IT-677-20260403120000',
            expiryDate: DateTime(2026, 5, 1),
          ),
        ],
      );

      await tester.pumpWidget(buildSheet(cartController));
      await tester.pumpAndSettle();

      expect(find.text('01-05-2026'), findsOneWidget);
    },
  );

  testWidgets(
    'shows new batch option even when createNewBatch is false for a batch-tracked item',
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
          hasBatchNo: true,
          createNewBatch: false,
          hasSerialNo: false,
          hasExpiryDate: false,
        ),
      );

      await tester.pumpWidget(buildSheet(cartController));
      await tester.pumpAndSettle();

      expect(find.text('Batch *'), findsOneWidget);
      expect(find.textContaining('BATCH-IT-677-'), findsWidgets);
      expect(
        find.text(
          'No existing batch found. A new batch will be created automatically.',
        ),
        findsOneWidget,
      );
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
}
