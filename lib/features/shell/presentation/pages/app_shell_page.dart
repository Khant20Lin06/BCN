import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../auth/domain/entities/session_entity.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../widgets/sidebar_drawer.dart';

class AppShellPage extends ConsumerWidget {
  const AppShellPage({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String location = GoRouterState.of(context).uri.path;
    final ThemeData theme = Theme.of(context);
    final BcnThemePalette palette = theme.bcnPalette;
    final session = ref.watch(authControllerProvider).session;
    final List<_ShellNavItem> visibleTabs = _visibleTabs(session);
    final int currentIndex = _currentIndex(location, visibleTabs);
    return Scaffold(
      drawer: const SidebarDrawer(),
      body: SafeArea(child: child),
      bottomNavigationBar: visibleTabs.isEmpty
          ? null
          : BottomNavigationBar(
              currentIndex: currentIndex,
              backgroundColor: palette.navigation,
              selectedItemColor: palette.onNavigation,
              unselectedItemColor: palette.onNavigation.withValues(alpha: 0.62),
              selectedFontSize: 12,
              unselectedFontSize: 11,
              selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
              unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500),
              onTap: (int index) => context.go(visibleTabs[index].routePath),
              items: visibleTabs
                  .map(
                    (_ShellNavItem tab) => BottomNavigationBarItem(
                      icon: Icon(tab.icon),
                      activeIcon: Icon(tab.activeIcon),
                      label: tab.label,
                    ),
                  )
                  .toList(growable: false),
            ),
    );
  }

  List<_ShellNavItem> _visibleTabs(SessionEntity? session) {
    final List<_ShellNavItem> orderedTabs = <_ShellNavItem>[
      const _ShellNavItem(
        module: AppModule.items,
        routePath: '/items',
        label: 'Home',
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
      ),
      const _ShellNavItem(
        module: AppModule.customers,
        routePath: '/customers',
        label: 'Customers',
        icon: Icons.groups_outlined,
        activeIcon: Icons.groups_rounded,
      ),
      const _ShellNavItem(
        module: AppModule.salesInvoices,
        routePath: '/sales-invoices',
        label: 'Sales',
        icon: Icons.receipt_long_outlined,
        activeIcon: Icons.receipt_long_rounded,
      ),
      const _ShellNavItem(
        module: AppModule.stockBalances,
        routePath: '/stock-balances',
        label: 'Stock',
        icon: Icons.warehouse_outlined,
        activeIcon: Icons.warehouse_rounded,
      ),
      const _ShellNavItem(
        module: AppModule.expenseEntries,
        routePath: '/expenses',
        label: 'Expenses',
        icon: Icons.payments_outlined,
        activeIcon: Icons.payments_rounded,
      ),
    ];

    return orderedTabs
        .where(
          (_ShellNavItem tab) => AppPermissionResolver.can(
            session,
            tab.module,
            PermissionAction.read,
          ),
        )
        .take(5)
        .toList(growable: false);
  }

  int _currentIndex(String location, List<_ShellNavItem> visibleTabs) {
    if (visibleTabs.isEmpty) {
      return 0;
    }

    final int matchedIndex = visibleTabs.indexWhere(
      (_ShellNavItem tab) => location == tab.routePath || location.startsWith(
        '${tab.routePath}/',
      ),
    );
    return matchedIndex >= 0 ? matchedIndex : 0;
  }
}

class _ShellNavItem {
  const _ShellNavItem({
    required this.module,
    required this.routePath,
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final AppModule module;
  final String routePath;
  final String label;
  final IconData icon;
  final IconData activeIcon;
}
