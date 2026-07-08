import '../../features/auth/domain/entities/session_entity.dart';
import 'permission_flags.dart';

enum AppModule {
  items,
  itemGroups,
  brands,
  batches,
  warehouses,
  territories,
  suppliers,
  purchaseInvoices,
  modeOfPayments,
  posProfiles,
  customers,
  salesInvoices,
  itemPrices,
  stockBalances,
  stockTaking,
  expenses,
  expenseEntries,
  reports,
  profile,
  rolePermissions,
}

extension AppModuleX on AppModule {
  String get key {
    switch (this) {
      case AppModule.items:
        return 'items';
      case AppModule.itemGroups:
        return 'item_groups';
      case AppModule.brands:
        return 'brands';
      case AppModule.batches:
        return 'batches';
      case AppModule.warehouses:
        return 'warehouses';
      case AppModule.territories:
        return 'territories';
      case AppModule.suppliers:
        return 'suppliers';
      case AppModule.purchaseInvoices:
        return 'purchase_invoices';
      case AppModule.modeOfPayments:
        return 'mode_of_payments';
      case AppModule.posProfiles:
        return 'pos_profiles';
      case AppModule.customers:
        return 'customers';
      case AppModule.salesInvoices:
        return 'sales_invoices';
      case AppModule.itemPrices:
        return 'item_prices';
      case AppModule.stockBalances:
        return 'stock_balances';
      case AppModule.stockTaking:
        return 'stock_taking';
      case AppModule.expenses:
        return 'expenses';
      case AppModule.expenseEntries:
        return 'expense_entries';
      case AppModule.reports:
        return 'reports';
      case AppModule.profile:
        return 'profile';
      case AppModule.rolePermissions:
        return 'role_permissions';
    }
  }

  String get routePath {
    switch (this) {
      case AppModule.items:
        return '/items';
      case AppModule.itemGroups:
        return '/item-groups';
      case AppModule.brands:
        return '/brands';
      case AppModule.batches:
        return '/batches';
      case AppModule.warehouses:
        return '/warehouses';
      case AppModule.territories:
        return '/territories';
      case AppModule.suppliers:
        return '/suppliers';
      case AppModule.purchaseInvoices:
        return '/purchase-invoices';
      case AppModule.modeOfPayments:
        return '/mode-of-payments';
      case AppModule.posProfiles:
        return '/pos-profiles';
      case AppModule.customers:
        return '/customers';
      case AppModule.salesInvoices:
        return '/sales-invoices';
      case AppModule.itemPrices:
        return '/item-prices';
      case AppModule.stockBalances:
        return '/stock-balances';
      case AppModule.stockTaking:
        return '/stock-taking';
      case AppModule.expenses:
        return '/expense-types';
      case AppModule.expenseEntries:
        return '/expense-entries';
      case AppModule.reports:
        return '/available-batch-report';
      case AppModule.profile:
        return '/profile';
      case AppModule.rolePermissions:
        return '/reports';
    }
  }

  String get label {
    switch (this) {
      case AppModule.items:
        return 'Items';
      case AppModule.itemGroups:
        return 'Item Groups';
      case AppModule.brands:
        return 'Brands';
      case AppModule.batches:
        return 'Batches';
      case AppModule.warehouses:
        return 'Warehouses';
      case AppModule.territories:
        return 'Territories';
      case AppModule.suppliers:
        return 'Suppliers';
      case AppModule.purchaseInvoices:
        return 'Purchase Invoice';
      case AppModule.modeOfPayments:
        return 'Mode of Payment';
      case AppModule.posProfiles:
        return 'POS Profiles';
      case AppModule.customers:
        return 'Customers';
      case AppModule.salesInvoices:
        return 'Sales Invoice';
      case AppModule.itemPrices:
        return 'Item Price';
      case AppModule.stockBalances:
        return 'Stock Balance';
      case AppModule.stockTaking:
        return 'Ground Stock';
      case AppModule.expenses:
        return 'Expenses';
      case AppModule.expenseEntries:
        return 'Expense Entries';
      case AppModule.reports:
        return 'Reports';
      case AppModule.profile:
        return 'Profile';
      case AppModule.rolePermissions:
        return 'Reports';
    }
  }
}

enum PermissionAction {
  read,
  create,
  write,
  delete,
  submit,
  cancel,
  amend,
  print,
}

