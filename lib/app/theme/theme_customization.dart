import 'package:flutter/material.dart';

enum ThemeColorSection {
  primary,
  background,
  surface,
  border,
  mutedText,
  active,
  inputFill,
  success,
  warning,
  error,
  tableHeader,
  inactive,
  iconAccent,
  overlay,
  navigation,
  button,
}

extension ThemeColorSectionX on ThemeColorSection {
  String get key {
    switch (this) {
      case ThemeColorSection.primary:
        return 'primary';
      case ThemeColorSection.background:
        return 'background';
      case ThemeColorSection.surface:
        return 'surface';
      case ThemeColorSection.border:
        return 'border';
      case ThemeColorSection.mutedText:
        return 'mutedText';
      case ThemeColorSection.active:
        return 'active';
      case ThemeColorSection.inputFill:
        return 'inputFill';
      case ThemeColorSection.success:
        return 'success';
      case ThemeColorSection.warning:
        return 'warning';
      case ThemeColorSection.error:
        return 'error';
      case ThemeColorSection.tableHeader:
        return 'tableHeader';
      case ThemeColorSection.inactive:
        return 'inactive';
      case ThemeColorSection.iconAccent:
        return 'iconAccent';
      case ThemeColorSection.overlay:
        return 'overlay';
      case ThemeColorSection.navigation:
        return 'navigation';
      case ThemeColorSection.button:
        return 'button';
    }
  }

  String get label {
    switch (this) {
      case ThemeColorSection.primary:
        return 'Color';
      case ThemeColorSection.background:
        return 'Background';
      case ThemeColorSection.surface:
        return 'Surface / Card';
      case ThemeColorSection.border:
        return 'Border / Outline';
      case ThemeColorSection.mutedText:
        return 'Muted Text';
      case ThemeColorSection.active:
        return 'Selected / Active';
      case ThemeColorSection.inputFill:
        return 'Input Fill';
      case ThemeColorSection.success:
        return 'Success';
      case ThemeColorSection.warning:
        return 'Warning';
      case ThemeColorSection.error:
        return 'Error';
      case ThemeColorSection.tableHeader:
        return 'Table Header';
      case ThemeColorSection.inactive:
        return 'Disabled / Inactive';
      case ThemeColorSection.iconAccent:
        return 'Icon / Accent';
      case ThemeColorSection.overlay:
        return 'Overlay / Scrim';
      case ThemeColorSection.navigation:
        return 'Footer & Header Navbar';
      case ThemeColorSection.button:
        return 'Button';
    }
  }
}

class ThemeCustomization {
  const ThemeCustomization({
    required this.primaryHex,
    required this.backgroundHex,
    required this.surfaceHex,
    required this.borderHex,
    required this.mutedTextHex,
    required this.activeHex,
    required this.inputFillHex,
    required this.successHex,
    required this.warningHex,
    required this.errorHex,
    required this.tableHeaderHex,
    required this.inactiveHex,
    required this.iconAccentHex,
    required this.overlayHex,
    required this.navigationHex,
    required this.buttonHex,
    required this.palettes,
  });

  factory ThemeCustomization.defaults() {
    return ThemeCustomization(
      primaryHex: '#173A63',
      backgroundHex: '#F3F6FB',
      surfaceHex: '#FFFFFF',
      borderHex: '#C9D4E3',
      mutedTextHex: '#6C7C90',
      activeHex: '#173A63',
      inputFillHex: '#EDF3FA',
      successHex: '#2EAD61',
      warningHex: '#E39A22',
      errorHex: '#D84B4B',
      tableHeaderHex: '#DDE8F5',
      inactiveHex: '#8FA0B5',
      iconAccentHex: '#58779A',
      overlayHex: '#8010233B',
      navigationHex: '#173A63',
      buttonHex: '#173A63',
      palettes: <String, List<String>>{
        ThemeColorSection.primary.key: const <String>[
          '#173A63',
          '#214E88',
          '#2C5A8F',
          '#335C81',
          '#0F2D4D',
        ],
        ThemeColorSection.background.key: const <String>[
          '#F3F6FB',
          '#EEF3F9',
          '#E8EEF6',
          '#F7F9FC',
          '#FFFFFF',
        ],
        ThemeColorSection.surface.key: const <String>[
          '#FFFFFF',
          '#F9FBFF',
          '#EEF4FA',
          '#EAEFF5',
          '#F6F8FC',
        ],
        ThemeColorSection.border.key: const <String>[
          '#C9D4E3',
          '#B8C6D8',
          '#9FB2C7',
          '#DCE5F0',
          '#7F95AB',
        ],
        ThemeColorSection.mutedText.key: const <String>[
          '#6C7C90',
          '#7E8EA2',
          '#55667B',
          '#8C9AAF',
          '#4C5D71',
        ],
        ThemeColorSection.active.key: const <String>[
          '#173A63',
          '#214E88',
          '#2F6FB2',
          '#1B5C9C',
          '#0F2D4D',
        ],
        ThemeColorSection.inputFill.key: const <String>[
          '#EDF3FA',
          '#E8EEF6',
          '#F3F6FB',
          '#E3EBF4',
          '#D9E5F2',
        ],
        ThemeColorSection.success.key: const <String>[
          '#2EAD61',
          '#249151',
          '#46BF77',
          '#1B7F43',
          '#5CC98B',
        ],
        ThemeColorSection.warning.key: const <String>[
          '#E39A22',
          '#D18300',
          '#F3AF3D',
          '#B96E00',
          '#F7C56B',
        ],
        ThemeColorSection.error.key: const <String>[
          '#D84B4B',
          '#C43838',
          '#E76B6B',
          '#A92A2A',
          '#F18B8B',
        ],
        ThemeColorSection.tableHeader.key: const <String>[
          '#DDE8F5',
          '#D3E0EF',
          '#C5D5E8',
          '#E7EEF8',
          '#B8CAE1',
        ],
        ThemeColorSection.inactive.key: const <String>[
          '#8FA0B5',
          '#7F90A5',
          '#A2B1C3',
          '#6E8096',
          '#B2BFCE',
        ],
        ThemeColorSection.iconAccent.key: const <String>[
          '#58779A',
          '#4B6888',
          '#6C89AB',
          '#365470',
          '#7E97B6',
        ],
        ThemeColorSection.overlay.key: const <String>[
          '#8010233B',
          '#66173A63',
          '#99203050',
          '#73284365',
          '#8C0F1D30',
        ],
        ThemeColorSection.navigation.key: const <String>[
          '#173A63',
          '#102A47',
          '#1F4878',
          '#2A4D77',
          '#0C2139',
        ],
        ThemeColorSection.button.key: const <String>[
          '#173A63',
          '#214E88',
          '#2C5A8F',
          '#335C81',
          '#0F2D4D',
        ],
      },
    );
  }

