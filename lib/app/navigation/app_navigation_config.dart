import 'package:flutter/material.dart';

class AppNavigationItem {
  const AppNavigationItem({
    required this.routePath,
    required this.label,
    required this.icon,
    IconData? activeIcon,
    this.selectedPaths = const <String>[],
  }) : activeIcon = activeIcon ?? icon;

  final String routePath;
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final List<String> selectedPaths;

  bool matches(String location) {
    final Set<String> matchPaths = <String>{routePath, ...selectedPaths};
    for (final String path in matchPaths) {
      if (location == path || location.startsWith('$path/')) {
        return true;
      }
    }
    return false;
  }

  AppNavigationItem copyWith({
    String? routePath,
    String? label,
    IconData? icon,
    IconData? activeIcon,
    List<String>? selectedPaths,
  }) {
    return AppNavigationItem(
      routePath: routePath ?? this.routePath,
      label: label ?? this.label,
      icon: icon ?? this.icon,
      activeIcon: activeIcon ?? this.activeIcon,
      selectedPaths: selectedPaths ?? this.selectedPaths,
    );
  }
}

class AppNavigationConfig {
  const AppNavigationConfig._();

  static const String authGateRoute = '/auth-gate';
  static const String posRoute = '/pos';
  static const String posCartRoute = '/pos/cart';
  static const String popRoute = '/pop';
  static const String popCartRoute = '/pop/cart';
  static const String itemsRoute = '/items';
  static const String itemGroupsRoute = '/item-groups';
  static const String brandsRoute = '/brands';
  static const String batchesRoute = '/batches';
  static const String warehousesRoute = '/warehouses';
  static const String territoriesRoute = '/territories';
  static const String profileRoute = '/profile';
  static const String suppliersRoute = '/suppliers';
  static const String purchaseInvoicesRoute = '/purchase-invoices';
  static const String modeOfPaymentsRoute = '/mode-of-payments';
  static const String customersRoute = '/customers';
  static const String salesInvoicesRoute = '/sales-invoices';
  static const String itemPricesRoute = '/item-prices';
  static const String stockBalancesRoute = '/stock-balances';
  static const String stockTakingRoute = '/stock-taking';
  static const String expensesRoute = '/expenses';
  static const String expenseTypesRoute = '/expense-types';
  static const String expenseEntriesRoute = '/expense-entries';
  static const String printerSetupRoute = '/printer-setup';
  static const String standaloneReceiptRoute = '/standalone-receipt';
  static const String saleOrdersRoute = '/sale-orders';
  static const String saleOrdersCreateRoute = '/sale-orders/create';
  static const String themeStudioRoute = '/theme-studio';
  static const String reportsRoute = '/reports';
  static const String availableBatchReportRoute = '/available-batch-report';
  static const String bcnPaymentLedgerRoute = '/bcn-payment-ledger';
  static const String bcnSalesAnalysisByQtyRoute = '/bcn-sales-analysis-by-qty';
  static const String bcnSalesSummaryByItemRoute = '/bcn-sales-summary-by-item';
  static const String bcnSalesSummaryV2Route = '/bcn-sales-summary-v2';
  static const String bcnStockBalanceWithPricesRoute =
      '/bcn-stock-balance-with-prices';
  static const String bcnSalesTotalByCustomerWithInvoiceRoute =
      '/bcn-sales-total-by-customer-with-invoice';

  static const AppNavigationItem posShellTab = AppNavigationItem(
    routePath: posRoute,
    label: 'POS',
    icon: Icons.point_of_sale_outlined,
    activeIcon: Icons.point_of_sale_rounded,
    selectedPaths: <String>[posCartRoute],
  );

  static const AppNavigationItem itemsShellTab = AppNavigationItem(
    routePath: itemsRoute,
    label: 'Items',
    icon: Icons.inventory_2_outlined,
    activeIcon: Icons.inventory_2_rounded,
  );

  static const AppNavigationItem customersShellTab = AppNavigationItem(
    routePath: customersRoute,
    label: 'Customers',
    icon: Icons.groups_outlined,
    activeIcon: Icons.groups_rounded,
  );

  static const AppNavigationItem territoriesShellTab = AppNavigationItem(
    routePath: territoriesRoute,
    label: 'Territory',
    icon: Icons.map_outlined,
    activeIcon: Icons.map_rounded,
  );

