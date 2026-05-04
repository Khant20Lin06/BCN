import 'package:flutter/material.dart';

import '../../../../app/theme/theme_customization.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/app_localizations_x.dart';

class ThemeColorPickerSheet extends StatefulWidget {
  const ThemeColorPickerSheet({
    super.key,
    required this.section,
    required this.initialHex,
  });

  final ThemeColorSection section;
  final String initialHex;

  @override
  State<ThemeColorPickerSheet> createState() => _ThemeColorPickerSheetState();
}

class _ThemeColorPickerSheetState extends State<ThemeColorPickerSheet> {
  late HSVColor _color;

  @override
  void initState() {
    super.initState();
    _color = HSVColor.fromColor(colorFromHex(widget.initialHex));
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final Color selectedColor = _color.toColor();
    final String selectedHex = hexFromColor(selectedColor);
    final String sectionLabel = l10n.localizedThemeColorSectionLabel(
      widget.section,
    );

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.themePickerTitleLabel(sectionLabel),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.themePickerDescriptionLabel,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: selectedColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest
                          .withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: theme.colorScheme.outlineVariant),
                    ),
                    child: Text(
                      selectedHex,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _SaturationValuePicker(
              color: _color,
              onChanged: (HSVColor nextColor) {
                setState(() {
                  _color = nextColor;
                });
              },
            ),
            const SizedBox(height: 16),
            _HueSlider(
              hue: _color.hue,
              onChanged: (double hue) {
                setState(() {
                  _color = _color.withHue(hue);
                });
              },
            ),
            const SizedBox(height: 18),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.cancelLabel),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(selectedHex),
                    child: Text(l10n.themeAddColorLabel),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SaturationValuePicker extends StatelessWidget {
  const _SaturationValuePicker({
    required this.color,
    required this.onChanged,
  });

  final HSVColor color;
  final ValueChanged<HSVColor> onChanged;

  void _updateColor(BoxConstraints constraints, Offset localPosition) {
    final double width = constraints.maxWidth;
    final double height = 180;
    final double clampedX = localPosition.dx.clamp(0, width);
    final double clampedY = localPosition.dy.clamp(0, height);
    final double saturation = width <= 0 ? color.saturation : clampedX / width;
    final double value = height <= 0 ? color.value : 1 - (clampedY / height);
    onChanged(
      color.withSaturation(saturation.clamp(0, 1)).withValue(
        value.clamp(0, 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Color baseHueColor = HSVColor.fromAHSV(1, color.hue, 1, 1).toColor();

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        final double selectorLeft = color.saturation * width;
        final double selectorTop = (1 - color.value) * 180;

        return GestureDetector(
          onTapDown: (TapDownDetails details) {
            _updateColor(constraints, details.localPosition);
          },
          onPanStart: (DragStartDetails details) {
            _updateColor(constraints, details.localPosition);
          },
          onPanUpdate: (DragUpdateDetails details) {
            _updateColor(constraints, details.localPosition);
          },
          child: Stack(
            children: <Widget>[
              Container(
                height: 180,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: baseHueColor,
                ),
              ),
              Container(
                height: 180,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(
                    colors: <Color>[Colors.white, Colors.transparent],
                  ),
                ),
              ),
              Container(
                height: 180,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[Colors.transparent, Colors.black],
                  ),
                ),
              ),
              Positioned(
                left: selectorLeft.clamp(12, width - 12) - 12,
                top: selectorTop.clamp(12, 168) - 12,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2.4),
                    boxShadow: const <BoxShadow>[
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HueSlider extends StatelessWidget {
  const _HueSlider({
    required this.hue,
    required this.onChanged,
  });

  final double hue;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;

        void update(Offset localPosition) {
          final double clampedX = localPosition.dx.clamp(0, width);
          final double nextHue = width <= 0 ? hue : (clampedX / width) * 360;
          onChanged(nextHue.clamp(0, 360));
        }

        return GestureDetector(
          onTapDown: (TapDownDetails details) => update(details.localPosition),
          onPanStart: (DragStartDetails details) => update(details.localPosition),
          onPanUpdate: (DragUpdateDetails details) => update(details.localPosition),
          child: Stack(
            children: <Widget>[
              Container(
                height: 22,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  gradient: const LinearGradient(
                    colors: <Color>[
                      Colors.red,
                      Colors.yellow,
                      Colors.green,
                      Colors.cyan,
                      Colors.blue,
                      Colors.purple,
                      Colors.red,
                    ],
                  ),
                ),
              ),
              Positioned(
                left: ((hue / 360) * width).clamp(11, width - 11) - 11,
                top: -1,
                child: Container(
                  width: 22,
                  height: 24,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                    boxShadow: const <BoxShadow>[
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
