import '../../features/auth/domain/entities/session_entity.dart';
import 'permission_flags.dart';

enum AppModule {
  items,
  itemGroups,
  brands,
  warehouses,
  suppliers,
  purchaseInvoices,
  modeOfPayments,
  posProfiles,
  customers,
  salesInvoices,
  itemPrices,
  stockBalances,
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
      case AppModule.warehouses:
        return 'warehouses';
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
      case AppModule.warehouses:
        return '/warehouses';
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
      case AppModule.warehouses:
        return 'Warehouses';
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
      case AppModule.profile:
        return 'Profile';
      case AppModule.rolePermissions:
        return 'Role Permissions';
    }
  }
}

enum PermissionAction { read, create, write, delete }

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

    final PermissionFlags? mapped = session.permissions[module.key];
    final PermissionFlags? fallback = _fallbackByRole(session.roles, module);
    if (module == AppModule.profile || module == AppModule.rolePermissions) {
      final PermissionFlags baseline = const PermissionFlags(read: true);
      PermissionFlags resolved = baseline;
      if (mapped != null) {
        resolved = resolved.merge(mapped);
      }
      if (fallback != null) {
        resolved = resolved.merge(fallback);
      }
      return resolved;
    }

    if (mapped != null) {
      if (fallback != null) {
        return mapped.merge(fallback);
      }
      return mapped;
    }

    return fallback ?? PermissionFlags.none;
  }

  static bool canAccessLocation(SessionEntity? session, String location) {
    final _RoutePermission? routePermission = _routePermissionForLocation(
      location,
    );
    if (routePermission == null) {
      return true;
    }
    return can(session, routePermission.module, routePermission.action);
  }

  static String firstAllowedHome(SessionEntity? session) {
    for (final AppModule module in <AppModule>[
      AppModule.items,
      AppModule.itemGroups,
      AppModule.brands,
      AppModule.warehouses,
      AppModule.suppliers,
      AppModule.purchaseInvoices,
      AppModule.modeOfPayments,
      AppModule.posProfiles,
      AppModule.customers,
      AppModule.salesInvoices,
      AppModule.itemPrices,
      AppModule.stockBalances,
      AppModule.profile,
      AppModule.rolePermissions,
    ]) {
      if (can(session, module, PermissionAction.read)) {
        return module.routePath;
      }
    }
    return '/profile';
  }

  static bool isAdmin(SessionEntity? session) {
    if (session == null) {
      return false;
    }
    return session.roles.any(_isAdminRole);
  }

  static _RoutePermission? _routePermissionForLocation(String location) {
    if (location == '/items' || location.startsWith('/items/')) {
      if (location == '/items/new') {
        return const _RoutePermission(AppModule.items, PermissionAction.create);
      }
      if (location.contains('/edit')) {
        return const _RoutePermission(AppModule.items, PermissionAction.write);
      }
      return const _RoutePermission(AppModule.items, PermissionAction.read);
    }

    if (location == '/item-groups' || location.startsWith('/item-groups/')) {
      if (location == '/item-groups/new') {
        return const _RoutePermission(
          AppModule.itemGroups,
          PermissionAction.create,
        );
      }
      if (location.contains('/edit')) {
        return const _RoutePermission(
          AppModule.itemGroups,
          PermissionAction.write,
        );
      }
      return const _RoutePermission(
        AppModule.itemGroups,
        PermissionAction.read,
      );
    }

    if (location == '/brands' || location.startsWith('/brands/')) {
      if (location == '/brands/new') {
        return const _RoutePermission(
          AppModule.brands,
          PermissionAction.create,
        );
      }
      if (location.contains('/edit')) {
        return const _RoutePermission(AppModule.brands, PermissionAction.write);
      }
      return const _RoutePermission(AppModule.brands, PermissionAction.read);
    }

    if (location == '/warehouses' || location.startsWith('/warehouses/')) {
      if (location == '/warehouses/new') {
        return const _RoutePermission(
          AppModule.warehouses,
          PermissionAction.create,
        );
      }
      if (location.contains('/edit')) {
        return const _RoutePermission(
          AppModule.warehouses,
          PermissionAction.write,
        );
      }
      return const _RoutePermission(
        AppModule.warehouses,
        PermissionAction.read,
      );
    }

    if (location == '/suppliers' || location.startsWith('/suppliers/')) {
      if (location == '/suppliers/new') {
        return const _RoutePermission(
          AppModule.suppliers,
          PermissionAction.create,
        );
      }
      if (location.contains('/edit')) {
        return const _RoutePermission(
          AppModule.suppliers,
          PermissionAction.write,
        );
      }
      return const _RoutePermission(AppModule.suppliers, PermissionAction.read);
    }

    if (location == '/purchase-invoices' ||
        location.startsWith('/purchase-invoices/')) {
      if (location == '/purchase-invoices/new') {
        return const _RoutePermission(
          AppModule.purchaseInvoices,
          PermissionAction.create,
        );
      }
      if (location.contains('/edit')) {
        return const _RoutePermission(
          AppModule.purchaseInvoices,
          PermissionAction.write,
        );
      }
      return const _RoutePermission(
        AppModule.purchaseInvoices,
        PermissionAction.read,
      );
    }

    if (location == '/mode-of-payments' ||
        location.startsWith('/mode-of-payments/')) {
      if (location == '/mode-of-payments/new') {
        return const _RoutePermission(
          AppModule.modeOfPayments,
          PermissionAction.create,
        );
      }
      if (location.contains('/edit')) {
        return const _RoutePermission(
          AppModule.modeOfPayments,
          PermissionAction.write,
        );
      }
      return const _RoutePermission(
        AppModule.modeOfPayments,
        PermissionAction.read,
      );
    }

    if (location == '/pos-profiles' || location.startsWith('/pos-profiles/')) {
      if (location == '/pos-profiles/new') {
        return const _RoutePermission(
          AppModule.posProfiles,
          PermissionAction.create,
        );
      }
      if (location.contains('/edit')) {
        return const _RoutePermission(
          AppModule.posProfiles,
          PermissionAction.write,
        );
      }
      return const _RoutePermission(
        AppModule.posProfiles,
        PermissionAction.read,
      );
    }

    if (location == '/customers' || location.startsWith('/customers/')) {
      if (location == '/customers/new') {
        return const _RoutePermission(
          AppModule.customers,
          PermissionAction.create,
        );
      }
      if (location.contains('/edit')) {
        return const _RoutePermission(
          AppModule.customers,
          PermissionAction.write,
        );
      }
      return const _RoutePermission(AppModule.customers, PermissionAction.read);
    }

    if (location == '/sales-invoices' ||
        location.startsWith('/sales-invoices/')) {
      if (location == '/sales-invoices/new') {
        return const _RoutePermission(
          AppModule.salesInvoices,
          PermissionAction.create,
        );
      }
      if (location.contains('/edit')) {
        return const _RoutePermission(
          AppModule.salesInvoices,
          PermissionAction.write,
        );
      }
      return const _RoutePermission(
        AppModule.salesInvoices,
        PermissionAction.read,
      );
    }

    if (location == '/item-prices' || location.startsWith('/item-prices/')) {
      if (location == '/item-prices/new') {
        return const _RoutePermission(
          AppModule.itemPrices,
          PermissionAction.create,
        );
      }
      if (location.contains('/edit')) {
        return const _RoutePermission(
          AppModule.itemPrices,
          PermissionAction.write,
        );
      }
      return const _RoutePermission(
        AppModule.itemPrices,
        PermissionAction.read,
      );
    }

    if (location == '/stock-balances' ||
        location.startsWith('/stock-balances/')) {
      if (location == '/stock-balances/new') {
        return const _RoutePermission(
          AppModule.stockBalances,
          PermissionAction.create,
        );
      }
      if (location.contains('/edit')) {
        return const _RoutePermission(
          AppModule.stockBalances,
          PermissionAction.write,
        );
      }
      return const _RoutePermission(
        AppModule.stockBalances,
        PermissionAction.read,
      );
    }

    if (location == '/profile' || location.startsWith('/profile/')) {
      if (location.contains('/edit')) {
        return const _RoutePermission(
          AppModule.profile,
          PermissionAction.write,
        );
      }
      return const _RoutePermission(AppModule.profile, PermissionAction.read);
    }

    if (location == '/reports' || location.startsWith('/reports')) {
      return const _RoutePermission(
        AppModule.rolePermissions,
        PermissionAction.read,
      );
    }

    return null;
  }

  static PermissionFlags? _fallbackByRole(
    List<String> roles,
    AppModule module,
  ) {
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
        if (hasRoleContaining('sales')) {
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
      case AppModule.profile:
        return const PermissionFlags(read: true, write: true);
      case AppModule.rolePermissions:
        return const PermissionFlags(read: true);
    }
    return null;
  }

  static bool _isAdminRole(String role) {
    final String normalized = role.trim().toLowerCase();
    return normalized == 'administrator' || normalized == 'system manager';
  }
}

class _RoutePermission {
  const _RoutePermission(this.module, this.action);

  final AppModule module;
  final PermissionAction action;
}
