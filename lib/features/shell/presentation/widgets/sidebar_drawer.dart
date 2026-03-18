import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';

final appVersionProvider = FutureProvider<String>((Ref ref) async {
  final PackageInfo info = await PackageInfo.fromPlatform();
  return 'APK version - ${info.version}';
});

class SidebarDrawer extends ConsumerWidget {
  const SidebarDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String location = GoRouterState.of(context).uri.path;
    final AsyncValue<String> versionAsync = ref.watch(appVersionProvider);
    final session = ref.watch(authControllerProvider).session;
    final bool canReadItems = AppPermissionResolver.can(
      session,
      AppModule.items,
      PermissionAction.read,
    );
    final bool canReadProfile = AppPermissionResolver.can(
      session,
      AppModule.profile,
      PermissionAction.read,
    );
    final bool canReadItemGroups = AppPermissionResolver.can(
      session,
      AppModule.itemGroups,
      PermissionAction.read,
    );
    final bool canReadBrands = AppPermissionResolver.can(
      session,
      AppModule.brands,
      PermissionAction.read,
    );
    final bool canReadWarehouses = AppPermissionResolver.can(
      session,
      AppModule.warehouses,
      PermissionAction.read,
    );
    final bool canReadCustomers = AppPermissionResolver.can(
      session,
      AppModule.customers,
      PermissionAction.read,
    );
    final bool canReadSuppliers = AppPermissionResolver.can(
      session,
      AppModule.suppliers,
      PermissionAction.read,
    );
    final bool canReadPurchaseInvoices = AppPermissionResolver.can(
      session,
      AppModule.purchaseInvoices,
      PermissionAction.read,
    );
    final bool canReadModeOfPayments = AppPermissionResolver.can(
      session,
      AppModule.modeOfPayments,
      PermissionAction.read,
    );
    final bool canReadPosProfiles = AppPermissionResolver.can(
      session,
      AppModule.posProfiles,
      PermissionAction.read,
    );
    final bool canReadSalesInvoices = AppPermissionResolver.can(
      session,
      AppModule.salesInvoices,
      PermissionAction.read,
    );
    final bool canReadItemPrices = AppPermissionResolver.can(
      session,
      AppModule.itemPrices,
      PermissionAction.read,
    );
    final bool canReadStockBalances = AppPermissionResolver.can(
      session,
      AppModule.stockBalances,
      PermissionAction.read,
    );
    final bool canReadExpenses = AppPermissionResolver.can(
      session,
      AppModule.expenses,
      PermissionAction.read,
    );
    final bool canReadExpenseEntries = AppPermissionResolver.can(
      session,
      AppModule.expenseEntries,
      PermissionAction.read,
    );
    final bool canReadReports = AppPermissionResolver.can(
      session,
      AppModule.rolePermissions,
      PermissionAction.read,
    );