  static const AppNavigationItem stockShellTab = AppNavigationItem(
    routePath: stockBalancesRoute,
    label: 'Stock',
    icon: Icons.warehouse_outlined,
    activeIcon: Icons.warehouse_rounded,
  );

  static const AppNavigationItem cashierExpensesShellTab = AppNavigationItem(
    routePath: expensesRoute,
    label: 'Expenses',
    icon: Icons.payments_outlined,
    activeIcon: Icons.payments_rounded,
    selectedPaths: <String>[expenseEntriesRoute],
  );

  static const AppNavigationItem adminExpensesShellTab = AppNavigationItem(
    routePath: expensesRoute,
    label: 'Expenses',
    icon: Icons.payments_outlined,
    activeIcon: Icons.payments_rounded,
    selectedPaths: <String>[expenseEntriesRoute],
  );

  static const AppNavigationItem posDrawerItem = AppNavigationItem(
    routePath: posRoute,
    label: 'POS',
    icon: Icons.point_of_sale_rounded,
    selectedPaths: <String>[posCartRoute],
  );

  static const AppNavigationItem popDrawerItem = AppNavigationItem(
    routePath: popRoute,
    label: 'POP',
    icon: Icons.shopping_bag_outlined,
    selectedPaths: <String>[popCartRoute],
  );

  static const AppNavigationItem itemsDrawerItem = AppNavigationItem(
    routePath: itemsRoute,
    label: 'Items',
    icon: Icons.inventory_2_rounded,
  );

  static const AppNavigationItem itemGroupsDrawerItem = AppNavigationItem(
    routePath: itemGroupsRoute,
    label: 'Item Groups',
    icon: Icons.category_outlined,
  );

  static const AppNavigationItem brandsDrawerItem = AppNavigationItem(
    routePath: brandsRoute,
    label: 'Brands',
    icon: Icons.branding_watermark_outlined,
  );

  static const AppNavigationItem batchesDrawerItem = AppNavigationItem(
    routePath: batchesRoute,
    label: 'Batches',
    icon: Icons.layers_outlined,
  );

  static const AppNavigationItem warehousesDrawerItem = AppNavigationItem(
    routePath: warehousesRoute,
    label: 'Warehouses',
    icon: Icons.warehouse_outlined,
  );

  static const AppNavigationItem territoriesDrawerItem = AppNavigationItem(
    routePath: territoriesRoute,
    label: 'Territories',
    icon: Icons.map_outlined,
  );

  static const AppNavigationItem profileDrawerItem = AppNavigationItem(
    routePath: profileRoute,
    label: 'Profile',
    icon: Icons.people_alt_outlined,
  );

  static const AppNavigationItem suppliersDrawerItem = AppNavigationItem(
    routePath: suppliersRoute,
    label: 'Suppliers',
    icon: Icons.local_shipping_outlined,
  );

  static const AppNavigationItem purchaseInvoicesDrawerItem = AppNavigationItem(
    routePath: purchaseInvoicesRoute,
    label: 'Purchase Invoice',
    icon: Icons.shopping_cart_outlined,
  );

  static const AppNavigationItem modeOfPaymentsDrawerItem = AppNavigationItem(
    routePath: modeOfPaymentsRoute,
    label: 'Mode of Payment',
    icon: Icons.payments_outlined,
  );

  static const AppNavigationItem customersDrawerItem = AppNavigationItem(
    routePath: customersRoute,
    label: 'Customers',
    icon: Icons.groups_2_outlined,
  );

  static const AppNavigationItem salesInvoicesDrawerItem = AppNavigationItem(
    routePath: salesInvoicesRoute,
    label: 'Sales Invoice',
    icon: Icons.receipt_long_outlined,
  );

  static const AppNavigationItem itemPricesDrawerItem = AppNavigationItem(
    routePath: itemPricesRoute,
    label: 'Item Price',
    icon: Icons.sell_outlined,
  );

  static const AppNavigationItem stockBalancesDrawerItem = AppNavigationItem(
    routePath: stockBalancesRoute,
    label: 'Stock Balance',
    icon: Icons.warehouse_outlined,
  );

  static const AppNavigationItem stockTakingDrawerItem = AppNavigationItem(
    routePath: stockTakingRoute,
    label: 'Ground Stock',
    icon: Icons.qr_code_scanner_rounded,
  );

  static const AppNavigationItem expenseTypesDrawerItem = AppNavigationItem(
    routePath: expenseTypesRoute,
    label: 'Expense Types',
    icon: Icons.list_alt_rounded,
  );

