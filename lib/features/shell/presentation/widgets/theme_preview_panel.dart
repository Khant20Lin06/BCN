import 'package:flutter/material.dart';

import '../../../../app/theme/theme_customization.dart';
import '../../../../l10n/app_localizations.dart';

class ThemePreviewPanel extends StatelessWidget {
  const ThemePreviewPanel({
    super.key,
    required this.settings,
  });

  final ThemeCustomization settings;

  @override
  Widget build(BuildContext context) {
    return _ThemePreviewCard(
      backgroundColor: colorFromHex(settings.backgroundHex),
      surfaceColor: colorFromHex(settings.surfaceHex),
      borderColor: colorFromHex(settings.borderHex),
      mutedTextColor: colorFromHex(settings.mutedTextHex),
      activeColor: colorFromHex(settings.activeHex),
      inputFillColor: colorFromHex(settings.inputFillHex),
      successColor: colorFromHex(settings.successHex),
      warningColor: colorFromHex(settings.warningHex),
      errorColor: colorFromHex(settings.errorHex),
      tableHeaderColor: colorFromHex(settings.tableHeaderHex),
      inactiveColor: colorFromHex(settings.inactiveHex),
      iconAccentColor: colorFromHex(settings.iconAccentHex),
      overlayColor: colorFromHex(settings.overlayHex),
      navigationColor: colorFromHex(settings.navigationHex),
      buttonColor: colorFromHex(settings.buttonHex),
      primaryColor: colorFromHex(settings.primaryHex),
    );
  }
}

class _ThemePreviewCard extends StatelessWidget {
  const _ThemePreviewCard({
    required this.backgroundColor,
    required this.surfaceColor,
    required this.borderColor,
    required this.mutedTextColor,
    required this.activeColor,
    required this.inputFillColor,
    required this.successColor,
    required this.warningColor,
    required this.errorColor,
    required this.tableHeaderColor,
    required this.inactiveColor,
    required this.iconAccentColor,
    required this.overlayColor,
    required this.navigationColor,
    required this.buttonColor,
    required this.primaryColor,
  });

  final Color backgroundColor;
  final Color surfaceColor;
  final Color borderColor;
  final Color mutedTextColor;
  final Color activeColor;
  final Color inputFillColor;
  final Color successColor;
  final Color warningColor;
  final Color errorColor;
  final Color tableHeaderColor;
  final Color inactiveColor;
  final Color iconAccentColor;
  final Color overlayColor;
  final Color navigationColor;
  final Color buttonColor;
  final Color primaryColor;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final Color onNavigation =
        ThemeData.estimateBrightnessForColor(navigationColor) == Brightness.dark
        ? Colors.white
        : const Color(0xFF10233B);
    final Color onButton =
        ThemeData.estimateBrightnessForColor(buttonColor) == Brightness.dark
        ? Colors.white
        : const Color(0xFF10233B);
    final Color onActive =
        ThemeData.estimateBrightnessForColor(activeColor) == Brightness.dark
        ? Colors.white
        : const Color(0xFF10233B);
    final Color onSuccess =
        ThemeData.estimateBrightnessForColor(successColor) == Brightness.dark
        ? Colors.white
        : const Color(0xFF10233B);
    final Color onWarning =
        ThemeData.estimateBrightnessForColor(warningColor) == Brightness.dark
        ? Colors.white
        : const Color(0xFF10233B);
    final Color onError =
        ThemeData.estimateBrightnessForColor(errorColor) == Brightness.dark
        ? Colors.white
        : const Color(0xFF10233B);
    final Color onTableHeader =
        ThemeData.estimateBrightnessForColor(tableHeaderColor) ==
            Brightness.dark
        ? Colors.white
        : const Color(0xFF10233B);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l10n.themeLivePreviewLabel,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderColor.withValues(alpha: 0.82)),
            ),
            child: Column(
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: navigationColor,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(17),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(Icons.menu_rounded, color: onNavigation),
                      const SizedBox(width: 10),
                      Text(
                        l10n.themePreviewHeaderNavbarLabel,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: onNavigation,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: <Widget>[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: surfaceColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: borderColor),
                        ),
                        child: Text(
                          l10n.themePreviewBackgroundContentAreaLabel,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: primaryColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: inputFillColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: borderColor),
                        ),
                        child: Text(
                          l10n.themePreviewInputFillLabel,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: mutedTextColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: activeColor,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                l10n.themeSelectedLabel,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: onActive,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              l10n.themeMutedTextPreviewLabel,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: mutedTextColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          _StatusPreviewChip(
                            label: l10n.themeSectionSuccessLabel,
                            color: successColor,
                            onColor: onSuccess,
                          ),
                          _StatusPreviewChip(
                            label: l10n.themeSectionWarningLabel,
                            color: warningColor,
                            onColor: onWarning,
                          ),
                          _StatusPreviewChip(
                            label: l10n.themeSectionErrorLabel,
                            color: errorColor,
                            onColor: onError,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: tableHeaderColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          l10n.themeTableHeaderPreviewLabel,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: onTableHeader,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          Icon(Icons.palette_rounded, color: iconAccentColor),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              l10n.themeIconAccentPreviewLabel,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: mutedTextColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            l10n.themeSectionInactiveLabel,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: inactiveColor,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: buttonColor,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              l10n.themeSectionButtonLabel,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: onButton,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: overlayColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          l10n.themeOverlayScrimPreviewLabel,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: navigationColor,
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(17),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: <Widget>[
                      Icon(Icons.home_rounded, color: onNavigation),
                      Icon(Icons.inventory_2_rounded, color: onNavigation),
                      Icon(Icons.analytics_rounded, color: onNavigation),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPreviewChip extends StatelessWidget {
  const _StatusPreviewChip({
    required this.label,
    required this.color,
    required this.onColor,
  });

  final String label;
  final Color color;
  final Color onColor;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: theme.textTheme.bodySmall?.copyWith(
          color: onColor,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