  final String primaryHex;
  final String backgroundHex;
  final String surfaceHex;
  final String borderHex;
  final String mutedTextHex;
  final String activeHex;
  final String inputFillHex;
  final String successHex;
  final String warningHex;
  final String errorHex;
  final String tableHeaderHex;
  final String inactiveHex;
  final String iconAccentHex;
  final String overlayHex;
  final String navigationHex;
  final String buttonHex;
  final Map<String, List<String>> palettes;

  List<String> defaultColorsFor(ThemeColorSection section) {
    return List<String>.from(
      ThemeCustomization.defaults().palettes[section.key] ?? const <String>[],
      growable: false,
    ).map(normalizeHex).toList(growable: false);
  }

  List<String> colorsFor(ThemeColorSection section) {
    final List<String> existing = palettes[section.key] ?? const <String>[];
    final String selectedHex = selectedHexFor(section);
    final List<String> merged = <String>{
      for (final String value in existing) normalizeHex(value),
      normalizeHex(selectedHex),
    }.toList(growable: false);
    return merged;
  }

  String selectedHexFor(ThemeColorSection section) {
    switch (section) {
      case ThemeColorSection.primary:
        return primaryHex;
      case ThemeColorSection.background:
        return backgroundHex;
      case ThemeColorSection.surface:
        return surfaceHex;
      case ThemeColorSection.border:
        return borderHex;
      case ThemeColorSection.mutedText:
        return mutedTextHex;
      case ThemeColorSection.active:
        return activeHex;
      case ThemeColorSection.inputFill:
        return inputFillHex;
      case ThemeColorSection.success:
        return successHex;
      case ThemeColorSection.warning:
        return warningHex;
      case ThemeColorSection.error:
        return errorHex;
      case ThemeColorSection.tableHeader:
        return tableHeaderHex;
      case ThemeColorSection.inactive:
        return inactiveHex;
      case ThemeColorSection.iconAccent:
        return iconAccentHex;
      case ThemeColorSection.overlay:
        return overlayHex;
      case ThemeColorSection.navigation:
        return navigationHex;
      case ThemeColorSection.button:
        return buttonHex;
    }
  }