  static const AppNavigationItem expenseEntriesDrawerItem = AppNavigationItem(
    routePath: expenseEntriesRoute,
    label: 'Expense Entries',
    icon: Icons.payments_outlined,
    selectedPaths: <String>[expensesRoute],
  );

  static const AppNavigationItem printerSetupDrawerItem = AppNavigationItem(
    routePath: printerSetupRoute,
    label: 'Printer Setup',
    icon: Icons.print_rounded,
  );

  static const AppNavigationItem standaloneReceiptDrawerItem =
      AppNavigationItem(
        routePath: standaloneReceiptRoute,
        label: 'Receipt Form',
        icon: Icons.receipt_long_rounded,
      );

  static const AppNavigationItem saleOrdersDrawerItem = AppNavigationItem(
    routePath: saleOrdersRoute,
    label: 'Sales Order',
    icon: Icons.request_quote_outlined,
  );

  static const AppNavigationItem themeStudioDrawerItem = AppNavigationItem(
    routePath: themeStudioRoute,
    label: 'Theme Studio',
    icon: Icons.palette_outlined,
  );

  static const AppNavigationItem reportsDrawerItem = AppNavigationItem(
    routePath: reportsRoute,
    label: 'Reports',
    icon: Icons.assessment_outlined,
    selectedPaths: <String>[
      availableBatchReportRoute,
      bcnPaymentLedgerRoute,
      bcnSalesAnalysisByQtyRoute,
      bcnSalesSummaryByItemRoute,
      bcnSalesSummaryV2Route,
      bcnStockBalanceWithPricesRoute,
      bcnSalesTotalByCustomerWithInvoiceRoute,
    ],
  );

  static const AppNavigationItem availableBatchReportDrawerItem =
      AppNavigationItem(
        routePath: availableBatchReportRoute,
        label: 'Available Batch Report',
        icon: Icons.assessment_outlined,
      );

  static const AppNavigationItem bcnPaymentLedgerDrawerItem = AppNavigationItem(
    routePath: bcnPaymentLedgerRoute,
    label: 'BCN Payment Ledger',
    icon: Icons.account_balance_wallet_outlined,
  );

  static const AppNavigationItem bcnSalesAnalysisByQtyDrawerItem =
      AppNavigationItem(
        routePath: bcnSalesAnalysisByQtyRoute,
        label: 'BCN Sales Analysis by Qty',
        icon: Icons.query_stats_rounded,
      );

  static const AppNavigationItem bcnSalesSummaryByItemDrawerItem =
      AppNavigationItem(
        routePath: bcnSalesSummaryByItemRoute,
        label: 'BCN Sales Summary by Item',
        icon: Icons.bar_chart_outlined,
      );

  static const AppNavigationItem bcnSalesSummaryV2DrawerItem =
      AppNavigationItem(
        routePath: bcnSalesSummaryV2Route,
        label: 'BCN Sales Summary V2',
        icon: Icons.table_chart_outlined,
      );

  static const AppNavigationItem bcnStockBalanceWithPricesDrawerItem =
      AppNavigationItem(
        routePath: bcnStockBalanceWithPricesRoute,
        label: 'BCN Stock Balance with Prices',
        icon: Icons.inventory_outlined,
      );

  static const AppNavigationItem bcnSalesTotalByCustomerWithInvoiceDrawerItem =
      AppNavigationItem(
        routePath: bcnSalesTotalByCustomerWithInvoiceRoute,
        label: 'BCN Sales Total by Customer with Invoice',
        icon: Icons.people_alt_outlined,
      );

  static const List<AppNavigationItem> reportDrawerItems = <AppNavigationItem>[
    reportsDrawerItem,
  ];

  static const Map<String, String> browserListRouteToDoctype = <String, String>{
    'items': 'item',
    'item-groups': 'item-group',
    'brands': 'brand',
    'batches': 'batch',
    'warehouses': 'warehouse',
    'territories': 'territory',
    'suppliers': 'supplier',
    'purchase-invoices': 'purchase-invoice',
    'mode-of-payments': 'mode-of-payment',
    'customers': 'customer',
    'sales-invoices': 'sales-invoice',
    'item-prices': 'item-price',
    'stock-balances': 'bin',
    'stock-taking': 'bcn-stock-taking',
    'expense-types': 'bcn-expense-type',
    'expense-entries': 'bcn-expense-entry',
    'expenses': 'bcn-expense-entry',
    'profile': 'user',
  };
}