class AppPermissionResolver {
  const AppPermissionResolver._();

  static bool can(
    SessionEntity? session,
    AppModule module,
    PermissionAction action,
  ) {
    final PermissionFlags permission = permissionForModule(session, module);
    switch (action) {
      case PermissionAction.read:
        return permission.read || permission.select;
      case PermissionAction.create:
        return permission.create;
      case PermissionAction.write:
        return permission.write;
      case PermissionAction.delete:
        return permission.delete;
      case PermissionAction.submit:
        return permission.submit;
      case PermissionAction.cancel:
        return permission.cancel;
      case PermissionAction.amend:
        return permission.amend;
      case PermissionAction.print:
        return permission.print;
    }
  }

  static bool canSubmitForm(
    SessionEntity? session,
    AppModule module, {
    required bool isEdit,
  }) {
    return can(
      session,
      module,
      isEdit ? PermissionAction.write : PermissionAction.create,
    );
  }

  static PermissionFlags permissionForModule(
    SessionEntity? session,
    AppModule module,
  ) {
    if (session == null) {
      return PermissionFlags.none;
    }

    final bool isAdminRole = session.roles.any(_isAdminRole);
    final bool isCashierRole =
        !isAdminRole && session.roles.any(_isPosCashierRole);
    if (!isAdminRole && isCashierRole) {
      if (!_cashierModules.contains(module)) {
        return PermissionFlags.none;
      }
    }

    final PermissionFlags? mapped = session.permissions[module.key];
    final PermissionFlags? fallback = _fallbackByRole(
      session.roles,
      module,
      hasDeskAccess: session.hasDeskAccess,
    );
    if (mapped != null) {
      if (fallback != null) {
        final PermissionFlags merged = mapped.merge(fallback);
        if (module == AppModule.stockBalances) {
          return PermissionFlags(
            select: merged.select,
            read: merged.read,
            report: merged.report,
          );
        }
        return merged;
      }
      if (module == AppModule.stockBalances) {
        return PermissionFlags(
          select: mapped.select,
          read: mapped.read,
          report: mapped.report,
        );
      }
      return mapped;
    }

    if (fallback != null && module == AppModule.stockBalances) {
      return PermissionFlags(
        select: fallback.select,
        read: fallback.read,
        report: fallback.report,
      );
    }

    return fallback ?? PermissionFlags.none;
  }

  static bool canAccessLocation(SessionEntity? session, String location) {
    if (location == '/pos' ||
        location.startsWith('/pos/') ||
        location == '/pos/cart' ||
        location.startsWith('/pos/cart/')) {
      return canOpenPos(session);
    }
    if (location == '/pop' ||
        location.startsWith('/pop/') ||
        location == '/pop/cart' ||
        location.startsWith('/pop/cart/')) {
      return can(session, AppModule.purchaseInvoices, PermissionAction.create);
    }
    if (location == '/sale-orders' || location.startsWith('/sale-orders/')) {
      return canOpenPos(session);
    }
    final _RoutePermission? routePermission = _routePermissionForLocation(
      location,
    );
    if (routePermission == null) {
      return true;
    }
    return can(session, routePermission.module, routePermission.action);
  }

  static bool canOpenPos(SessionEntity? session) {
    return isCashier(session) ||
        can(session, AppModule.items, PermissionAction.read) ||
        can(session, AppModule.salesInvoices, PermissionAction.read);
  }

  static bool isAdmin(SessionEntity? session) {
    if (session == null) {
      return false;
    }
    return session.roles.any(_isAdminRole);
  }

  static bool isCashier(SessionEntity? session) {
    if (session == null) {
      return false;
    }
    return !isAdmin(session) && session.roles.any(_isPosCashierRole);
  }

  // ── Data-driven route → module mapping ──────────────────
  // Each entry: route-prefix → module.  The resolver applies the standard
  // read / create (/new) / write (/edit) pattern automatically.
  // Routes that deviate from the pattern are handled explicitly below.
  static const Map<String, AppModule> _routePrefixToModule =
      <String, AppModule>{
    '/items':             AppModule.items,
    '/item-groups':       AppModule.itemGroups,
    '/brands':            AppModule.brands,
    '/batches':           AppModule.batches,
    '/warehouses':        AppModule.warehouses,
    '/territories':       AppModule.territories,
    '/suppliers':         AppModule.suppliers,
    '/purchase-invoices': AppModule.purchaseInvoices,
    '/mode-of-payments':  AppModule.modeOfPayments,
    '/customers':         AppModule.customers,
    '/sales-invoices':    AppModule.salesInvoices,
    '/item-prices':       AppModule.itemPrices,
    '/stock-taking':      AppModule.stockTaking,
    '/profile':           AppModule.profile,
  };

