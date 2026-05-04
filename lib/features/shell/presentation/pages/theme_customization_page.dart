import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/navigation/app_navigation_config.dart';
import '../../../../app/navigation/role_navigation_policy.dart';
import '../../../../app/theme/theme_customization.dart';
import '../../../../app/theme/theme_customization_controller.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/app_localizations_x.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../widgets/theme_color_picker_sheet.dart';
import '../widgets/theme_color_section_card.dart';
import '../widgets/theme_preview_panel.dart';

class ThemeCustomizationPage extends ConsumerStatefulWidget {
  const ThemeCustomizationPage({super.key});

  @override
  ConsumerState<ThemeCustomizationPage> createState() =>
      _ThemeCustomizationPageState();
}

class _ThemeCustomizationPageState
    extends ConsumerState<ThemeCustomizationPage> {
  void _handleBack() {
    final GoRouter router = GoRouter.of(context);
    if (router.canPop()) {
      context.pop();
      return;
    }

    final session = ref.read(authControllerProvider).session;
    final String fallbackLocation = session == null
        ? AppNavigationConfig.authGateRoute
        : RoleNavigationPolicy.firstAllowedHome(session);
    context.go(fallbackLocation);
  }

  Future<void> _addColor(ThemeColorSection section) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThemeCustomization settings = ref.read(
      themeCustomizationControllerProvider,
    );
    final String? pickedHex = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext context) {
        return ThemeColorPickerSheet(
          section: section,
          initialHex: settings.selectedHexFor(section),
        );
      },
    );
    if (!mounted || pickedHex == null) {
      return;
    }

    await ref
        .read(themeCustomizationControllerProvider.notifier)
        .addCustomColor(section, pickedHex);
    if (!mounted) {
      return;
    }
    final String sectionLabel = l10n.localizedThemeColorSectionLabel(section);
    context.showAppSuccess(l10n.themeColorUpdatedMessage(sectionLabel));
  }

  Future<void> _resetTheme() async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    await ref.read(themeCustomizationControllerProvider.notifier).reset();
    if (!mounted) {
      return;
    }
    context.showAppInfo(l10n.themeResetToDefaultColorsMessage);
  }

  Future<void> _removeColor(ThemeColorSection section, String hex) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    await ref
        .read(themeCustomizationControllerProvider.notifier)
        .removeCustomColor(section, hex);
    if (!mounted) {
      return;
    }
    final String sectionLabel = l10n.localizedThemeColorSectionLabel(section);
    context.showAppInfo(l10n.themeColorRemovedMessage(sectionLabel));
  }

  Future<void> _selectColor(ThemeColorSection section, String hex) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    await ref
        .read(themeCustomizationControllerProvider.notifier)
        .selectColor(section, hex);
    if (!mounted) {
      return;
    }
    final String sectionLabel = l10n.localizedThemeColorSectionLabel(section);
    context.showAppInfo(l10n.themeSectionUpdatedMessage(sectionLabel));
  }

  @override
  Widget build(BuildContext context) {
    final ThemeCustomization settings = ref.watch(
      themeCustomizationControllerProvider,
    );
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: theme.colorScheme.surfaceContainer,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
              child: Row(
                children: <Widget>[
                  IconButton(
                    onPressed: _handleBack,
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      l10n.themeStudioTitleLabel,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _resetTheme,
                    child: Text(l10n.resetLabel),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: <Widget>[
                  ThemePreviewPanel(settings: settings),
                  const SizedBox(height: 16),
                  Text(
                    l10n.themeChoosePresetOrCustomDescriptionLabel,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  for (final ThemeColorSection section in ThemeColorSection.values)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: ThemeColorSectionCard(
                        section: section,
                        settings: settings,
                        onSelect: (String hex) => _selectColor(section, hex),
                        onAdd: () => _addColor(section),
                        onRemove: (String hex) => _removeColor(section, hex),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
