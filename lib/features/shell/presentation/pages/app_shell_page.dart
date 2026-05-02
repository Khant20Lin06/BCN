import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/navigation/app_navigation_config.dart';
import '../../../../app/navigation/role_navigation_policy.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/app_localizations_x.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../pos/presentation/controllers/pos_user_info_prompt_controller.dart';
import '../widgets/sidebar_drawer.dart';

class AppShellPage extends ConsumerWidget {
  const AppShellPage({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String location = GoRouterState.of(context).uri.path;
    final ThemeData theme = Theme.of(context);
    final BcnThemePalette palette = theme.bcnPalette;
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final session = ref.watch(authControllerProvider).session;
    final List<AppNavigationItem> visibleTabs = RoleNavigationPolicy
        .visibleShellTabs(session);
    final int currentIndex = RoleNavigationPolicy.currentShellTabIndex(
      location,
      visibleTabs,
    );

    void handleTabTap(int index) {
      final AppNavigationItem tappedTab = visibleTabs[index];
      final bool isCurrentTab = index == currentIndex;
      final bool isPosTab =
          tappedTab.routePath == AppNavigationConfig.posRoute;
      if (isPosTab && isCurrentTab) {
        ref.read(posUserInfoPromptTokenProvider.notifier).state += 1;
        if (location != AppNavigationConfig.posRoute) {
          context.go(AppNavigationConfig.posRoute);
        }
        return;
      }
      context.go(tappedTab.routePath);
    }

    return Scaffold(
      drawer: const SidebarDrawer(),
      body: SafeArea(child: child),
      bottomNavigationBar: visibleTabs.isEmpty
          ? null
          : BottomNavigationBar(
              currentIndex: currentIndex,
              type: BottomNavigationBarType.fixed,
              backgroundColor: palette.navigation,
              selectedItemColor: palette.onNavigation,
              unselectedItemColor: palette.onNavigation.withValues(alpha: 0.62),
              selectedFontSize: 12,
              unselectedFontSize: 11,
              selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
              unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500),
              onTap: handleTabTap,
              items: visibleTabs
                  .map(
                    (AppNavigationItem tab) => BottomNavigationBarItem(
                      icon: Icon(tab.icon),
                      activeIcon: Icon(tab.activeIcon),
                      label: l10n.navigationLabelForRoute(
                        tab.routePath,
                        fallback: tab.label,
                      ),
                    ),
                  )
                  .toList(growable: false),
            ),
    );
  }
}