    return Drawer(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'BCN Core',
                    style: Theme.of(
                      context,
                    ).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ClipRect(
                  child: ListView(
                    key: UniqueKey(),
                    clipBehavior: Clip.hardEdge,
                    padding: const EdgeInsets.only(top: 2),
                    children: <Widget>[
                      if (canReadItems)
                        _NavTile(
                          icon: Icons.inventory_2_rounded,
                          title: 'Items',
                          selected: location.startsWith('/items'),
                          onTap: () async {
                            Navigator.pop(context);
                            context.go('/items');
                          },
                        ),
                      if (canReadItemGroups)
                        _NavTile(
                          icon: Icons.category_outlined,
                          title: 'Item Groups',
                          selected: location.startsWith('/item-groups'),
                          onTap: () {
                            Navigator.pop(context);
                            context.go('/item-groups');
                          },
                        ),
                      if (canReadBrands)
                        _NavTile(
                          icon: Icons.branding_watermark_outlined,
                          title: 'Brands',
                          selected: location.startsWith('/brands'),
                          onTap: () {
                            Navigator.pop(context);
                            context.go('/brands');
                          },
                        ),
                      if (canReadWarehouses)
                        _NavTile(
                          icon: Icons.warehouse_outlined,
                          title: 'Warehouses',
                          selected: location.startsWith('/warehouses'),
                          onTap: () {
                            Navigator.pop(context);
                            context.go('/warehouses');
                          },
                        ),
                      if (canReadProfile)
                        _NavTile(
                          icon: Icons.people_alt_outlined,
                          title: 'Profile',
                          selected: location.startsWith('/profile'),
                          onTap: () {
                            Navigator.pop(context);
                            context.go('/profile');
                          },
                        ),
                      if (canReadSuppliers)
                        _NavTile(
                          icon: Icons.local_shipping_outlined,
                          title: 'Suppliers',
                          selected: location.startsWith('/suppliers'),
                          onTap: () {
                            Navigator.pop(context);
                            context.go('/suppliers');
                          },
                        ),
                      if (canReadPurchaseInvoices)
                        _NavTile(
                          icon: Icons.shopping_cart_outlined,
                          title: 'Purchase Invoice',
                          selected: location.startsWith('/purchase-invoices'),
                          onTap: () {
                            Navigator.pop(context);
                            context.go('/purchase-invoices');
                          },
                        ),
                      if (canReadModeOfPayments)
                        _NavTile(
                          icon: Icons.payments_outlined,
                          title: 'Mode of Payment',
                          selected: location.startsWith('/mode-of-payments'),
                          onTap: () {
                            Navigator.pop(context);
                            context.go('/mode-of-payments');
                          },
                        ),
                      if (canReadPosProfiles)
                        _NavTile(
                          icon: Icons.point_of_sale_outlined,
                          title: 'POS Profiles',
                          selected: location.startsWith('/pos-profiles'),
                          onTap: () {
                            Navigator.pop(context);
                            context.go('/pos-profiles');
                          },
                        ),
                      if (canReadCustomers)
                        _NavTile(
                          icon: Icons.groups_2_outlined,
                          title: 'Customers',
                          selected: location.startsWith('/customers'),
                          onTap: () {
                            Navigator.pop(context);
                            context.go('/customers');
                          },
                        ),
                      if (canReadSalesInvoices)
                        _NavTile(
                          icon: Icons.receipt_long_outlined,
                          title: 'Sales Invoice',
                          selected: location.startsWith('/sales-invoices'),
                          onTap: () {
                            Navigator.pop(context);
                            context.go('/sales-invoices');
                          },
                        ),
                      if (canReadItemPrices)
                        _NavTile(
                          icon: Icons.sell_outlined,
                          title: 'Item Price',
                          selected: location.startsWith('/item-prices'),
                          onTap: () {
                            Navigator.pop(context);
                            context.go('/item-prices');
                          },
                        ),
                      if (canReadStockBalances)
                        _NavTile(
                          icon: Icons.warehouse_outlined,
                          title: 'Stock Balance',
                          selected: location.startsWith('/stock-balances'),
                          onTap: () {
                            Navigator.pop(context);
                            context.go('/stock-balances');
                          },
                        ),
                      if (canReadExpenses)
                        _NavTile(
                          icon: Icons.list_alt_rounded,
                          title: 'Expense Types',
                          selected: location.startsWith('/expense-types'),
                          onTap: () {
                            Navigator.pop(context);
                            context.go('/expense-types');
                          },
                        ),
                      if (canReadExpenseEntries)
                        _NavTile(
                          icon: Icons.payments_outlined,
                          title: 'Expense Entries',
                          selected: location.startsWith('/expense-entries'),
                          onTap: () {
                            Navigator.pop(context);
                            context.go('/expense-entries');
                          },
                        ),
                      if (canReadReports)
                        _NavTile(
                          icon: Icons.palette_outlined,
                          title: 'Theme',
                          selected: location.startsWith('/reports/theme'),
                          onTap: () {
                            Navigator.pop(context);
                            context.go('/reports/theme');
                          },
                        ),
                      _NavTile(
                        icon: Icons.public_rounded,
                        title: 'Show in Browser',
                        selected: false,
                        onTap: () {
                          unawaited(
                            _openCurrentRouteInBrowser(
                              context,
                              ref,
                              location,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              _NavTile(
                icon: Icons.logout_rounded,
                title: 'Logout',
                selected: false,
                onTap: () async {
                  Navigator.pop(context);
                  await ref.read(authControllerProvider.notifier).logout();
                },
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: versionAsync.when(
                  data: (String version) => Text(
                    version,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  loading: () => Text(
                    'APK ...',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  error: (Object error, StackTrace stackTrace) => Text(
                    'APK -',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openCurrentRouteInBrowser(
    BuildContext context,
    WidgetRef ref,
    String location,
  ) async {
    Navigator.pop(context);
    final session = ref.read(authControllerProvider).session;
    final String? sessionBaseUrl = session?.baseUrl.trim();
    final String? baseUrl =
        sessionBaseUrl != null && sessionBaseUrl.isNotEmpty
        ? sessionBaseUrl
        : await ref.read(secureStorageServiceProvider).getPreferredBaseUrl();
    final String? resolvedBaseUrl = baseUrl?.trim();
    if (resolvedBaseUrl == null || resolvedBaseUrl.isEmpty) {
      if (context.mounted) {
        context.showAppError('Server URL is not configured.');
      }
      return;
    }

    final String browserPath = _mapAppLocationToBrowserPath(
      location,
      session?.username.trim() ?? '',
    );
    final Uri uri = Uri.parse('$resolvedBaseUrl$browserPath');
    final bool launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!context.mounted || launched) {
      return;
    }
    context.showAppError('Unable to open in browser.');
  }

  String _mapAppLocationToBrowserPath(String location, String username) {
    final String normalizedLocation = Uri.parse(location).path;
    final List<String> segments = Uri.parse(normalizedLocation).pathSegments;
    if (segments.isEmpty) {
      return '/app';
    }

    final Map<String, String> listRouteToDoctype = <String, String>{
      'items': 'item',
      'item-groups': 'item-group',
      'brands': 'brand',
      'warehouses': 'warehouse',
      'suppliers': 'supplier',
      'purchase-invoices': 'purchase-invoice',
      'mode-of-payments': 'mode-of-payment',
      'pos-profiles': 'pos-profile',
      'customers': 'customer',
      'sales-invoices': 'sales-invoice',
      'item-prices': 'item-price',
      'stock-balances': 'bin',
      'expense-types': 'bcn-expense-type',
      'expense-entries': 'bcn-expense-entry',
      'expenses': 'bcn-expense-entry',
      'profile': 'user',
    };

    final String? doctypeRoute = listRouteToDoctype[segments.first];
    if (doctypeRoute == null) {
      if (normalizedLocation.startsWith('/reports/theme')) {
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
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.icon,
    required this.title,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color selectedColor = theme.colorScheme.primary;
    final Color unselectedColor = theme.colorScheme.onSurfaceVariant
        .withValues(alpha: 0.72);
    return ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      leading: Icon(icon, color: selected ? selectedColor : unselectedColor),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
          color: selected ? selectedColor : unselectedColor,
        ),
      ),
      onTap: onTap,
    );
  }
}