  // Routes that are always read-only regardless of sub-path.
  static const Map<String, AppModule> _readOnlyRoutePrefixes =
      <String, AppModule>{
    '/pos-profiles':   AppModule.posProfiles,
    '/stock-balances': AppModule.stockBalances,
    '/expense-types':  AppModule.expenses,
    '/expense-entries': AppModule.expenseEntries,
  };

  // Report routes — all require only the `reports` read permission.
  static const Set<String> _reportRoutes = <String>{
    '/available-batch-report',
    '/bcn-payment-ledger',
    '/bcn-sales-analysis-by-qty',
    '/bcn-sales-summary-by-item',
    '/bcn-sales-summary-v2',
    '/bcn-stock-balance-with-prices',
    '/bcn-sales-total-by-customer-with-invoice',
  };

  static _RoutePermission? _routePermissionForLocation(String location) {
    // Report routes.
    if (_reportRoutes.contains(location)) {
      return const _RoutePermission(AppModule.reports, PermissionAction.read);
    }

    // Read-only prefixes.
    for (final MapEntry<String, AppModule> e
        in _readOnlyRoutePrefixes.entries) {
      if (location == e.key || location.startsWith('${e.key}/')) {
        return _RoutePermission(e.value, PermissionAction.read);
      }
    }

    // Expenses: root = create; sub-paths follow standard pattern.
    if (location == '/expenses') {
      return const _RoutePermission(
          AppModule.expenseEntries, PermissionAction.create);
    }
    if (location.startsWith('/expenses/')) {
      return _RoutePermission(
        AppModule.expenseEntries,
        location.endsWith('/edit')
            ? PermissionAction.write
            : PermissionAction.read,
      );
    }

    // Standard CRUD prefix pattern: /prefix → read, /prefix/new → create,
    // /prefix/.../edit → write.
    for (final MapEntry<String, AppModule> e in _routePrefixToModule.entries) {
      if (location == e.key || location.startsWith('${e.key}/')) {
        final PermissionAction action;
        if (location == '${e.key}/new') {
          action = PermissionAction.create;
        } else if (location.contains('/edit')) {
          action = PermissionAction.write;
        } else {
          action = PermissionAction.read;
        }
        return _RoutePermission(e.value, action);
      }
    }

    return null;
  }

