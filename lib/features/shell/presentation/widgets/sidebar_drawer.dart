import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/navigation/app_navigation_config.dart';
import '../../../../app/navigation/role_navigation_policy.dart';
import '../../../../core/feedback/app_feedback.dart';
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
    final List<AppNavigationItem> drawerItems = RoleNavigationPolicy
        .visibleDrawerItems(session);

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
                      for (final AppNavigationItem item in drawerItems)
                        _NavTile(
                          icon: item.icon,
                          title: item.label,
                          selected: item.matches(location),
                          onTap: () {
                            Navigator.pop(context);
                            context.go(item.routePath);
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

    final String browserPath = RoleNavigationPolicy.browserPathForLocation(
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
