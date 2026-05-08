import '../../core/permissions/app_permission_resolver.dart';
import '../../features/auth/domain/entities/session_entity.dart';
import 'app_navigation_config.dart';

class RoleNavigationPolicy {
  const RoleNavigationPolicy._();

  static bool canOpenPos(SessionEntity? session) {
    return AppPermissionResolver.canOpenPos(session);
  }

  static String firstAllowedHome(SessionEntity? session) {
    if (_canRead(session, AppModule.items)) {
      return AppNavigationConfig.itemsRoute;
    }

    if (canOpenPos(session)) {
      return AppNavigationConfig.posRoute;
    }

    if (AppPermissionResolver.isCashier(session)) {
      for (final AppModule module in <AppModule>[
        AppModule.customers,
        AppModule.salesInvoices,
        AppModule.stockBalances,
        AppModule.stockTaking,
        AppModule.expenseEntries,
        AppModule.territories,
      ]) {
        if (AppPermissionResolver.can(session, module, PermissionAction.read)) {
          return module.routePath;
        }
      }
    }

    for (final AppModule module in <AppModule>[
      AppModule.items,
      AppModule.itemGroups,
      AppModule.brands,
      AppModule.batches,
      AppModule.warehouses,
      AppModule.territories,
      AppModule.suppliers,
      AppModule.purchaseInvoices,
      AppModule.modeOfPayments,
      AppModule.posProfiles,
      AppModule.customers,
      AppModule.salesInvoices,
      AppModule.itemPrices,
      AppModule.stockBalances,
      AppModule.stockTaking,
      AppModule.expenses,
      AppModule.expenseEntries,
      AppModule.reports,
      AppModule.profile,
      AppModule.rolePermissions,
    ]) {
      if (AppPermissionResolver.can(session, module, PermissionAction.read)) {
        return module.routePath;
      }
    }
    return AppNavigationConfig.profileRoute;
  }

  static List<AppNavigationItem> visibleShellTabs(SessionEntity? session) {
    final bool isCashier = AppPermissionResolver.isCashier(session);
    final bool canReadItems = _canRead(session, AppModule.items);
    final bool canReadCustomers = _canRead(session, AppModule.customers);
    final bool canReadTerritories = _canRead(session, AppModule.territories);
    final bool canReadStockBalances = _canRead(
      session,
      AppModule.stockBalances,
    );
    final bool canReadExpenseEntries = _canRead(
      session,
      AppModule.expenseEntries,
    );

    return isCashier
        ? <AppNavigationItem>[
            if (canOpenPos(session)) AppNavigationConfig.posShellTab,
            if (canReadCustomers) AppNavigationConfig.customersShellTab,
            if (canReadTerritories) AppNavigationConfig.territoriesShellTab,
            if (canReadStockBalances) AppNavigationConfig.stockShellTab,
            if (canReadExpenseEntries)
              AppNavigationConfig.cashierExpensesShellTab,
          ]
        : <AppNavigationItem>[
            if (canReadItems) AppNavigationConfig.itemsShellTab,
            if (canReadCustomers) AppNavigationConfig.customersShellTab,
            if (canOpenPos(session)) AppNavigationConfig.posShellTab,
            if (canReadStockBalances) AppNavigationConfig.stockShellTab,
            if (canReadExpenseEntries)
              AppNavigationConfig.adminExpensesShellTab,
          ];
  }

  static int currentShellTabIndex(
    String location,
    List<AppNavigationItem> visibleTabs,
  ) {
    if (visibleTabs.isEmpty) {
      return 0;
    }
    final int matchedIndex = visibleTabs.indexWhere(
      (AppNavigationItem item) => item.matches(location),
    );
    return matchedIndex >= 0 ? matchedIndex : 0;
  }

