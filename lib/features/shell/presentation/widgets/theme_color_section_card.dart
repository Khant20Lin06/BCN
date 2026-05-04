import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/theme_customization.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/app_localizations_x.dart';

class ThemeColorSectionCard extends StatelessWidget {
  const ThemeColorSectionCard({
    super.key,
    required this.section,
    required this.settings,
    required this.onSelect,
    required this.onAdd,
    required this.onRemove,
  });

  final ThemeColorSection section;
  final ThemeCustomization settings;
  final ValueChanged<String> onSelect;
  final VoidCallback onAdd;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final String selectedHex = settings.selectedHexFor(section);
    final List<String> defaultColors = settings.defaultColorsFor(section);
    final bool canDeleteSelected = !defaultColors.contains(
      normalizeHex(selectedHex),
    );
    final BcnThemePalette palette = context.bcnPalette;
    final String sectionLabel = l10n.localizedThemeColorSectionLabel(section);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  sectionLabel,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              for (final String hex in settings.colorsFor(section))
                _ColorSwatchButton(
                  hex: hex,
                  selected: normalizeHex(hex) == normalizeHex(selectedHex),
                  removable: !defaultColors.contains(normalizeHex(hex)),
                  onTap: () => onSelect(hex),
                  onRemove: () => onRemove(hex),
                ),
            ],
          ),
          if (canDeleteSelected) ...<Widget>[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: () => onRemove(selectedHex),
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: Text(l10n.themeDeleteSelectedColorLabel),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: palette.authCardBackground,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: palette.authInputBorder),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: colorFromHex(selectedHex),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: palette.authCardBorder),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.themePickCustomColorLabel,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.themePickCustomColorDescriptionLabel,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.authTextMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  onPressed: onAdd,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(110, 54),
                    backgroundColor: palette.button,
                    foregroundColor: palette.onButton,
                  ),
                  child: Text(l10n.themePickColorLabel),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ColorSwatchButton extends StatelessWidget {
  const _ColorSwatchButton({
    required this.hex,
    required this.selected,
    required this.removable,
    required this.onTap,
    required this.onRemove,
  });

  final String hex;
  final bool selected;
  final bool removable;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color color = colorFromHex(hex);
    final Color borderColor = selected
        ? theme.colorScheme.primary
        : theme.colorScheme.outlineVariant;

    return SizedBox(
      width: 58,
      height: 58,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Positioned.fill(
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onTap,
              child: Container(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: borderColor,
                    width: selected ? 2.4 : 1.2,
                  ),
                  boxShadow: selected
                      ? <BoxShadow>[
                          BoxShadow(
                            color: theme.colorScheme.primary.withValues(
                              alpha: 0.16,
                            ),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: selected
                    ? Icon(
                        Icons.check_rounded,
                        color: ThemeData.estimateBrightnessForColor(color) ==
                                Brightness.dark
                            ? Colors.white
                            : const Color(0xFF10233B),
                      )
                    : null,
              ),
            ),
          ),
          if (removable)
            Positioned(
              top: -6,
              right: -6,
              child: Material(
                color: theme.colorScheme.error,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onRemove,
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: Icon(
                      Icons.close_rounded,
                      size: 14,
                      color: theme.colorScheme.onError,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
