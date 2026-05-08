import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/localization/app_locale_controller.dart';
import '../../../../app/navigation/app_navigation_config.dart';
import '../../../../app/navigation/role_navigation_policy.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/app_localizations_x.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../standalone_receipt/presentation/controllers/standalone_receipt_visibility_provider.dart';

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
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final Locale locale = ref.watch(appLocaleControllerProvider);
    final session = ref.watch(authControllerProvider).session;
    final bool showStandaloneReceiptForm =
        ref.watch(standaloneReceiptVisibilityProvider).valueOrNull ?? false;
    final List<AppNavigationItem> drawerItems = RoleNavigationPolicy
        .visibleDrawerItems(
          session,
          showStandaloneReceiptForm: showStandaloneReceiptForm,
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
                      for (final AppNavigationItem item in drawerItems)
                        _NavTile(
                          icon: item.icon,
                          title: l10n.navigationLabelForRoute(
                            item.routePath,
                            fallback: item.label,
                          ),
                          selected: item.matches(location),
                          onTap: () {
                            Navigator.pop(context);
                            context.go(item.routePath);
                          },
                        ),
                      _NavTile(
                        icon: Icons.public_rounded,
                        title: l10n.goToWebsiteLabel,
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
                title: l10n.logoutLabel,
                selected: false,
                onTap: () async {
                  Navigator.pop(context);
                  await ref.read(authControllerProvider.notifier).logout();
                },
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text(
                  l10n.languageLabel,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: <Widget>[
                    ChoiceChip(
                      label: Text(l10n.languageEnglishShort),
                      selected:
                          locale.languageCode ==
                          AppLocaleController.english.languageCode,
                      onSelected: (_) async {
                        await ref
                            .read(appLocaleControllerProvider.notifier)
                            .useEnglish();
                      },
                    ),
                    ChoiceChip(
                      label: Text(l10n.languageMyanmarShort),
                      selected:
                          locale.languageCode ==
                          AppLocaleController.myanmar.languageCode,
                      onSelected: (_) async {
                        await ref
                            .read(appLocaleControllerProvider.notifier)
                            .useMyanmar();
                      },
                    ),
                  ],
                ),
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
        context.showAppError(
          AppLocalizations.of(context)!.serverUrlNotConfiguredMessage,
        );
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
    context.showAppError(
      AppLocalizations.of(context)!.unableToOpenInBrowserMessage,
    );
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