  static List<AppNavigationItem> visibleDrawerItems(
    SessionEntity? session, {
    bool showStandaloneReceiptForm = false,
  }) {
    final bool isCashier = AppPermissionResolver.isCashier(session);
    final List<AppNavigationItem> items = <AppNavigationItem>[
      if (canOpenPos(session) && isCashier) AppNavigationConfig.posDrawerItem,
      if (canOpenPos(session) && isCashier)
        AppNavigationConfig.saleOrdersDrawerItem,
      if (_canRead(session, AppModule.items))
        AppNavigationConfig.itemsDrawerItem,
      if (_canRead(session, AppModule.itemGroups))
        AppNavigationConfig.itemGroupsDrawerItem,
      if (_canRead(session, AppModule.brands))
        AppNavigationConfig.brandsDrawerItem,
      if (_canRead(session, AppModule.batches))
        AppNavigationConfig.batchesDrawerItem,
      if (_canRead(session, AppModule.warehouses))
        AppNavigationConfig.warehousesDrawerItem,
      if (_canRead(session, AppModule.territories))
        AppNavigationConfig.territoriesDrawerItem,
      if (_canRead(session, AppModule.profile))
        AppNavigationConfig.profileDrawerItem,
      if (_canRead(session, AppModule.suppliers))
        AppNavigationConfig.suppliersDrawerItem,
      if (_canRead(session, AppModule.purchaseInvoices))
        AppNavigationConfig.purchaseInvoicesDrawerItem,
      if (AppPermissionResolver.can(
        session,
        AppModule.purchaseInvoices,
        PermissionAction.create,
      ))
        AppNavigationConfig.popDrawerItem,
      if (_canRead(session, AppModule.modeOfPayments))
        AppNavigationConfig.modeOfPaymentsDrawerItem,
      if (canOpenPos(session) && !isCashier) AppNavigationConfig.posDrawerItem,
      if (canOpenPos(session) && !isCashier)
        AppNavigationConfig.saleOrdersDrawerItem,
      if (_canRead(session, AppModule.customers))
        AppNavigationConfig.customersDrawerItem,
      if (_canRead(session, AppModule.salesInvoices))
        AppNavigationConfig.salesInvoicesDrawerItem,
      if (_canRead(session, AppModule.itemPrices))
        AppNavigationConfig.itemPricesDrawerItem,
      if (_canRead(session, AppModule.stockBalances))
        AppNavigationConfig.stockBalancesDrawerItem,
      if (_canRead(session, AppModule.stockTaking))
        AppNavigationConfig.stockTakingDrawerItem,
      if (_canRead(session, AppModule.expenses))
        AppNavigationConfig.expenseTypesDrawerItem,
      if (_canRead(session, AppModule.expenseEntries))
        AppNavigationConfig.expenseEntriesDrawerItem.copyWith(
          label: isCashier ? 'Expenses' : 'Expense Entries',
        ),
      AppNavigationConfig.printerSetupDrawerItem,
      if (showStandaloneReceiptForm)
        AppNavigationConfig.standaloneReceiptDrawerItem,
      AppNavigationConfig.themeStudioDrawerItem,
      if (_canRead(session, AppModule.reports))
        ...AppNavigationConfig.reportDrawerItems,
    ];
    return items;
  }

  static String browserPathForLocation(String location, String username) {
    final String normalizedLocation = Uri.parse(location).path;
    if (normalizedLocation == AppNavigationConfig.popRoute ||
        normalizedLocation.startsWith('${AppNavigationConfig.popRoute}/')) {
      return '/app/purchase-invoice/new-purchase-invoice-1';
    }
    final List<String> segments = Uri.parse(normalizedLocation).pathSegments;
    if (segments.isEmpty) {
      return '/app';
    }

    final String? doctypeRoute =
        AppNavigationConfig.browserListRouteToDoctype[segments.first];
    if (doctypeRoute == null) {
      if (normalizedLocation.startsWith('/reports')) {
        return '/app';
      }
      return '/app';
    }

    if (segments.first == 'profile' && username.isNotEmpty) {
      return '/app/user/${Uri.encodeComponent(username)}';
    }

    if (segments.length == 1) {
      if (segments.first == 'expenses') {
        return '/app/$doctypeRoute/new-$doctypeRoute-1';
      }
      return '/app/$doctypeRoute';
    }

    if (segments.length >= 2 && segments[1] == 'new') {
      return '/app/$doctypeRoute/new-$doctypeRoute-1';
    }

    final String id = segments[1];
    return '/app/$doctypeRoute/${Uri.encodeComponent(id)}';
  }

  static bool _canRead(SessionEntity? session, AppModule module) {
    return AppPermissionResolver.can(session, module, PermissionAction.read);
  }
}