  ThemeCustomization copyWith({
    String? primaryHex,
    String? backgroundHex,
    String? surfaceHex,
    String? borderHex,
    String? mutedTextHex,
    String? activeHex,
    String? inputFillHex,
    String? successHex,
    String? warningHex,
    String? errorHex,
    String? tableHeaderHex,
    String? inactiveHex,
    String? iconAccentHex,
    String? overlayHex,
    String? navigationHex,
    String? buttonHex,
    Map<String, List<String>>? palettes,
  }) {
    return ThemeCustomization(
      primaryHex: normalizeHex(primaryHex ?? this.primaryHex),
      backgroundHex: normalizeHex(backgroundHex ?? this.backgroundHex),
      surfaceHex: normalizeHex(surfaceHex ?? this.surfaceHex),
      borderHex: normalizeHex(borderHex ?? this.borderHex),
      mutedTextHex: normalizeHex(mutedTextHex ?? this.mutedTextHex),
      activeHex: normalizeHex(activeHex ?? this.activeHex),
      inputFillHex: normalizeHex(inputFillHex ?? this.inputFillHex),
      successHex: normalizeHex(successHex ?? this.successHex),
      warningHex: normalizeHex(warningHex ?? this.warningHex),
      errorHex: normalizeHex(errorHex ?? this.errorHex),
      tableHeaderHex: normalizeHex(tableHeaderHex ?? this.tableHeaderHex),
      inactiveHex: normalizeHex(inactiveHex ?? this.inactiveHex),
      iconAccentHex: normalizeHex(iconAccentHex ?? this.iconAccentHex),
      overlayHex: normalizeHex(overlayHex ?? this.overlayHex),
      navigationHex: normalizeHex(navigationHex ?? this.navigationHex),
      buttonHex: normalizeHex(buttonHex ?? this.buttonHex),
      palettes: palettes ?? this.palettes,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'primaryHex': normalizeHex(primaryHex),
      'backgroundHex': normalizeHex(backgroundHex),
      'surfaceHex': normalizeHex(surfaceHex),
      'borderHex': normalizeHex(borderHex),
      'mutedTextHex': normalizeHex(mutedTextHex),
      'activeHex': normalizeHex(activeHex),
      'inputFillHex': normalizeHex(inputFillHex),
      'successHex': normalizeHex(successHex),
      'warningHex': normalizeHex(warningHex),
      'errorHex': normalizeHex(errorHex),
      'tableHeaderHex': normalizeHex(tableHeaderHex),
      'inactiveHex': normalizeHex(inactiveHex),
      'iconAccentHex': normalizeHex(iconAccentHex),
      'overlayHex': normalizeHex(overlayHex),
      'navigationHex': normalizeHex(navigationHex),
      'buttonHex': normalizeHex(buttonHex),
      'palettes': palettes.map(
        (String key, List<String> value) => MapEntry<String, dynamic>(
          key,
          value.map(normalizeHex).toList(growable: false),
        ),
      ),
    };
  }

  factory ThemeCustomization.fromJson(Map<String, dynamic> json) {
    final ThemeCustomization defaults = ThemeCustomization.defaults();
    final Map<String, dynamic> rawPalettes =
        (json['palettes'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
    final Map<String, List<String>> palettes = <String, List<String>>{
      for (final ThemeColorSection section in ThemeColorSection.values)
        section.key: <String>{
          ...defaults.colorsFor(section),
          ...((rawPalettes[section.key] as List<dynamic>?) ?? const <dynamic>[])
              .map((dynamic value) => normalizeHex(value.toString()))
              .where((String value) => isValidHex(value)),
        }.toList(growable: false),
    };

    return ThemeCustomization(
      primaryHex: _readColor(json['primaryHex'], defaults.primaryHex),
      backgroundHex: _readColor(json['backgroundHex'], defaults.backgroundHex),
      surfaceHex: _readColor(json['surfaceHex'], defaults.surfaceHex),
      borderHex: _readColor(json['borderHex'], defaults.borderHex),
      mutedTextHex: _readColor(json['mutedTextHex'], defaults.mutedTextHex),
      activeHex: _readColor(json['activeHex'], defaults.activeHex),
      inputFillHex: _readColor(json['inputFillHex'], defaults.inputFillHex),
      successHex: _readColor(json['successHex'], defaults.successHex),
      warningHex: _readColor(json['warningHex'], defaults.warningHex),
      errorHex: _readColor(json['errorHex'], defaults.errorHex),
      tableHeaderHex: _readColor(json['tableHeaderHex'], defaults.tableHeaderHex),
      inactiveHex: _readColor(json['inactiveHex'], defaults.inactiveHex),
      iconAccentHex: _readColor(json['iconAccentHex'], defaults.iconAccentHex),
      overlayHex: _readColor(json['overlayHex'], defaults.overlayHex),
      navigationHex: _readColor(json['navigationHex'], defaults.navigationHex),
      buttonHex: _readColor(json['buttonHex'], defaults.buttonHex),
      palettes: palettes,
    );
  }

  static String _readColor(dynamic raw, String fallback) {
    final String candidate = normalizeHex((raw ?? '').toString());
    return isValidHex(candidate) ? candidate : fallback;
  }
}

String normalizeHex(String raw) {
  String value = raw.trim().toUpperCase();
  if (!value.startsWith('#')) {
    value = '#$value';
  }
  if (value.length == 7 || value.length == 9) {
    return value;
  }
  return value;
}

bool isValidHex(String raw) {
  final String value = normalizeHex(raw);
  return RegExp(r'^#([0-9A-F]{6}|[0-9A-F]{8})$').hasMatch(value);
}

String hexFromColor(Color color, {bool includeAlpha = false}) {
  final String rgb = color
      .toARGB32()
      .toRadixString(16)
      .toUpperCase()
      .padLeft(8, '0');
  if (includeAlpha) {
    return '#$rgb';
  }
  return '#${rgb.substring(2)}';
}

Color colorFromHex(String raw) {
  final String normalized = normalizeHex(raw);
  final String hex = normalized.substring(1);
  final int value = int.parse(hex, radix: 16);
  if (hex.length == 6) {
    return Color(0xFF000000 | value);
  }
  return Color(value);
}