  static PermissionFlags? _fallbackByRole(
    List<String> roles,
    AppModule module, {
    required bool hasDeskAccess,
  }) {
    if (roles.isEmpty) {
      return null;
    }

    final Set<String> normalizedRoles = roles
        .map((String role) => role.trim().toLowerCase())
        .where((String role) => role.isNotEmpty)
        .toSet();

    if (normalizedRoles.any(_isAdminRole)) {
      return PermissionFlags.full;
    }

    if (normalizedRoles.any(_isPosCashierRole)) {
      switch (module) {
        case AppModule.territories:
        case AppModule.stockBalances:
          return const PermissionFlags(select: true, read: true, report: true);
        case AppModule.stockTaking:
          return const PermissionFlags(
            select: true,
            read: true,
            create: true,
            write: true,
            report: true,
          );
        case AppModule.customers:
          return const PermissionFlags(
            select: true,
            read: true,
            create: true,
            write: true,
            submit: true,
            report: true,
            print: true,
            email: true,
          );
        case AppModule.salesInvoices:
          return const PermissionFlags(
            select: true,
            read: true,
            create: true,
            write: true,
            report: true,
            print: true,
            email: true,
            amend: false,
          );
        case AppModule.expenseEntries:
          return const PermissionFlags(
            select: true,
            read: true,
            create: true,
            write: true,
            submit: true,
            report: true,
            print: true,
            email: true,
          );
        case AppModule.items:
        case AppModule.itemGroups:
        case AppModule.brands:
        case AppModule.batches:
        case AppModule.warehouses:
        case AppModule.suppliers:
        case AppModule.purchaseInvoices:
        case AppModule.modeOfPayments:
        case AppModule.posProfiles:
        case AppModule.itemPrices:
        case AppModule.expenses:
        case AppModule.reports:
        case AppModule.rolePermissions:
          return null;
        case AppModule.profile:
          return null;
      }
    }

    bool hasRoleContaining(String keyword) {
      return normalizedRoles.any((String role) => role.contains(keyword));
    }

    switch (module) {
      case AppModule.items:
        if (hasRoleContaining('stock')) {
          return const PermissionFlags(
            select: true,
            read: true,
            create: true,
            write: true,
            delete: true,
            report: true,
          );
        }
        if (hasRoleContaining('sales') || hasRoleContaining('accounts')) {
          return const PermissionFlags(select: true, read: true, report: true);
        }
        break;
      case AppModule.itemGroups:
        if (hasRoleContaining('stock')) {
          return const PermissionFlags(
            select: true,
            read: true,
            create: true,
            write: true,
            delete: true,
            report: true,
          );
        }
        if (hasRoleContaining('sales') || hasRoleContaining('accounts')) {
          return const PermissionFlags(select: true, read: true, report: true);
        }
        break;
      case AppModule.brands:
        if (hasRoleContaining('stock')) {
          return const PermissionFlags(
            select: true,
            read: true,
            create: true,
            write: true,
            delete: true,
            report: true,
          );
        }
        if (hasRoleContaining('sales') || hasRoleContaining('accounts')) {
          return const PermissionFlags(select: true, read: true, report: true);
        }
        break;
      case AppModule.batches:
        if (hasRoleContaining('stock') ||
            hasRoleContaining('purchase') ||
            hasRoleContaining('buying')) {
          final bool canManage =
              hasRoleContaining('manager') ||
              normalizedRoles.contains('stock user') ||
              normalizedRoles.contains('purchase user') ||
              normalizedRoles.contains('buying user');
          return PermissionFlags(
            select: true,
            read: true,
            create: canManage,
            write: canManage,
            delete: hasRoleContaining('manager'),
            report: true,
            print: true,
            share: canManage,
          );
        }
        if (hasRoleContaining('sales') || hasRoleContaining('accounts')) {
          return const PermissionFlags(select: true, read: true, report: true);
        }
        break;
      case AppModule.warehouses:
        if (hasRoleContaining('stock')) {
          return const PermissionFlags(
            select: true,
            read: true,
            create: true,
            write: true,
            delete: true,
            report: true,
          );
        }
        if (hasRoleContaining('sales') || hasRoleContaining('accounts')) {
          return const PermissionFlags(select: true, read: true, report: true);
        }
        break;
      case AppModule.territories:
        if (hasRoleContaining('sales') || hasRoleContaining('accounts')) {
          final bool canManage =
              hasRoleContaining('manager') ||
              normalizedRoles.contains('sales user') ||
              normalizedRoles.contains('accounts user');
          return PermissionFlags(
            select: true,
            read: true,
            create: canManage,
            write: canManage,
            delete: hasRoleContaining('manager'),
            report: true,
            share: canManage,
          );
        }
        break;
      case AppModule.suppliers:
        if (hasRoleContaining('purchase') ||
            hasRoleContaining('buying') ||
            hasRoleContaining('accounts')) {
          final bool canManage =
              hasRoleContaining('manager') ||
              normalizedRoles.contains('purchase user') ||
              normalizedRoles.contains('buying user');
          return PermissionFlags(
            select: true,
            read: true,
            create: canManage,
            write: canManage,
            delete: hasRoleContaining('manager'),
            submit: canManage,
            cancel: hasRoleContaining('manager'),
            report: true,
            print: true,
            email: true,
            share: canManage,
          );
        }
        break;
      case AppModule.purchaseInvoices:
        if (hasRoleContaining('purchase') ||
            hasRoleContaining('buying') ||
            hasRoleContaining('accounts')) {
          final bool canManage =
              hasRoleContaining('manager') ||
              normalizedRoles.contains('purchase user') ||
              normalizedRoles.contains('buying user') ||
              normalizedRoles.contains('accounts user');
          return PermissionFlags(
            select: true,
            read: true,
            create: canManage,
            write: canManage,
            delete: hasRoleContaining('manager'),
            report: true,
            print: true,
            email: true,
            share: canManage,
          );
        }
        break;
      case AppModule.modeOfPayments:
        if (hasRoleContaining('sales') || hasRoleContaining('accounts')) {
          final bool canManage =
              hasRoleContaining('manager') ||
              normalizedRoles.contains('sales user') ||
              normalizedRoles.contains('accounts user');
          return PermissionFlags(
            select: true,
            read: true,
            create: canManage,
            write: canManage,
            delete: false,
            report: true,
            print: true,
            email: true,
            share: canManage,
          );
        }
        break;
      case AppModule.posProfiles:
        if (hasRoleContaining('sales') || hasRoleContaining('accounts')) {
          final bool canManage =
              hasRoleContaining('manager') ||
              normalizedRoles.contains('sales user');
          return PermissionFlags(
            select: true,
            read: true,
            create: canManage,
            write: canManage,
            delete: hasRoleContaining('manager'),
            report: true,
            print: true,
            email: true,
            share: canManage,
          );
        }
        break;
      case AppModule.customers:
        if (hasRoleContaining('sales') || hasRoleContaining('accounts')) {
          final bool canManage =
              hasRoleContaining('manager') ||
              normalizedRoles.contains('sales user');
          return PermissionFlags(
            select: true,
            read: true,
            create: canManage,
            write: canManage,
            delete: hasRoleContaining('manager'),
            report: true,
            print: true,
            email: true,
            share: canManage,
          );
        }
        break;
      case AppModule.salesInvoices:
        if (hasRoleContaining('sales') || hasRoleContaining('accounts')) {
          final bool canManage =
              hasRoleContaining('manager') ||
              normalizedRoles.contains('sales user') ||
              normalizedRoles.contains('accounts user');
          return PermissionFlags(
            select: true,
            read: true,
            create: canManage,
            write: canManage,
            delete: hasRoleContaining('manager'),
            submit: canManage,
            cancel: hasRoleContaining('manager'),
            amend: canManage,
            report: true,
            print: true,
            email: true,
            share: canManage,
          );
        }
        break;
      case AppModule.itemPrices:
        if (hasRoleContaining('sales') || hasRoleContaining('accounts')) {
          final bool canManage = hasRoleContaining('manager');
          return PermissionFlags(
            select: true,
            read: true,
            create: canManage,
            write: canManage,
            delete: canManage,
            report: true,
          );
        }
        break;
      case AppModule.stockBalances:
        if (hasRoleContaining('stock')) {
          final bool canManage = hasRoleContaining('manager');
          return PermissionFlags(
            select: true,
            read: true,
            create: canManage,
            write: canManage,
            delete: canManage,
            report: true,
          );
        }
        break;
      case AppModule.stockTaking:
        if (hasRoleContaining('stock')) {
          final bool canManage = hasRoleContaining('manager');
          return PermissionFlags(
            select: true,
            read: true,
            create: true,
            write: true,
            delete: canManage,
            report: true,
          );
        }
        break;
      case AppModule.expenses:
      case AppModule.expenseEntries:
        if (hasRoleContaining('hr') || hasRoleContaining('accounts')) {
          return const PermissionFlags(select: true, read: true, report: true);
        }
        break;
      case AppModule.reports:
        return const PermissionFlags(read: true, report: true);
      case AppModule.profile:
        return const PermissionFlags(read: true, write: true);
      case AppModule.rolePermissions:
        return const PermissionFlags(read: true);
    }
    return null;
  }

  // ── Role name constants ──────────────────────────────────
  // Single source of truth for role strings.  Update here when roles change.
  static const String _roleAdmin    = 'bcn eazy pos admin';
  static const String _roleCashier  = 'bcn eazy pos cashier';
  static const String _roleSysMgr   = 'system manager';

  static bool _isAdminRole(String role) {
    final String n = role.trim().toLowerCase();
    return n == _roleAdmin || n == _roleSysMgr;
  }

  static bool _isPosCashierRole(String role) {
    return role.trim().toLowerCase() == _roleCashier;
  }

  // ── Cashier allowed modules ──────────────────────────────
  // Listed here so adding a new cashier-accessible module is a one-line change.
  static const Set<AppModule> _cashierModules = <AppModule>{
    AppModule.customers,
    AppModule.salesInvoices,
    AppModule.territories,
    AppModule.stockBalances,
    AppModule.stockTaking,
    AppModule.expenseEntries,
  };
}

class _RoutePermission {
  const _RoutePermission(this.module, this.action);

  final AppModule module;
  final PermissionAction action;
}
